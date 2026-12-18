import 'dart:async';
import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voltgen_ring/main.dart';
import 'package:voltgen_ring/profile.dart';
import 'package:voltgen_ring/ring/cycle.dart';
import 'package:voltgen_ring/ring/cycle_store.dart';
import 'package:voltgen_ring/ring/models.dart';
import 'package:voltgen_ring/ring/ring_device.dart';
import 'package:voltgen_ring/screens/cycle_screen.dart';
import 'package:voltgen_ring/screens/home_screen.dart';
import 'package:voltgen_ring/screens/onboarding/setup_services.dart';
import 'package:voltgen_ring/screens/sleep_range_views.dart';
import 'package:voltgen_ring/screens/sleep_screen.dart';
import 'package:voltgen_ring/screens/weekly_screen.dart';
import 'package:voltgen_ring/widgets/sleep_flow_card.dart';

/// A ring the test drives: nights per day, and a status it can change.
class ScriptRing implements RingDevice {
  ScriptRing({this.night, RingStatus? first})
      : _latest = first ??
            const RingStatus(
                link: RingLink.connected, batteryPercent: 78, name: 'ルナ');
  SleepNight? Function(DateTime day)? night;
  RingStatus _latest;
  final _ctl = StreamController<RingStatus>.broadcast();
  int reads = 0;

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
  Future<void> sync() async {}

  @override
  Future<DailySummary> summaryFor(DateTime day) async {
    reads++;
    return DailySummary(
        day: day,
        night: night?.call(day),
        restingHeartRate: 58,
        hrvMs: 42,
        steps: 6840);
  }
}

SleepNight nightOf(DateTime day, List<List<int>> segs) {
  var at = 0;
  final out = <SleepSegment>[];
  for (final s in segs) {
    out.add(SleepSegment(SleepStage.values[s[0]], at, s[1]));
    at += s[1];
  }
  return SleepNight(
      bedtime: DateTime(day.year, day.month, day.day - 1, 23, 40),
      segments: out);
}

DateTime day(DateTime from, int n) =>
    DateTime(from.year, from.month, from.day + n);

