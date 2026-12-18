import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voltgen_ring/ring/cycle.dart';
import 'package:voltgen_ring/ring/cycle_store.dart';
import 'package:voltgen_ring/ring/models.dart';
import 'package:voltgen_ring/ring/ring_device.dart';
import 'package:voltgen_ring/screens/cycle_screen.dart';
import 'package:voltgen_ring/screens/detail/metric_detail_screen.dart';
import 'package:voltgen_ring/screens/detail/metrics.dart';
import 'package:voltgen_ring/screens/home_screen.dart';
import 'package:voltgen_ring/screens/sleep_screen.dart';
import 'package:voltgen_ring/screens/weekly_screen.dart';

const _on = RingStatus(link: RingLink.connected, batteryPercent: 78, name: 'ルナ');

RingStatus _st(RingLink l) =>
    RingStatus(link: l, batteryPercent: 78, name: 'ルナ');

/// A ring the test drives. A sync shows as syncing until [finish] is
/// called, like the real one.
class LiveRing implements RingDevice {
  LiveRing({this.night, RingStatus first = _on, this.failSync = false})
      : _latest = first;
  SleepNight? Function(DateTime day)? night;
  bool Function(DateTime day)? bad;
  final bool failSync;
  RingStatus _latest;
  final _ctl = StreamController<RingStatus>.broadcast();
  int syncs = 0;
  int steps = 6840;
  Completer<void>? _run;

  void emit(RingStatus s) {
    _latest = s;
    _ctl.add(s);
  }

  @override
  Stream<RingStatus> get status async* {
    yield _latest;
    yield* _ctl.stream;
  }

  @override
  Future<void> sync() {
    syncs++;
    if (failSync) return Future.error(StateError('ring out of reach'));
    emit(_st(RingLink.syncing));
    return (_run = Completer<void>()).future;
  }

  void finish() {
    emit(_on);
    _run?.complete();
    _run = null;
  }

  @override
  Future<DailySummary> summaryFor(DateTime day) async {
    if (bad?.call(day) ?? false) throw StateError('row cannot be read');
    return DailySummary(
        day: day,
        night: night?.call(day),
        restingHeartRate: 58,
        hrvMs: 42,
        steps: steps);
  }
}

SleepNight nightOf(DateTime day, int asleep) => SleepNight(
    bedtime: DateTime(day.year, day.month, day.day - 1, 23, 40),
    segments: [SleepSegment(SleepStage.light, 0, asleep)]);

DateTime day(DateTime from, int n) =>
    DateTime(from.year, from.month, from.day + n);

Future<void> resume(WidgetTester t) async {
  t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
  t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await t.pump();
}

Future<void> pull(WidgetTester t) async {
  await t.fling(find.byType(ListView), const Offset(0, 300), 1200);
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 400));
  }
}

