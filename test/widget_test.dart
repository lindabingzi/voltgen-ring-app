import 'package:flutter_test/flutter_test.dart';
import 'package:voltgen_ring/device_auth.dart';
import 'package:voltgen_ring/main.dart';
import 'package:voltgen_ring/ring/cycle.dart';
import 'package:voltgen_ring/ring/cycle_store.dart';
import 'package:voltgen_ring/screens/cycle_screen.dart';
import 'package:voltgen_ring/ring/models.dart';
import 'package:voltgen_ring/ring/ring_device.dart';
import 'package:voltgen_ring/screens/activity/interval_walk.dart';
import 'package:voltgen_ring/screens/activity/record_workout.dart';
import 'package:voltgen_ring/screens/sleep_range_views.dart';
import 'package:voltgen_ring/screens/home_screen.dart';
import 'package:voltgen_ring/screens/sleep_screen.dart';
import 'package:voltgen_ring/screens/weekly_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:clock/clock.dart';
import 'package:voltgen_ring/widgets/nav.dart';
import 'package:voltgen_ring/widgets/run_clock.dart';

void main() {
  test('sleep night totals exclude awake time', () async {
    final s = await MockRingDevice().summaryFor(DateTime(2026, 12, 12));
    expect(s.night!.spanMinutes, 432);
    expect(s.night!.asleepMinutes, 432 - 18);
    expect(s.night!.segments.first.stage, SleepStage.light);
  });

  testWidgets('home shows the night and the three numbers', (tester) async {
    await tester.pumpWidget(
      VoltgenApp(ring: MockRingDevice(), now: DateTime(2026, 12, 12)),
    );
    await tester.pumpAndSettle();
    expect(find.text('12月12日(土)'), findsOneWidget);
    expect(find.text('安静時心拍数'), findsOneWidget);
    expect(find.textContaining('6,840', findRichText: true), findsOneWidget);
    await tester.tap(find.text('睡眠').last);
    await tester.pumpAndSettle();
    expect(find.text('安静時心拍数'), findsNothing);
  });

  testWidgets('activity tab lists recent workouts in equal rows', (
    tester,
  ) async {
    await tester.pumpWidget(
      VoltgenApp(ring: MockRingDevice(), now: DateTime(2026, 12, 12)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('運動＆休息'));
    await tester.pumpAndSettle();
    expect(find.text('運動を記録'), findsOneWidget);
    expect(find.text('自動'), findsNWidgets(2));
    final xs = [
      for (final k in ['約 138 kcal', '約 104 kcal', '約 118 kcal', '約 236 kcal'])
        tester.getTopRight(find.text(k)).dx,
    ];
    expect(xs.toSet().length, 1);
  });

  testWidgets('my page starts with the ring card', (tester) async {
    await tester.pumpWidget(
      VoltgenApp(ring: MockRingDevice(), now: DateTime(2026, 12, 12)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('マイページ'));
    await tester.pumpAndSettle();
    // No name given: the card says リング, not the demo ring's own ルナ.
    expect(find.text('ルナ'), findsNothing);
    expect(find.text('リング'), findsNWidgets(2)); // card and row
    expect(find.text('78%'), findsOneWidget);
  });

  test('stage minutes add up to the whole night', () async {
    final s = await MockRingDevice().summaryFor(DateTime(2026, 12, 12));
    final by = stageMinutes(s.night!);
    expect(by.values.reduce((a, b) => a + b), 432);
    expect(by[SleepStage.deep], 88);
    expect(by[SleepStage.awake], 18);
  });

  testWidgets('sleep tab: scrubbing selects the stage under the finger', (
    tester,
  ) async {
    await tester.pumpWidget(
      VoltgenApp(ring: MockRingDevice(), now: DateTime(2026, 12, 12)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('睡眠').last);
    await tester.pumpAndSettle();
    // A night sits under its wake date, as on 週/月 and home.
    expect(find.text('12月12日(土)'), findsOneWidget);
    // Default selection is the first deep block: 38 min from 0:00.
    expect(find.text('0:00 – 0:38'), findsOneWidget);
    final scrub = find.byKey(const ValueKey('sleep-flow-scrub'));
    final box = tester.getRect(scrub);
    // 5 min into the night is the first light block (20 min from 23:40).
    final g = await tester.startGesture(
      Offset(box.left + box.width * 5 / 432, box.center.dy),
    );
    await tester.pump();
    expect(find.text('23:40 – 0:00'), findsOneWidget);
    // Slide to minute 230: the long REM block, 3:22 to 4:02.
    await g.moveTo(Offset(box.left + box.width * 120 / 432, box.center.dy));
    await g.moveTo(Offset(box.left + box.width * 230 / 432, box.center.dy));
    await tester.pump();
    expect(find.text('3:22 – 4:02'), findsOneWidget);
    await g.up();
    await tester.pumpAndSettle();
    expect(find.text('3:22 – 4:02'), findsOneWidget);
  });

  test('other days get a different but valid night', () async {
    final ring = MockRingDevice();
    final days = await loadDays(ring, DateTime(2026, 12, 6), 7);
    expect(days.length, 7);
    for (final d in days) {
      var at = 0;
      for (final s in d.night!.segments) {
        expect(s.startMin, at);
        at += s.minutes;
      }
    }
    expect(days.last.night!.asleepMinutes, 414);
    expect(averageAsleep(days), inInclusiveRange(330, 440));
  });

  testWidgets('sleep tab switches between day, week and month', (tester) async {
    await tester.pumpWidget(
      VoltgenApp(ring: MockRingDevice(), now: DateTime(2026, 12, 12)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('睡眠').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('range-week')));
    await tester.pumpAndSettle();
    expect(find.text('12月6日 – 12月12日'), findsOneWidget);
    expect(find.text('7日間の平均'), findsOneWidget);
    expect(find.text('ひと晩の流れ'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('range-month')));
    await tester.pumpAndSettle();
    expect(find.text('2026年12月'), findsOneWidget);
    expect(find.text('今月の平均'), findsOneWidget);
    expect(find.text('31'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('range-day')));
    await tester.pumpAndSettle();
    expect(find.text('ひと晩の流れ'), findsOneWidget);
  });

  group('home states', () {
    Future<void> show(WidgetTester tester, MockRingDevice ring) async {
      await tester.pumpWidget(
        VoltgenApp(ring: ring, now: DateTime(2026, 12, 12)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
    }

    testWidgets('disconnected asks to reconnect and hides the battery', (
      tester,
    ) async {
      await show(
        tester,
        MockRingDevice(
          initial: const RingStatus(link: RingLink.disconnected, name: 'ルナ'),
        ),
      );
      expect(find.text('ルナとつながっていません'), findsOneWidget);
      expect(find.text('未接続'), findsOneWidget);
      expect(find.text('78%'), findsNothing);
      await tester.tap(find.text('もう一度つなぐ'));
      await tester.pump();
      expect(find.textContaining('同期しています'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('ルナとつながっていません'), findsNothing);
      expect(find.text('78%'), findsOneWidget);
    });

    testWidgets('a night without the ring says so', (tester) async {
      await show(tester, MockRingDevice(hasNight: false));
      await tester.pumpAndSettle();
      expect(find.textContaining('昨夜の記録は'), findsOneWidget);
      expect(find.text('昨夜の眠り'), findsNothing);
      expect(find.textContaining('6,840', findRichText: true), findsOneWidget);
    });
  });

  testWidgets('relax flow: pick a length, breathe, finish', (tester) async {
    await tester.pumpWidget(
      VoltgenApp(ring: MockRingDevice(), now: DateTime(2026, 12, 12)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('運動＆休息'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('リラックスの時間'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('relax-1')));
    await tester.tap(find.text('はじめる'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('1:00'), findsOneWidget);
    expect(find.text('吸って'), findsOneWidget);
    // 4 s in, then out.
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('吐いて'), findsOneWidget);
    for (var i = 0; i < 56; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('おつかれさまでした'), findsOneWidget);
    expect(find.text('リラックスの時間 ・ 1 分'), findsOneWidget);
    await tester.tap(find.text('閉じる'));
    await tester.pumpAndSettle();
    // Back on the tab, as after 運動を記録.
    expect(find.text('はじめる'), findsNothing);
    expect(find.text('最近の運動'), findsOneWidget);
  });

  test('interval summary counts brisk rounds walked', () {
    const plan = IntervalPlan();
    int rounds(Duration d) =>
        IntervalSummaryScreen(plan: plan, walked: d).briskRounds;
    expect(plan.total, const Duration(minutes: 30));
    expect(rounds(Duration.zero), 0);
    expect(rounds(const Duration(seconds: 10)), 1);
    expect(rounds(const Duration(minutes: 6)), 1);
    expect(rounds(const Duration(minutes: 6, seconds: 1)), 2);
    expect(rounds(const Duration(minutes: 30)), 5);
  });

  testWidgets('interval walk alternates brisk and easy, then sums up',
      (tester) async {
    const plan = IntervalPlan(phase: Duration(seconds: 4), rounds: 2);
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => PillButton('go',
                onTap: () => Navigator.of(context).push(fadeRoute<void>(
                    const IntervalSessionScreen(plan: plan)))))));
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(find.text('3'), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(find.text('早歩き'), findsOneWidget);
    expect(find.text('1 / 2'), findsOneWidget);
    expect(find.text('0:04'), findsOneWidget);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(find.text('ゆっくり'), findsOneWidget);
    // Pausing holds the clock.
    await tester.tap(find.text('一時停止'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('一時停止中'), findsOneWidget);
    expect(find.text('0:04'), findsOneWidget);
    await tester.tap(find.text('再開する'));
    await tester.pump();
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pumpAndSettle();
    expect(find.text('おつかれさまでした'), findsOneWidget);
    expect(find.text('0:16'), findsOneWidget);
    expect(find.text('2 回'), findsOneWidget);
  });

  test('sport search keeps matching names only', () {
    expect(filterSports(frequentSports, ''), frequentSports);
    expect(filterSports(frequentSports, ' ング '),
        ['ウォーキング', 'ランニング', 'サイクリング', '筋力トレーニング']);
    expect(filterSports(frequentSports, 'テニス'), isEmpty);
  });

  testWidgets('record a workout: pick, time, pause, finish', (tester) async {
    await tester.pumpWidget(
        VoltgenApp(ring: MockRingDevice(), now: DateTime(2026, 12, 12)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('運動＆休息'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('運動を記録'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'ヨガ');
    await tester.pump();
    expect(find.text('水泳'), findsNothing);
    await tester.tap(find.text('ヨガ').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('記録中'), findsOneWidget);
    for (var i = 0; i < 65; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(find.text('1:05'), findsOneWidget);
    await tester.tap(find.text('一時停止'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 10));
    expect(find.text('1:05'), findsOneWidget);
    await tester.tap(find.text('終了する'));
    await tester.pumpAndSettle();
    expect(find.text('ヨガ'), findsOneWidget);
    expect(find.text('1:05'), findsOneWidget);
    await tester.tap(find.text('閉じる'));
    await tester.pumpAndSettle();
    expect(find.text('最近の運動'), findsOneWidget);
  });

  group('cycle', () {
    final cycle = CycleInfo(lastStart: DateTime(2026, 12, 2));
    final today = DateTime(2026, 12, 12);

    test('day, phase and next start', () {
      expect(cycle.dayOn(today), 11);
      expect(cycle.phaseOn(today), CyclePhase.afterPeriod);
      expect(cycle.nextStart(today), DateTime(2026, 12, 30));
      expect(cycle.daysUntilNext(today), 18);
      expect(cycle.phaseOn(DateTime(2026, 12, 2)), CyclePhase.period);
      expect(cycle.phaseOn(DateTime(2026, 12, 29)), CyclePhase.beforePeriod);
      // A late period is never assumed: the count goes on.
      expect(cycle.dayOn(DateTime(2027, 1, 2)), 32);
      expect(cycle.lateDays(DateTime(2027, 1, 2)), 3);
      expect(cycle.phaseOn(DateTime(2027, 1, 2)), CyclePhase.beforePeriod);
      expect(nextLine(cycle, DateTime(2027, 1, 2), 0), '予定から 3 日たっています');
      expect(nextLine(cycle, today, 3), '次の生理は 12月27日〜1月2日ごろ');
      // Phases cover every day exactly once.
      var at = 1;
      for (final (_, a, b) in cycle.ranges) {
        expect(a, at);
        at = b + 1;
      }
      expect(at, 29);
    });

    testWidgets('card shows only with cycle tracking and opens the page',
        (tester) async {
      await tester
          .pumpWidget(VoltgenApp(ring: MockRingDevice(), now: today));
      await tester.pumpAndSettle();
      expect(find.textContaining('日目'), findsNothing);

      await tester.pumpWidget(
          VoltgenApp(ring: MockRingDevice(), now: today, cycle: cycle));
      await tester.pumpAndSettle();
      await tester.tap(find.text('生理のあと ・ 11 日目'));
      await tester.pumpAndSettle();
      expect(find.text('次の生理は 12月30日ごろ'), findsOneWidget);
      expect(find.text('体が軽く感じやすいころです。'), findsOneWidget);
      // One sentence only: the other phases are not listed.
      expect(find.text('少しずつ、ゆっくりペースに。'), findsNothing);
    });

    test('recorded days move the estimate', () {
      final s = CycleStore(cycle, today: today);
      expect(s.isRecorded(DateTime(2026, 12, 2)), isTrue);
      expect(s.isRecorded(DateTime(2026, 12, 6)), isTrue);
      expect(s.isExpected(DateTime(2026, 12, 30)), isTrue);
      expect(s.isExpected(DateTime(2027, 1, 4)), isFalse);
      // Days ahead cannot be recorded.
      s.toggle(DateTime(2026, 12, 20), today: today);
      expect(s.isRecorded(DateTime(2026, 12, 20)), isFalse);
      // Days 9 and 10 after the start are too close to be a new cycle:
      // the count goes on from the same start.
      s.toggle(DateTime(2026, 12, 11), today: today);
      s.toggle(today, today: today);
      expect(s.info.lastStart, DateTime(2026, 12, 2));
      expect(s.info.dayOn(today), 11);
      expect(s.info.nextStart(today), DateTime(2026, 12, 30));
      s.toggle(DateTime(2026, 12, 11), today: today);
      s.toggle(today, today: today);
      // The period came early, 17 days after the last: the count restarts
      // from that day.
      final later = DateTime(2026, 12, 20);
      final e = CycleStore(cycle, today: later);
      e.toggle(DateTime(2026, 12, 19), today: later);
      e.toggle(later, today: later);
      expect(e.info.lastStart, DateTime(2026, 12, 19));
      expect(e.info.dayOn(later), 2);
      // One cycle of 17 days against her usual 28: (28 × 2 + 17) / 3.
      expect(e.info.nextStart(later), DateTime(2027, 1, 12));
      // Taking the days back restores the earlier estimate.
      e.toggle(DateTime(2026, 12, 19), today: later);
      e.toggle(later, today: later);
      expect(e.info.lastStart, DateTime(2026, 12, 2));
      expect(s.info.lastStart, DateTime(2026, 12, 2));
      // Usual lengths stay within sensible bounds.
      s.setCycleLength(30);
      expect(s.info.nextStart(today), DateTime(2027, 1, 1));
      s.setCycleLength(99);
      expect(s.cycleLength, CycleStore.maxCycle);
      s.setPeriodLength(0);
      expect(s.periodLength, CycleStore.minPeriod);
    });

    test('the estimate learns from her own records', () {
      DateTime d(int n) => DateTime(2026, 1, 1 + n);
      // Steady 30-day cycles beat the 28-day default.
      var e = CycleEstimate.from([d(0), d(30), d(60), d(90)], usual: 28);
      expect(e.cycleLength, 30);
      expect(e.spread, 0);
      // One cycle only: her setting still counts.
      e = CycleEstimate.from([d(0), d(32)], usual: 28);
      expect(e.cycleLength, 29);
      // A missed record (about double) does not stretch the estimate.
      e = CycleEstimate.from([d(0), d(29), d(58), d(116), d(145)], usual: 28);
      expect(e.cycleLength, 29);
      // An uneven cycle gives a span instead of one day.
      e = CycleEstimate.from([d(0), d(26), d(60), d(87), d(121)], usual: 28);
      expect(e.spread, greaterThanOrEqualTo(3));

      // In the store: a one-day break is still the same period.
      final s = CycleStore(cycle, today: DateTime(2027, 2, 1));
      for (final day in [1, 2, 4]) {
        s.toggle(DateTime(2027, 1, day), today: DateTime(2027, 2, 1));
      }
      expect(s.starts, [DateTime(2026, 12, 2), DateTime(2027, 1, 1)]);
      expect(s.info.lastStart, DateTime(2027, 1, 1));
      // 30 days once, blended with the 28 she set: (28*2 + 30) / 3.
      expect(s.cycleLength, 29);
    });

    testWidgets('page records today, adjusts the estimate and hides itself',
        (tester) async {
      // The device unlock is real now: the test stands in for it.
      final real = deviceAuth;
      deviceAuth = _AllowAuth();
      addTearDown(() => deviceAuth = real);
      await tester.binding.setSurfaceSize(const Size(390, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
          VoltgenApp(ring: MockRingDevice(), now: today, cycle: cycle));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('cycle-card')));
      await tester.tap(find.byKey(const ValueKey('cycle-card')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const ValueKey('cycle-today')));
      await tester.tap(find.text('今日、生理がきた'));
      await tester.pumpAndSettle();
      // Ten days after the last start: recorded, but not a new cycle.
      expect(find.text('今日の記録を消す'), findsOneWidget);
      expect(find.text('次の生理は 12月30日ごろ'), findsOneWidget);
      await tester.tap(find.text('今日の記録を消す'));
      await tester.pumpAndSettle();
      expect(find.text('次の生理は 12月30日ごろ'), findsOneWidget);

      // A tap on a past day records it: the period began a day earlier.
      await tester.ensureVisible(find.byKey(const ValueKey('cycle-day-12-1')));
      await tester.tap(find.byKey(const ValueKey('cycle-day-12-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('cycle-mark-period')));
      await tester.pumpAndSettle();
      expect(find.text('次の生理は 12月29日ごろ'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('cycle-day-12-1')));
      await tester.pumpAndSettle();
      expect(find.text('次の生理は 12月30日ごろ'), findsOneWidget);

      await tester
          .ensureVisible(find.byKey(const ValueKey('cycle-len-plus')));
      await tester.tap(find.byKey(const ValueKey('cycle-len-plus')));
      await tester.pumpAndSettle();
      expect(find.text('29 日'), findsOneWidget);
      expect(find.text('次の生理は 12月31日ごろ'), findsOneWidget);

      await tester.ensureVisible(find.byKey(const ValueKey('cycle-lock')));
      await tester.tap(find.byKey(const ValueKey('cycle-hide')));
      await tester.tap(find.byKey(const ValueKey('cycle-lock')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('back')));
      await tester.tap(find.byKey(const ValueKey('back')));
      await tester.pumpAndSettle();

      // Home no longer says where she is in her cycle.
      expect(find.textContaining('日目'), findsNothing);
      expect(find.text('リズム'), findsOneWidget);
      // The page opens only after unlocking.
      await tester.tap(find.byKey(const ValueKey('cycle-card')));
      await tester.pumpAndSettle();
      expect(find.textContaining('次の生理'), findsNothing);
      await tester.tap(find.text('ロックを解除'));
      await tester.pumpAndSettle();
      expect(find.textContaining('次の生理'), findsOneWidget);
    });
  });

  group('second review', () {
    final today = DateTime(2026, 12, 12);

    test('an empty cycle store waits for the first recorded day', () {
      final s = CycleStore(null, today: today);
      expect(s.hasData, isFalse);
      expect(s.cycleLength, 28);
      expect(s.isExpected(DateTime(2026, 12, 30)), isFalse);
      s.setCycleLength(30);
      s.toggle(DateTime(2026, 12, 10), today: today);
      expect(s.hasData, isTrue);
      expect(s.info.dayOn(today), 3);
      expect(s.info.nextStart(today), DateTime(2027, 1, 9));
    });

    testWidgets('the cycle page starts from nothing', (tester) async {
      final s = CycleStore(null, today: today);
      await tester.binding.setSurfaceSize(const Size(390, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester
          .pumpWidget(MaterialApp(home: CycleScreen(store: s, today: today)));
      expect(find.text('最後の生理が始まった日を\n選んでください。'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('cycle-day-12-8')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('cycle-mark-period')));
      await tester.pumpAndSettle();
      expect(find.text('次の生理は 1月5日ごろ'), findsOneWidget);
    });

    testWidgets('a recent workout opens its detail', (tester) async {
      await tester.pumpWidget(VoltgenApp(ring: MockRingDevice(), now: today));
      await tester.pumpAndSettle();
      await tester.tap(find.text('運動＆休息'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('筋力トレーニング'));
      await tester.tap(find.text('筋力トレーニング'));
      await tester.pumpAndSettle();
      expect(find.text('約 104 kcal'), findsOneWidget);
      expect(find.text('手動'), findsOneWidget);
    });

    testWidgets('マイページ has no row that looks tappable and is not',
        (tester) async {
      await tester.pumpWidget(VoltgenApp(ring: MockRingDevice(), now: today));
      await tester.pumpAndSettle();
      await tester.tap(find.text('マイページ'));
      await tester.pumpAndSettle();
      expect(find.text('準備中'), findsNothing); // リング opens its page
      expect(find.text('リング'), findsNWidgets(2)); // card and row
      await tester.tap(find.text('アカウント'));
      await tester.pumpAndSettle();
      expect(find.text('ログイン方法'), findsOneWidget);
    });
  });

  group('review fixes', () {
    test('run clock follows the wall clock and banks paused time', () {
      var now = DateTime(2026, 12, 12, 7);
      withClock(Clock(() => now), () {
        final c = RunClock()..start();
        // The app sits in the background for ten minutes: no timer fires.
        now = now.add(const Duration(minutes: 10));
        expect(c.elapsed, const Duration(minutes: 10));
        c.pause();
        now = now.add(const Duration(minutes: 5));
        expect(c.elapsed, const Duration(minutes: 10));
        c.start();
        now = now.add(const Duration(seconds: 30));
        expect(c.elapsed, const Duration(minutes: 10, seconds: 30));
      });
    });

    testWidgets('a reconnect is still shown after leaving the tab',
        (tester) async {
      await tester.pumpWidget(VoltgenApp(
          ring: MockRingDevice(
              initial:
                  const RingStatus(link: RingLink.disconnected, name: 'ルナ')),
          now: DateTime(2026, 12, 12)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('もう一度つなぐ'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('未接続'), findsNothing);
      await tester.tap(find.text('マイページ'));
      await tester.pumpAndSettle();
      expect(find.text('接続中'), findsOneWidget);
      await tester.tap(find.text('ホーム'));
      await tester.pumpAndSettle();
      expect(find.text('未接続'), findsNothing);
      expect(find.text('昨夜の眠り'), findsOneWidget);
    });

    testWidgets('a tab keeps its state while another is shown',
        (tester) async {
      await tester.pumpWidget(
          VoltgenApp(ring: MockRingDevice(), now: DateTime(2026, 12, 12)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('睡眠').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('range-week')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ホーム'));
      await tester.pumpAndSettle();
      expect(find.text('7日間の平均'), findsNothing);
      await tester.tap(find.text('睡眠').last);
      await tester.pumpAndSettle();
      expect(find.text('7日間の平均'), findsOneWidget);
    });

    test('a long period in a short cycle leaves no empty phase', () {
      final c = CycleInfo(
          lastStart: DateTime(2026, 12, 2), cycleLength: 21, periodLength: 10);
      for (final (_, a, b) in c.ranges) {
        expect(b, greaterThanOrEqualTo(a));
      }
      expect(c.ranges.length, 3);
    });
  });

  group('design parity', () {
    test('night and week sentences', () {
      expect(nightSentence(432), 'よく眠れた夜でした。');
      expect(nightSentence(400), 'いつも通りの夜でした。');
      expect(nightSentence(300), '少し短めの夜でした。');
      expect(weekSentence(400, 382), '睡眠が 18 分伸びました');
      expect(weekSentence(380, 400), '睡眠が 20 分短くなりました');
      expect(weekSentence(400, 398), '睡眠はほぼ変わりません');
      expect(weekSentence(0, 398), '記録がたまると表示されます');
    });

    testWidgets('home has the sentence and the weekly row', (tester) async {
      await tester.pumpWidget(
          VoltgenApp(ring: MockRingDevice(), now: DateTime(2026, 12, 12)));
      await tester.pumpAndSettle();
      expect(find.text('いつも通りの夜でした。'), findsOneWidget);
      await tester.ensureVisible(find.text('今週のまとめ'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('今週のまとめ'));
      await tester.pumpAndSettle();
      expect(find.text('7日間の平均'), findsOneWidget);
    });
  });
}

/// A device with a passcode whose owner always gets through.
class _AllowAuth implements DeviceAuth {
  @override
  Future<bool> available() async => true;

  @override
  Future<bool> authenticate(String reason) async => true;
}