void main() {
  group('cycle logic', () {
    test('the estimate stays within the lengths the page can show', () {
      final rnd = math.Random(7);
      final base = DateTime(2025, 1, 1);
      for (var run = 0; run < 3000; run++) {
        var at = 0;
        final starts = <DateTime>[
          for (var i = 0, n = rnd.nextInt(12); i < n; i++)
            day(base, at += rnd.nextInt(70)),
        ]..shuffle(rnd);
        final usual = 21 + rnd.nextInt(20);
        final e = CycleEstimate.from(starts, usual: usual);
        expect(e.cycleLength, inInclusiveRange(21, 40),
            reason: 'starts $starts usual $usual');
        expect(e.spread, inInclusiveRange(0, 7));
        expect(e.cycles, inInclusiveRange(0, 6));
      }
      // Two long cycles on record.
      final e = CycleEstimate.from(
          [base, day(base, 58), day(base, 116)], usual: 28);
      expect(e.cycleLength, 40);
      final short =
          CycleEstimate.from([base, day(base, 16), day(base, 32)], usual: 21);
      expect(short.cycleLength, 21);
    });

    test('phases cover every day of every cycle exactly once', () {
      for (var c = CycleStore.minCycle; c <= CycleStore.maxCycle; c++) {
        for (var p = CycleStore.minPeriod; p <= CycleStore.maxPeriod; p++) {
          final info = CycleInfo(
              lastStart: DateTime(2026, 12, 1), cycleLength: c, periodLength: p);
          var at = 1;
          for (final (phase, a, b) in info.ranges) {
            expect(a, at, reason: 'cycle $c period $p');
            for (var d = a; d <= b; d++) {
              expect(info.phaseOn(day(info.lastStart, d - 1)), phase,
                  reason: 'cycle $c period $p day $d');
            }
            at = b + 1;
          }
          expect(at, c + 1, reason: 'cycle $c period $p');
        }
      }
    });

    test('late days, days until next and the next start agree', () {
      for (final start in [
        DateTime(2026, 12, 20),
        DateTime(2027, 12, 31),
        DateTime(2028, 2, 1),
      ]) {
        for (final len in [21, 28, 31, 40]) {
          final info = CycleInfo(lastStart: start, cycleLength: len);
          for (var n = 0; n < 90; n++) {
            final today = day(start, n);
            final next = info.nextStart(today);
            expect(next, day(start, len));
            expect(info.daysUntilNext(today),
                CycleInfo.daysBetween(today, next));
            expect(info.lateDays(today),
                math.max(0, CycleInfo.daysBetween(next, today)));
            final line = nextLine(info, today, 0);
            if (n <= len) {
              expect(line, '次の生理は ${next.month}月${next.day}日ごろ');
            } else {
              expect(line, '予定から ${n - len} 日たっています');
            }
          }
        }
      }
    });

    test('random histories: marks never clash, undo restores, no crash', () {
      final rnd = math.Random(11);
      for (var run = 0; run < 60; run++) {
        final today = DateTime(2027, 1, 3 + rnd.nextInt(60));
        final seeded = rnd.nextBool();
        final s = CycleStore(
            seeded
                ? CycleInfo(lastStart: day(today, -rnd.nextInt(45)))
                : null,
            today: today);
        String state() => s.hasData
            ? '${s.starts} ${s.info.lastStart} ${s.cycleLength} '
                '${s.periodLength} ${s.estimate.spread}'
            : 'empty ${s.cycleLength} ${s.periodLength}';
        final before = state();
        final taps = <DateTime>[
          for (var i = 0, n = 1 + rnd.nextInt(40); i < n; i++)
            day(today, -rnd.nextInt(200)),
        ];
        for (final t in taps) {
          s.toggle(t, today: today);
          if (!s.hasData) continue;
          final i = s.info;
          expect(i.cycleLength, inInclusiveRange(21, 40));
          expect(i.periodLength, inInclusiveRange(2, 10));
          expect(s.isRecorded(i.lastStart) || s.starts.isEmpty, isTrue);
          for (var n = -210; n < 120; n++) {
            final d = day(today, n);
            expect(s.isRecorded(d) && s.isExpected(d), isFalse);
            // Nothing is estimated on or before a recorded day.
            if (s.isExpected(d)) {
              expect(taps.every((t) => !s.isRecorded(t) || t.isBefore(d)),
                  isTrue);
            }
          }
          // The first estimated day is the next start the page names.
          if (s.starts.isNotEmpty && i.lateDays(today) == 0) {
            expect(s.isExpected(i.nextStart(today)), isTrue);
            expect(s.isExpected(day(i.nextStart(today), -1)), isFalse);
          }
        }
        for (final t in (taps..shuffle(rnd))) {
          s.toggle(t, today: today);
        }
        expect(state(), before);
      }
    });

    test('a period over the year end is one period', () {
      final today = DateTime(2027, 1, 10);
      final s = CycleStore(null, today: today);
      for (final d in [
        DateTime(2026, 12, 30),
        DateTime(2026, 12, 31),
        DateTime(2027, 1, 1),
        DateTime(2027, 1, 2),
      ]) {
        s.toggle(d, today: today);
      }
      expect(s.starts, [DateTime(2026, 12, 30)]);
      expect(s.info.dayOn(today), 12);
      expect(s.info.nextStart(today), DateTime(2027, 1, 27));
      // A day before the earliest start moves the start back.
      s.toggle(DateTime(2026, 12, 29), today: today);
      expect(s.starts, [DateTime(2026, 12, 29)]);
      expect(s.info.dayOn(today), 13);
      // A one-day gap inside the period keeps it whole.
      s.toggle(DateTime(2026, 12, 31), today: today);
      expect(s.starts, [DateTime(2026, 12, 29)]);
    });

    test('the lengths stay inside their limits after records exist', () {
      final today = DateTime(2027, 6, 1);
      final s = CycleStore(null, today: today);
      // Three cycles of 58 days: longer than the page can set.
      for (final n in [-174, -116, -58, 0]) {
        s.toggle(day(today, n), today: today);
      }
      expect(s.cycleLength, CycleStore.maxCycle);
      s.setCycleLength(s.cycleLength + 1);
      expect(s.cycleLength, CycleStore.maxCycle);
      s.setCycleLength(s.cycleLength - 1);
      expect(s.cycleLength, CycleStore.maxCycle - 1);
      for (var i = 0; i < 30; i++) {
        s.setCycleLength(s.cycleLength - 1);
        s.setPeriodLength(s.periodLength - 1);
      }
      expect(s.cycleLength, CycleStore.minCycle);
      expect(s.periodLength, CycleStore.minPeriod);
      for (var i = 0; i < 30; i++) {
        s.setPeriodLength(s.periodLength + 1);
      }
      expect(s.periodLength, CycleStore.maxPeriod);
    });
  });

  group('cycle page', () {
    final today = DateTime(2026, 12, 12);
    final cycle = CycleInfo(lastStart: DateTime(2026, 12, 2));

    Future<void> open(WidgetTester t, CycleStore s, DateTime today) async {
      await t.binding.setSurfaceSize(const Size(390, 1600));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(
          MaterialApp(home: CycleScreen(store: s, today: today)));
      await t.pumpAndSettle();
    }

    testWidgets('a late period: count, line and marks say the same',
        (t) async {
      final late = DateTime(2027, 1, 2); // estimated 12/30
      final s = CycleStore(cycle, today: late);
      await open(t, s, late);
      expect(find.text('予定から 3 日たっています'), findsOneWidget);
      expect(find.textContaining('32', findRichText: true), findsWidgets);
      final h = t.ensureSemantics();
      expect(find.bySemanticsLabel(RegExp('周期 32 日目、予定日のあと')), findsOneWidget);
      expect(find.bySemanticsLabel('1月2日、今日、生理の予定'), findsOneWidget);
      expect(find.bySemanticsLabel('1月3日、生理の予定'), findsOneWidget);
      expect(find.bySemanticsLabel('1月4日'), findsOneWidget);
      h.dispose();
    });

    testWidgets('the steppers stop at their limits', (t) async {
      final s = CycleStore(cycle, today: today);
      await open(t, s, today);
      for (var i = 0; i < 12; i++) {
        await t.tap(find.byKey(const ValueKey('cycle-len-minus')));
        await t.tap(find.byKey(const ValueKey('period-len-plus')));
        await t.pump();
      }
      await t.pumpAndSettle();
      expect(find.text('21 日'), findsOneWidget);
      expect(find.text('10 日'), findsOneWidget);
      expect(t.takeException(), isNull);
      for (var i = 0; i < 25; i++) {
        await t.tap(find.byKey(const ValueKey('cycle-len-plus')));
        await t.tap(find.byKey(const ValueKey('period-len-minus')));
        await t.pump();
      }
      await t.pumpAndSettle();
      expect(find.text('40 日'), findsOneWidget);
      expect(find.text('2 日'), findsOneWidget);
    });

    testWidgets('the lock closes the page again each time it is opened',
        (t) async {
      await t.binding.setSurfaceSize(const Size(390, 1600));
      addTearDown(() => t.binding.setSurfaceSize(null));
      var asked = 0, allow = false;
      final s = CycleStore(cycle, today: today, authenticate: () async {
        asked++;
        return allow;
      })
        ..lock = true
        ..hideOnHome = true;
      await t.pumpWidget(MaterialApp(
          home: Scaffold(body: CycleCard(store: s, today: today))));
      final h = t.ensureSemantics();
      // Hidden on home: neither the text nor the label names the phase.
      expect(find.text('リズム'), findsOneWidget);
      final label = t
          .getSemantics(find.byKey(const ValueKey('cycle-card')))
          .getSemanticsData()
          .label;
      expect(label, isNot(contains('日目')));
      expect(label, isNot(contains('生理')));
      h.dispose();

      for (var round = 0; round < 2; round++) {
        await t.tap(find.byKey(const ValueKey('cycle-card')));
        await t.pumpAndSettle();
        expect(find.textContaining('次の生理'), findsNothing);
        expect(find.textContaining('日目', findRichText: true), findsNothing);
        // A refused unlock keeps it closed.
        allow = false;
        await t.tap(find.byKey(const ValueKey('cycle-unlock')));
        await t.pumpAndSettle();
        expect(find.textContaining('次の生理'), findsNothing);
        allow = true;
        await t.tap(find.byKey(const ValueKey('cycle-unlock')));
        await t.pumpAndSettle();
        expect(find.textContaining('次の生理'), findsOneWidget);
        await t.tap(find.byKey(const ValueKey('back')));
        await t.pumpAndSettle();
      }
      expect(asked, 4);
    });

    testWidgets('today can be recorded when the clock is past midnight',
        (t) async {
      final now = DateTime(2026, 12, 12, 21, 30);
      final s = CycleStore(null, today: now);
      await open(t, s, now);
      await t.tap(find.byKey(const ValueKey('cycle-day-12-12')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('cycle-mark-period')));
      await t.pumpAndSettle();
      expect(s.isRecorded(now), isTrue);
      await t.tap(find.byKey(const ValueKey('cycle-day-12-13')));
      await t.pumpAndSettle();
      expect(s.isRecorded(DateTime(2026, 12, 13)), isFalse);
      expect(find.text('今日の記録を消す'), findsOneWidget);
    });
  });

  group('sleep', () {
    final today = DateTime(2026, 12, 12);

    test('the mock night adds up on every day of a year', () async {
      final ring = MockRingDevice();
      for (var n = 0; n < 366; n++) {
        final s = await ring.summaryFor(day(DateTime(2026, 1, 1), n));
        final night = s.night!;
        final by = stageMinutes(night);
        expect(by.values.reduce((a, b) => a + b), night.spanMinutes);
        expect(night.asleepMinutes + by[SleepStage.awake]!, night.spanMinutes);
        final pct = [
          for (final m in by.values) (m * 100 / night.spanMinutes).round()
        ].reduce((a, b) => a + b);
        expect(pct, inInclusiveRange(98, 102));
        expect(night.wakeTime.difference(night.bedtime).inMinutes,
            night.spanMinutes);
      }
    });

    test('the sentences at their boundaries', () {
      expect(nightSentence(0), '少し短めの夜でした。');
      expect(nightSentence(359), '少し短めの夜でした。');
      expect(nightSentence(360), 'いつも通りの夜でした。');
      expect(nightSentence(419), 'いつも通りの夜でした。');
      expect(nightSentence(420), 'よく眠れた夜でした。');
      expect(weekSentence(0, 0), '記録がたまると表示されます');
      expect(weekSentence(400, 0), '記録がたまると表示されます');
      expect(weekSentence(0, 400), '記録がたまると表示されます');
      expect(weekSentence(404, 400), '睡眠はほぼ変わりません');
      expect(weekSentence(396, 400), '睡眠はほぼ変わりません');
      expect(weekSentence(405, 400), '睡眠が 5 分伸びました');
      expect(weekSentence(395, 400), '睡眠が 5 分短くなりました');
    });

    testWidgets('scrubbing picks the segment under the finger at both edges',
        (t) async {
      for (final segs in [
        [
          [2, 100],
          [0, 10],
          [3, 90],
        ],
        [
          [3, 300],
        ],
      ]) {
        final night = nightOf(today, segs);
        await t.pumpWidget(MaterialApp(
            key: UniqueKey(),
            home: Scaffold(body: SleepFlowCard(night: night))));
        await t.pumpAndSettle();
        final box = t.getRect(find.byKey(const ValueKey('sleep-flow-scrub')));
        Future<void> touch(double dx, int minutes, String name) async {
          final g = await t.startGesture(Offset(dx, box.center.dy));
          await t.pump();
          expect(find.text('$minutes'), findsOneWidget, reason: '$dx');
          expect(find.text(name), findsOneWidget, reason: '$dx');
          await g.up();
          await t.pump();
        }

        final last = night.segments.last, first = night.segments.first;
        await touch(box.left + .5, first.minutes,
            SleepFlowCard.names[first.stage.index]);
        await touch(box.right - .5, last.minutes,
            SleepFlowCard.names[last.stage.index]);
        // Dragging past the edges stays on the edge segments.
        final g = await t.startGesture(box.center);
        await g.moveTo(Offset(box.right + 60, box.center.dy));
        await t.pump();
        expect(find.text('${last.minutes}'), findsOneWidget);
        await g.moveTo(Offset(box.left - 60, box.center.dy));
        await t.pump();
        expect(find.text('${first.minutes}'), findsOneWidget);
        await g.up();
        await t.pump();
        expect(t.takeException(), isNull);
      }
    });

    testWidgets('a night with no segments does not break the day view',
        (t) async {
      final ring = ScriptRing(
          night: (d) => SleepNight(
              bedtime: DateTime(d.year, d.month, d.day - 1, 23),
              segments: const []));
      await t.pumpWidget(VoltgenApp(ring: ring, now: today));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await t.tap(find.text('睡眠').last);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });

    testWidgets('the day view numbers describe the same night', (t) async {
      await t.binding.setSurfaceSize(const Size(390, 1600));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final ring = ScriptRing(
          night: (d) => nightOf(d, [
                [2, 200],
                [0, 25],
                [3, 95],
                [1, 70],
                [2, 60],
              ]));
      await t.pumpWidget(VoltgenApp(ring: ring, now: today));
      await t.pumpAndSettle();
      // Home and the sleep tab give the same total.
      expect(find.textContaining('7 時間 5 分', findRichText: true),
          findsOneWidget);
      await t.tap(find.text('睡眠').last);
      await t.pumpAndSettle();
      expect(find.text('12月12日(土)'), findsOneWidget);
      expect(find.textContaining('7 時間 5 分', findRichText: true),
          findsOneWidget);
      expect(find.text('23:40 – 7:10'), findsOneWidget);
      expect(find.text('4 時間 20 分'), findsOneWidget); // light
      expect(find.text('1 時間 35 分'), findsOneWidget); // deep
      expect(find.text('1 時間 10 分'), findsOneWidget); // rem
      expect(find.text('25 分'), findsOneWidget); // awake
      final pct = [
        for (final e in t.widgetList<Text>(find.textContaining('%')))
          int.parse(e.data!.replaceAll('%', '')),
      ];
      expect(pct, hasLength(4));
      expect(pct.reduce((a, b) => a + b), inInclusiveRange(99, 101));
    });

    testWidgets('week: the average is the mean of the bars shown', (t) async {
      final mins = [400, 0, 380, 455, 0, 300, 421]; // 0 = no record
      final ring = ScriptRing(night: (d) {
        final m = mins[6 - CycleInfo.daysBetween(d, today)];
        return m == 0
            ? null
            : nightOf(d, [
                [2, m],
                [0, 30],
              ]);
      });
      await t.pumpWidget(MaterialApp(
          home: Scaffold(body: SleepWeekView(ring: ring, today: today))));
      await t.pumpAndSettle();
      // (400+380+455+300+421)/5 = 391.2
      expect(find.textContaining('6 時間 31 分', findRichText: true),
          findsOneWidget);
      final h = t.ensureSemantics();
      expect(find.bySemanticsLabel(RegExp(r'^12月6日 6 時間 40 分')),
          findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'^12月7日 記録なし')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'^12月12日 7 時間 1 分')),
          findsOneWidget);
      h.dispose();
    });

    for (final m in [
      DateTime(2026, 2, 14), // starts on Sunday, 28 days
      DateTime(2026, 6, 1), // Monday
      DateTime(2026, 9, 30), // Tuesday
      DateTime(2026, 4, 9), // Wednesday
      DateTime(2026, 10, 31), // Thursday
      DateTime(2026, 5, 1), // Friday
      DateTime(2026, 8, 20), // Saturday, 31 days: six rows
      DateTime(2028, 2, 29), // leap day
    ]) {
      testWidgets('month grid ${m.year}-${m.month}', (t) async {
        final ring = ScriptRing(
            night: (d) => nightOf(d, [
                  [2, 300 + d.day * 5],
                ]));
        await t.pumpWidget(MaterialApp(
            home: Scaffold(
                body: SingleChildScrollView(
                    child: SleepMonthView(ring: ring, today: m)))));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        final total = DateUtils.getDaysInMonth(m.year, m.month);
        // Day 1 sits under its weekday.
        final grid = t.getRect(find.byType(GridView));
        final col = ((t.getCenter(find.text('1').last).dx - grid.left) /
                (grid.width / 7))
            .floor();
        expect(col, DateTime(m.year, m.month, 1).weekday % 7);
        expect(find.text('$total'), findsOneWidget);
        expect(find.text('${total + 1}'), findsNothing);
        // Only today is ringed.
        final ringed = t
            .widgetList<Container>(find.descendant(
                of: find.byType(GridView), matching: find.byType(Container)))
            .where((c) => (c.decoration as BoxDecoration?)?.border != null);
        expect(ringed, hasLength(1));
        // Days after today were not read.
        expect(ring.reads, m.day);
      });
    }
  });

  group('home', () {
    final today = DateTime(2026, 12, 12);

    testWidgets('a finished sync refreshes the night and the weekly line',
        (t) async {
      final ring = ScriptRing();
      await t.pumpWidget(VoltgenApp(ring: ring, now: today));
      await t.pumpAndSettle();
      expect(find.text('昨夜の記録は\nありません'), findsOneWidget);
      expect(find.text('記録がたまると表示されます'), findsOneWidget);

      ring.emit(const RingStatus(link: RingLink.syncing, name: 'ルナ'));
      await t.pump();
      await t.pump();
      expect(find.text('昨夜の記録を\n同期しています'), findsOneWidget);
      // The sync brought two weeks of nights.
      ring.night = (d) => nightOf(d, [
            [2, CycleInfo.daysBetween(d, today) < 7 ? 430 : 400],
          ]);
      ring.emit(const RingStatus(
          link: RingLink.connected, batteryPercent: 55, name: 'ルナ'));
      await t.pumpAndSettle();
      expect(find.text('よく眠れた夜でした。'), findsOneWidget);
      expect(find.text('55%'), findsOneWidget);
      expect(find.text('睡眠が 30 分伸びました'), findsOneWidget);
    });

    testWidgets('a sync that ends while on another tab still refreshes home',
        (t) async {
      final ring = ScriptRing();
      await t.pumpWidget(VoltgenApp(ring: ring, now: today));
      await t.pumpAndSettle();
      await t.tap(find.text('マイページ').last);
      await t.pumpAndSettle();
      ring.emit(const RingStatus(link: RingLink.syncing, name: 'ルナ'));
      await t.pump();
      await t.pump();
      ring.night = (d) => nightOf(d, [
            [2, 430],
          ]);
      ring.emit(const RingStatus(
          link: RingLink.connected, batteryPercent: 55, name: 'ルナ'));
      await t.pumpAndSettle();
      await t.tap(find.text('ホーム').last);
      await t.pumpAndSettle();
      expect(find.text('よく眠れた夜でした。'), findsOneWidget);
      expect(find.text('55%'), findsOneWidget);
    });

    testWidgets('the battery chip at none, 0 and 100', (t) async {
      final ring =
          ScriptRing(first: const RingStatus(link: RingLink.connected));
      await t.pumpWidget(VoltgenApp(ring: ring, now: today));
      await t.pumpAndSettle();
      expect(find.textContaining('%'), findsNothing);
      for (final b in [0, 100]) {
        ring.emit(RingStatus(link: RingLink.connected, batteryPercent: b));
        await t.pumpAndSettle();
        expect(find.text('$b%'), findsOneWidget);
        expect(t.takeException(), isNull);
      }
    });

    testWidgets('the day changes while the app stays open', (t) async {
      final ring = ScriptRing(
          night: (d) => nightOf(d, [
                [2, d.day.isEven ? 430 : 300],
              ]));
      final start = clock.now();
      final base = DateTime(start.year, start.month, start.day);
      await t.pumpWidget(VoltgenApp(
          ring: ring, cycle: CycleInfo(lastStart: day(base, -3))));
      await t.pumpAndSettle();
      expect(find.text(jpDate(base)), findsOneWidget);
      expect(find.text('生理中 ・ 4 日目'), findsOneWidget);
      await t.tap(find.text('睡眠').last);
      await t.pumpAndSettle();
      expect(find.text(jpDate(base)), findsOneWidget);

      // Left open until after midnight.
      await t.pump(const Duration(hours: 24, minutes: 1));
      await t.pumpAndSettle();
      final next = day(base, 1);
      expect(find.text(jpDate(next)), findsOneWidget);
      await t.tap(find.text('ホーム').last);
      await t.pumpAndSettle();
      expect(find.text(jpDate(next)), findsOneWidget);
      expect(find.text('生理中 ・ 5 日目'), findsOneWidget);
      expect(
          find.text(nightSentence(next.day.isEven ? 430 : 300)), findsOneWidget);

      // Reopened from the background two days later.
      await t.runAsync(() async {});
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await withClock(Clock.fixed(day(base, 3).add(const Duration(hours: 7))),
          () async {
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await t.pumpAndSettle();
      });
      expect(find.text(jpDate(day(base, 3))), findsOneWidget);
    });

    testWidgets('性別 back and forth keeps the look, the card and her records',
        (t) async {
      await t.binding.setSurfaceSize(const Size(390, 1600));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final profile = Profile(gender: Gender.female);
      await t.pumpWidget(VoltgenApp(
          ring: MockRingDevice(),
          now: today,
          profile: profile,
          cycle: CycleInfo(lastStart: DateTime(2026, 12, 2))));
      await t.pumpAndSettle();
      Color accent() => t
          .widget<Text>(find.text('ホーム').last)
          .style!
          .color!;
      expect(accent(), isNot(const Color(0xFF0A0A0C)));
      // She records an early period, then leaves the sleep tab on 週.
      await t.tap(find.byKey(const ValueKey('cycle-card')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('cycle-today')));
      await t.tap(find.byKey(const ValueKey('cycle-hide')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('back')));
      await t.pumpAndSettle();
      await t.tap(find.text('睡眠').last);
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('range-week')));
      await t.pumpAndSettle();

      profile.setGender(Gender.male);
      await t.pumpAndSettle();
      expect(find.text('7日間の平均'), findsOneWidget);
      await t.tap(find.text('ホーム').last);
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('cycle-card')), findsNothing);
      expect(accent(), const Color(0xFF0A0A0C));

      profile.setGender(Gender.female);
      await t.pumpAndSettle();
      expect(accent(), isNot(const Color(0xFF0A0A0C)));
      expect(find.text('リズム'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('cycle-card')));
      await t.pumpAndSettle();
      expect(find.text('今日の記録を消す'), findsOneWidget);
      // Today is 10 days after the last start: kept, and not a new cycle.
      expect(find.text('次の生理は 12月30日ごろ'), findsOneWidget);
    });
  });

  group('large text', () {
    final today = DateTime(2026, 12, 12);
    final cycle = CycleInfo(lastStart: DateTime(2026, 12, 2));
    for (final size in const [Size(320, 568), Size(390, 844)]) {
      for (final scale in const [1.6, 2.0]) {
        Future<void> setUp(WidgetTester t) async {
          t.view.physicalSize = size;
          t.view.devicePixelRatio = 1;
          t.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(t.view.reset);
          addTearDown(t.platformDispatcher.clearAllTestValues);
        }

        /// No line of text may be cut off by its own box.
        void noClippedText(WidgetTester t, String where) {
          for (final e in find.byType(RichText).evaluate()) {
            final r = e.renderObject! as RenderParagraph;
            if (!r.hasSize || r.size.isEmpty) continue;
            final w = e.widget as RichText;
            if (w.overflow == TextOverflow.ellipsis) continue;
            // Known: the labels of the three numbers on home are cut by
            // design when they have no room.
            if (!w.softWrap && w.overflow == TextOverflow.clip) continue;
            expect(r.didExceedMaxLines, isFalse,
                reason: '$where: "${w.text.toPlainText()}"');
            expect(
                r.getMaxIntrinsicWidth(double.infinity) <= r.size.width + .5 ||
                    w.softWrap,
                isTrue,
                reason: '$where: "${w.text.toPlainText()}" is cut');
          }
        }

        testWidgets('tabs ${size.width} x$scale', (t) async {
          await setUp(t);
          await t.pumpWidget(
              VoltgenApp(ring: MockRingDevice(), now: today, cycle: cycle));
          await t.pump(const Duration(seconds: 5));
          expect(t.takeException(), isNull);
          noClippedText(t, 'home');
          await t.tap(find.text('睡眠').last);
          await t.pump(const Duration(seconds: 1));
          expect(t.takeException(), isNull);
          noClippedText(t, 'sleep day');
          for (final k in ['range-week', 'range-month']) {
            await t.tap(find.byKey(ValueKey(k)));
            await t.pump(const Duration(seconds: 1));
            expect(t.takeException(), isNull, reason: k);
            noClippedText(t, k);
          }
        });

        testWidgets('home states ${size.width} x$scale', (t) async {
          await setUp(t);
          for (final s in const [
            RingStatus(link: RingLink.disconnected, name: 'ルナ'),
            RingStatus(link: RingLink.syncing, name: 'ルナ'),
            RingStatus(link: RingLink.connected, batteryPercent: 100),
          ]) {
            await t.pumpWidget(VoltgenApp(
                key: UniqueKey(), ring: ScriptRing(first: s), now: today));
            await t.pump(const Duration(seconds: 2));
            expect(t.takeException(), isNull, reason: s.link.name);
            noClippedText(t, s.link.name);
          }
        });

        testWidgets('cycle and weekly pages ${size.width} x$scale', (t) async {
          await setUp(t);
          for (final (name, page) in [
            (
              'cycle',
              CycleScreen(
                  store: CycleStore(cycle, today: today), today: today)
            ),
            (
              'cycle late',
              CycleScreen(
                  store: CycleStore(cycle, today: DateTime(2027, 2, 20)),
                  today: DateTime(2027, 2, 20))
            ),
            (
              'cycle empty',
              CycleScreen(store: CycleStore(null, today: today), today: today)
            ),
            (
              'cycle locked',
              CycleScreen(
                  store: CycleStore(cycle, today: today)..lock = true,
                  today: today)
            ),
            ('weekly', WeeklyScreen(ring: MockRingDevice(), today: today)),
          ]) {
            await t.pumpWidget(MaterialApp(key: UniqueKey(), home: page));
            await t.pump(const Duration(seconds: 2));
            expect(t.takeException(), isNull, reason: name);
            noClippedText(t, name);
          }
        });
      }
    }
  });

  group('touch and voice', () {
    final today = DateTime(2026, 12, 12);
    final cycle = CycleInfo(lastStart: DateTime(2026, 12, 2));

    testWidgets('cycle page controls are at least 44 pt to touch', (t) async {
      await t.binding.setSurfaceSize(const Size(390, 1600));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(MaterialApp(
          home: CycleScreen(
              store: CycleStore(cycle, today: today), today: today)));
      await t.pumpAndSettle();
      for (final k in [
        'cycle-len-minus',
        'cycle-len-plus',
        'period-len-minus',
        'period-len-plus',
        'cycle-prev',
        'cycle-next',
      ]) {
        final s = t.getSize(find.byKey(ValueKey(k)));
        expect(s.width, greaterThanOrEqualTo(44), reason: k);
        expect(s.height, greaterThanOrEqualTo(44), reason: k);
      }
    });

    testWidgets('home says its numbers to a screen reader', (t) async {
      await t.binding.setSurfaceSize(const Size(390, 1600));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final h = t.ensureSemantics();
      await t.pumpWidget(
          VoltgenApp(ring: MockRingDevice(), now: today, cycle: cycle));
      await t.pumpAndSettle();
      expect(find.bySemanticsLabel(RegExp('6 時間 54 分')), findsWidgets);
      expect(find.bySemanticsLabel(RegExp('58 bpm')), findsWidgets);
      expect(find.bySemanticsLabel(RegExp('6,840 歩')), findsWidgets);
      expect(find.bySemanticsLabel(RegExp('78%')), findsWidgets);
      h.dispose();
    });
  });

  test('copy: no diagnosis words, one name for the ring', () {
    // Checked over the screens in scope by reading the sources.
    for (final s in [
      for (final p in CyclePhase.values) ...[p.label, p.note],
      nightSentence(0), nightSentence(400), nightSentence(500),
      weekSentence(0, 0), weekSentence(400, 400), weekSentence(450, 400),
      weekSentence(400, 450),
      ...SleepFlowCard.names,
    ]) {
      for (final bad in ['診断', '検知', '異常', '指輪']) {
        expect(s.contains(bad), isFalse, reason: s);
      }
    }
  });
}