void main() {
  final today = DateTime(2026, 12, 18);

  group('1 home asks the ring for new data', () {
    Future<void> home(WidgetTester t, LiveRing ring) async {
      await t.pumpWidget(MaterialApp(
          home: Scaffold(body: HomeScreen(ring: ring, today: today))));
      await t.pump();
      await t.pump();
    }

    testWidgets('back in the foreground after a while: one sync, new steps',
        (t) async {
      final ring = LiveRing();
      await home(t, ring);
      expect(find.textContaining('6,840', findRichText: true), findsOneWidget);
      // Soon after opening: nothing to do.
      await t.pump(const Duration(minutes: 5));
      await resume(t);
      expect(ring.syncs, 0);
      await t.pump(const Duration(minutes: 11));
      await resume(t);
      expect(ring.syncs, 1);
      // Still running: coming back again does not start a second one.
      await t.pump(const Duration(minutes: 20));
      await resume(t);
      expect(ring.syncs, 1);
      ring.steps = 7120;
      ring.finish();
      await t.pump();
      await t.pump();
      await t.pump();
      expect(find.textContaining('7,120', findRichText: true), findsOneWidget);
      // Just synced: not again.
      await t.pump(const Duration(minutes: 3));
      await resume(t);
      expect(ring.syncs, 1);
    });

    testWidgets('not connected: no sync from the foreground or a pull',
        (t) async {
      for (final l in [RingLink.disconnected, RingLink.connecting]) {
        final ring = LiveRing(first: _st(l));
        await home(t, ring);
        await t.pump(const Duration(minutes: 30));
        await resume(t);
        await pull(t);
        expect(ring.syncs, 0, reason: '$l');
        await t.pumpWidget(const SizedBox());
      }
    });

    testWidgets('a sync that fails is not tried again right away', (t) async {
      final ring = LiveRing(failSync: true);
      await home(t, ring);
      await t.pump(const Duration(minutes: 16));
      await resume(t);
      expect(ring.syncs, 1);
      for (var i = 0; i < 5; i++) {
        await t.pump(const Duration(minutes: 1));
        await resume(t);
      }
      expect(ring.syncs, 1);
      expect(t.takeException(), isNull);
      await t.pump(const Duration(minutes: 15));
      await resume(t);
      expect(ring.syncs, 2);
    });

    testWidgets('pulling the home page down syncs once', (t) async {
      for (final size in const [Size(320, 568), Size(390, 844)]) {
        await t.binding.setSurfaceSize(size);
        addTearDown(() => t.binding.setSurfaceSize(null));
        final ring = LiveRing();
        await home(t, ring);
        await pull(t);
        expect(ring.syncs, 1, reason: '$size');
        // A second pull while it runs does nothing.
        await pull(t);
        expect(ring.syncs, 1);
        ring.finish();
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      }
    });
  });

  group('2 sleep pages read again after a sync', () {
    Finder empty() => find.textContaining('— 時間', findRichText: true);

    for (final range in ['week', 'month']) {
      testWidgets('sleep tab $range, opened while the sync runs', (t) async {
        await t.binding.setSurfaceSize(const Size(390, 1400));
        addTearDown(() => t.binding.setSurfaceSize(null));
        final ring = LiveRing(first: _st(RingLink.syncing));
        await t.pumpWidget(MaterialApp(
            home: Scaffold(body: SleepScreen(ring: ring, day: today))));
        await t.tap(find.byKey(ValueKey('range-$range')));
        await t.pumpAndSettle();
        expect(empty(), findsOneWidget);
        ring.night = (d) => nightOf(d, 400);
        ring.emit(_on);
        await t.pumpAndSettle();
        expect(empty(), findsNothing);
        expect(find.textContaining('6 時間 40 分', findRichText: true),
            findsOneWidget);
      });
    }

    testWidgets('sleep tab day, opened while the sync runs', (t) async {
      final ring = LiveRing(first: _st(RingLink.syncing));
      await t.pumpWidget(MaterialApp(
          home: Scaffold(body: SleepScreen(ring: ring, day: today))));
      await t.pumpAndSettle();
      expect(find.text('この夜の記録はありません'), findsOneWidget);
      ring.night = (d) => nightOf(d, 400);
      ring.emit(_on);
      await t.pumpAndSettle();
      expect(find.text('この夜の記録はありません'), findsNothing);
    });

    testWidgets('week page, opened while the sync runs', (t) async {
      final ring = LiveRing(first: _st(RingLink.syncing));
      await t.pumpWidget(
          MaterialApp(home: WeeklyScreen(ring: ring, today: today)));
      await t.pumpAndSettle();
      expect(empty(), findsOneWidget);
      ring.night = (d) => nightOf(d, 400);
      ring.emit(_on);
      await t.pumpAndSettle();
      expect(empty(), findsNothing);
    });
  });

  group('3 month grid', () {
    Finder mark(String s) => find.byWidgetPredicate(
        (w) => w is Text && w.data == s && w.style?.fontSize == 11);

    for (final size in const [Size(320, 900), Size(390, 1400)]) {
      for (final scale in const [1.0, 1.3]) {
        testWidgets('6 h 40 m reads 6, like its unlit mark '
            '${size.width} x$scale', (t) async {
          await t.binding.setSurfaceSize(size);
          addTearDown(() => t.binding.setSurfaceSize(null));
          final ring = LiveRing(
              night: (d) => d.day == 18
                  ? nightOf(d, 400)
                  : d.day == 17
                      ? nightOf(d, 420)
                      : d.day == 16
                          ? nightOf(d, 479)
                          : null);
          await t.pumpWidget(MaterialApp(
              home: MediaQuery(
                  data: MediaQueryData(
                      size: size, textScaler: TextScaler.linear(scale)),
                  child: Scaffold(body: SleepScreen(ring: ring, day: today)))));
          await t.tap(find.byKey(const ValueKey('range-month')));
          await t.pumpAndSettle();
          expect(mark('6'), findsOneWidget);
          // 7 h 0 m and 7 h 59 m: both lit, both 7.
          expect(mark('7'), findsNWidgets(2));
          expect(mark('8'), findsNothing);
          expect(t.takeException(), isNull);
        });
      }
    }
  });

  group('4 the week line', () {
    test('does not name last week', () {
      for (final s in [
        weekSentence(400, 398),
        weekSentence(430, 400),
        weekSentence(380, 400),
        weekSentence(0, 0),
      ]) {
        expect(s, isNot(contains('先週')));
      }
      expect(weekSentence(400, 398), '睡眠はほぼ変わりません');
    });

    testWidgets('the average is named for seven days', (t) async {
      final ring = LiveRing(night: (d) => nightOf(d, 400));
      await t.pumpWidget(
          MaterialApp(home: WeeklyScreen(ring: ring, today: today)));
      await t.pumpAndSettle();
      expect(find.text('7日間の平均'), findsOneWidget);
      expect(find.textContaining('今週の平均'), findsNothing);
    });
  });

  group('5 battery', () {
    testWidgets('no percentage while the ring is not linked', (t) async {
      final ring = LiveRing();
      await t.pumpWidget(MaterialApp(
          home: Scaffold(body: HomeScreen(ring: ring, today: today))));
      await t.pumpAndSettle();
      expect(find.text('78%'), findsOneWidget);
      final title = find.text(jpDate(today));
      final at = t.getRect(title);
      final below = t.getTopLeft(find.text('安静時心拍数'));
      // The ring dropped and the phone is looking for it again: the last
      // value it reported is still in the status.
      ring.emit(_st(RingLink.connecting));
      await t.pump();
      await t.pump();
      expect(find.text('78%'), findsNothing);
      expect(t.getRect(title), at);
      ring.emit(_st(RingLink.disconnected));
      await t.pump();
      await t.pump();
      expect(find.text('78%'), findsNothing);
      expect(find.text('未接続'), findsOneWidget);
      expect(t.getRect(title).top, at.top);
      expect(t.getRect(title).height, at.height);
      ring.emit(_on);
      await t.pumpAndSettle();
      expect(find.text('78%'), findsOneWidget);
      expect(t.getRect(title), at);
      expect(t.getTopLeft(find.text('安静時心拍数')), below);
    });
  });

  group('6 detail page', () {
    testWidgets('one day that cannot be read is an empty day', (t) async {
      final ring = LiveRing()..bad = (d) => d == day(today, -2);
      await t.pumpWidget(MaterialApp(
          home: MetricDetailScreen(
              ring: ring, today: today, metric: Metric.steps)));
      await t.pumpAndSettle();
      expect(find.textContaining('1日の平均'), findsOneWidget);
      expect(find.textContaining('6,840', findRichText: true), findsWidgets);
      expect(t.takeException(), isNull);
    });
  });

  group('7 one period with days missing in the middle', () {
    CycleStore of(DateTime today, List<DateTime> days) {
      final s = CycleStore(null, today: today);
      for (final d in days) {
        s.toggle(d, today: today);
      }
      return s;
    }

    test('12/1–2 and 12/5–6 are one period from 12/1', () {
      final now = DateTime(2026, 12, 10);
      final s = of(now, [
        for (final d in [1, 2, 5, 6]) DateTime(2026, 12, d),
      ]);
      expect(s.starts, [DateTime(2026, 12, 1)]);
      expect(s.info.lastStart, DateTime(2026, 12, 1));
      expect(s.info.dayOn(now), 10);
      expect(s.info.nextStart(now), DateTime(2026, 12, 29));
      // The estimate is drawn from the same start.
      expect(s.isExpected(DateTime(2026, 12, 28)), isFalse);
      expect(s.isExpected(DateTime(2026, 12, 29)), isTrue);
    });

    test('such breaks do not teach a shorter cycle or period', () {
      final now = DateTime(2027, 1, 30);
      final s = of(now, [
        for (final d in [3, 4, 7, 8]) DateTime(2026, 11, d),
        for (final d in [1, 2, 5, 6]) DateTime(2026, 12, d),
        for (final d in [29, 30]) DateTime(2026, 12, d),
        for (final d in [2, 3]) DateTime(2027, 1, d),
        DateTime(2027, 1, 26),
      ]);
      expect(s.starts, [
        DateTime(2026, 11, 3),
        DateTime(2026, 12, 1),
        DateTime(2026, 12, 29),
        DateTime(2027, 1, 26),
      ]);
      expect(s.estimate.cycleLength, 28);
      expect(s.estimate.cycles, 3);
      // Four recorded days in each finished period.
      expect(s.info.periodLength, 4);
    });

    test('a day long after the period is neither a new cycle nor a longer '
        'period', () {
      final now = DateTime(2027, 2, 20);
      final s = of(now, [
        for (final d in [1, 2, 3]) DateTime(2026, 12, d),
        DateTime(2026, 12, 13),
        for (final d in [29, 30, 31]) DateTime(2026, 12, d),
        for (final d in [26, 27, 28]) DateTime(2027, 1, d),
      ]);
      expect(s.starts, [
        DateTime(2026, 12, 1),
        DateTime(2026, 12, 29),
        DateTime(2027, 1, 26),
      ]);
      expect(s.info.periodLength, 3);
    });

    test('from the shortest gap the estimate counts, it is a new period', () {
      final now = DateTime(2026, 12, 20);
      expect(
          of(now, [DateTime(2026, 12, 1), DateTime(2026, 12, 15)]).starts,
          [DateTime(2026, 12, 1)]);
      expect(
          of(now, [DateTime(2026, 12, 1), DateTime(2026, 12, 16)]).starts,
          [DateTime(2026, 12, 1), DateTime(2026, 12, 16)]);
      // Every start the store names is one the estimate counts.
      final s = of(now, [DateTime(2026, 12, 1), DateTime(2026, 12, 16)]);
      expect(s.estimate.cycles, 1);
    });
  });

  group('8 cycle page', () {
    final cycle = CycleInfo(lastStart: DateTime(2026, 12, 2));

    testWidgets('an open page moves on at midnight', (t) async {
      await t.binding.setSurfaceSize(const Size(390, 1600));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final opened = DateTime(2026, 12, 12, 21);
      final s = CycleStore(cycle, today: opened);
      final from = clock.now();
      await t.pumpWidget(
          MaterialApp(home: CycleScreen(store: s, today: opened)));
      await t.pumpAndSettle();
      final h = t.ensureSemantics();
      expect(find.bySemanticsLabel(RegExp('周期 11 日目')), findsOneWidget);
      await t.pump(const Duration(hours: 25));
      await t.pump();
      final n = CycleInfo.daysBetween(from, clock.now());
      expect(n, greaterThan(0));
      expect(find.bySemanticsLabel(RegExp('周期 ${11 + n} 日目')), findsOneWidget);
      h.dispose();
    });

    for (final size in const [Size(320, 1600), Size(390, 1600)]) {
      for (final scale in const [1.0, 1.3]) {
        testWidgets('a late period reads as late only '
            '${size.width} x$scale', (t) async {
          await t.binding.setSurfaceSize(size);
          addTearDown(() => t.binding.setSurfaceSize(null));
          final late = DateTime(2027, 1, 2); // estimated 12/30
          final s = CycleStore(cycle, today: late);
          await t.pumpWidget(MaterialApp(
              home: MediaQuery(
                  data: MediaQueryData(
                      size: size, textScaler: TextScaler.linear(scale)),
                  child: CycleScreen(store: s, today: late))));
          await t.pumpAndSettle();
          expect(find.text('予定から 3 日たっています'), findsOneWidget);
          expect(find.text('生理前'), findsNothing);
          expect(find.text(CyclePhase.beforePeriod.note), findsNothing);
          expect(find.textContaining('次の生理'), findsNothing);
          expect(find.text('予定日のあと'), findsOneWidget);
          expect(t.takeException(), isNull);
        });
      }
    }

    testWidgets('late, then it came today: day 1 of a new period', (t) async {
      await t.binding.setSurfaceSize(const Size(390, 1600));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final late = DateTime(2027, 1, 2);
      final s = CycleStore(cycle, today: late);
      await t.pumpWidget(
          MaterialApp(home: CycleScreen(store: s, today: late)));
      await t.pumpAndSettle();
      await t.tap(find.text('今日、生理がきた'));
      await t.pumpAndSettle();
      expect(find.text('生理中'), findsOneWidget);
      expect(find.text('予定日のあと'), findsNothing);
      expect(find.textContaining('予定から'), findsNothing);
      expect(s.starts, [DateTime(2026, 12, 2), late]);
    });

    testWidgets('the home card says the same when late', (t) async {
      for (final width in const [320.0, 390.0]) {
        await t.binding.setSurfaceSize(Size(width, 800));
        addTearDown(() => t.binding.setSurfaceSize(null));
        final late = DateTime(2027, 1, 2);
        final s = CycleStore(cycle, today: late);
        await t.pumpWidget(MaterialApp(
            home: Scaffold(body: CycleCard(store: s, today: late))));
        expect(find.text('予定日のあと ・ 32 日目'), findsOneWidget);
        expect(find.text('予定から 3 日たっています'), findsOneWidget);
        expect(find.text(CyclePhase.beforePeriod.note), findsNothing);
        expect(t.takeException(), isNull);
        // On time, nothing changes.
        final onTime = DateTime(2026, 12, 26);
        await t.pumpWidget(MaterialApp(
            home: Scaffold(body: CycleCard(store: s, today: onTime))));
        expect(find.text('生理前 ・ 25 日目'), findsOneWidget);
        expect(find.text(CyclePhase.beforePeriod.note), findsOneWidget);
      }
    });
  });
}
