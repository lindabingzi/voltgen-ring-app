import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voltgen_ring/ring/models.dart';
import 'package:voltgen_ring/ring/ring_device.dart';
import 'package:voltgen_ring/screens/activity/interval_walk.dart';
import 'package:voltgen_ring/screens/activity/record_workout.dart';
import 'package:voltgen_ring/screens/activity/relax.dart';
import 'package:voltgen_ring/screens/detail/all_data_screen.dart';
import 'package:voltgen_ring/screens/detail/metric_detail_screen.dart';
import 'package:voltgen_ring/screens/detail/metrics.dart';
import 'package:voltgen_ring/screens/settings/data_ai_screen.dart';
import 'package:voltgen_ring/screens/settings/monitoring_screen.dart';
import 'package:voltgen_ring/screens/settings/notify_screen.dart';
import 'package:voltgen_ring/screens/settings/settings_state.dart';
import 'package:voltgen_ring/widgets/run_clock.dart';

/// A ring whose every day is decided by the test.
class FakeRing implements RingDevice {
  FakeRing(this.day);
  final DailySummary Function(DateTime) day;

  @override
  Stream<RingStatus> get status =>
      Stream.value(const RingStatus(link: RingLink.connected));

  @override
  Future<void> sync() async {}

  @override
  Future<DailySummary> summaryFor(DateTime d) async => day(d);
}

SleepNight night(DateTime day, {int deep = 60, int light = 300}) => SleepNight(
  bedtime: day.subtract(const Duration(minutes: 30)),
  segments: [
    SleepSegment(SleepStage.light, 0, light),
    SleepSegment(SleepStage.deep, light, deep),
  ],
);

String bigText(WidgetTester t) => t
    .widget<Text>(find.byKey(const ValueKey('detail-big')))
    .textSpan!
    .toPlainText();

Future<void> seg(WidgetTester t, String name) async {
  await t.tap(find.byKey(ValueKey('seg-$name')));
  await t.pumpAndSettle();
}

Widget app(Widget home) => MaterialApp(home: home);

/// Runs [body] with a clock that the test can push forward or back.
Future<void> skewed(
  Future<void> Function(void Function(Duration) jump) body,
) {
  final base = clock;
  var skew = Duration.zero;
  return withClock(
    Clock(() => base.now().add(skew)),
    () => body((d) => skew += d),
  );
}

void main() {
  group('sessions', () {
    test('a clock set back does not give negative time', () {
      var now = DateTime(2026, 12, 12, 10);
      withClock(Clock(() => now), () {
        final c = RunClock()..start();
        now = now.add(const Duration(seconds: 40));
        expect(c.elapsed, const Duration(seconds: 40));
        now = now.subtract(const Duration(minutes: 30));
        expect(c.elapsed, const Duration(seconds: 40));
        now = now.add(const Duration(seconds: 5));
        expect(c.elapsed, const Duration(seconds: 45));
        c.pause();
        now = now.subtract(const Duration(hours: 2));
        expect(c.elapsed, const Duration(seconds: 45));
        c.start();
        now = now.add(const Duration(seconds: 1));
        expect(c.elapsed, const Duration(seconds: 46));
      });
    });

    testWidgets('relax: 1, 3 and 5 minutes end exactly', (t) async {
      for (final m in [1, 3, 5]) {
        await t.pumpWidget(app(const RelaxStartScreen()));
        await t.tap(find.byKey(ValueKey('relax-$m')));
        await t.pump();
        await t.tap(find.text('はじめる'));
        await t.pump();
        await t.pump(const Duration(milliseconds: 400));
        expect(find.text('$m:00'), findsOneWidget);
        await t.pump(Duration(seconds: m * 60 - 2));
        await t.pump(const Duration(seconds: 1));
        expect(find.text('0:01'), findsOneWidget);
        expect(find.text('おつかれさまでした'), findsNothing);
        await t.pump(const Duration(seconds: 1));
        await t.pump(const Duration(seconds: 1));
        expect(find.text('リラックスの時間 ・ $m 分'), findsOneWidget);
        await t.tap(find.text('閉じる'));
        await t.pumpAndSettle();
        expect(find.text('はじめる'), findsOneWidget);
        await t.pumpWidget(const SizedBox());
      }
    });

    testWidgets('relax: leaving early and a clock set back', (t) async {
      await skewed((jump) async {
        await t.pumpWidget(app(const RelaxStartScreen()));
        await t.tap(find.text('はじめる'));
        await t.pump();
        await t.pump(const Duration(seconds: 10));
        jump(const Duration(minutes: -30));
        await t.pump(const Duration(seconds: 1));
        // Time already spent stays, and it goes on from there.
        expect(find.text('2:50'), findsOneWidget);
        await t.pump(const Duration(seconds: 9));
        expect(find.text('2:41'), findsOneWidget);
        await t.tap(find.text('おわる'));
        await t.pumpAndSettle();
        expect(find.text('はじめる'), findsOneWidget);
      });
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('relax: back from the background after the end', (t) async {
      await skewed((jump) async {
        await t.pumpWidget(app(const RelaxSessionScreen(
          total: Duration(minutes: 1),
        )));
        await t.pump(const Duration(seconds: 5));
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        jump(const Duration(minutes: 30));
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await t.pump(const Duration(seconds: 1));
        await t.pump(const Duration(seconds: 1));
        expect(find.text('リラックスの時間 ・ 1 分'), findsOneWidget);
      });
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('interval walk: every phase boundary and the last phase', (
      t,
    ) async {
      await t.pumpWidget(app(const IntervalSessionScreen(plan: IntervalPlan())));
      await t.pump(const Duration(seconds: 3));
      for (var i = 0; i < 10; i++) {
        expect(find.text(i.isEven ? '早歩き' : 'ゆっくり'), findsOneWidget);
        expect(find.text('${i ~/ 2 + 1} / 5'), findsOneWidget);
        expect(find.text('3:00'), findsOneWidget);
        await t.pump(const Duration(seconds: 179));
        expect(find.text('0:01'), findsOneWidget);
        expect(find.text('${i ~/ 2 + 1} / 5'), findsOneWidget);
        await t.pump(const Duration(seconds: 1));
      }
      await t.pumpAndSettle();
      expect(find.text('30:00'), findsOneWidget);
      expect(find.text('5 回'), findsOneWidget);
    });

    testWidgets('interval walk: back from the background after the plan', (
      t,
    ) async {
      await skewed((jump) async {
        await t.pumpWidget(
          app(const IntervalSessionScreen(plan: IntervalPlan())),
        );
        await t.pump(const Duration(seconds: 3));
        await t.pump(const Duration(seconds: 20));
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        jump(const Duration(hours: 3));
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        // The user taps pause before the next tick.
        await t.tap(find.text('一時停止'));
        await t.pump();
        expect(find.text('6 / 5'), findsNothing);
        await t.pump(const Duration(seconds: 2));
        await t.pumpAndSettle();
        // Either the summary, or a paused screen that is still inside the
        // plan.
        if (find.text('終了する').evaluate().isNotEmpty) {
          expect(find.text('5 / 5'), findsOneWidget);
          await t.tap(find.text('終了する'));
          await t.pumpAndSettle();
        }
        expect(find.text('30:00'), findsOneWidget);
        expect(find.text('5 回'), findsOneWidget);
      });
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('interval walk: pause, a clock set back, resume, stop', (
      t,
    ) async {
      await skewed((jump) async {
        await t.pumpWidget(
          app(const IntervalSessionScreen(plan: IntervalPlan())),
        );
        await t.pump(const Duration(seconds: 3));
        await t.pump(const Duration(seconds: 200));
        expect(find.text('ゆっくり'), findsOneWidget);
        expect(find.text('2:40'), findsOneWidget);
        jump(const Duration(minutes: -30));
        await t.pump(const Duration(seconds: 1));
        // Time already walked is not taken away.
        expect(find.text('2:40'), findsOneWidget);
        await t.pump(const Duration(seconds: 1));
        expect(find.text('2:39'), findsOneWidget);
        expect(find.text('1 / 5'), findsOneWidget);
        await t.tap(find.text('一時停止'));
        await t.pump();
        await t.tap(find.text('終了する'));
        await t.pumpAndSettle();
        expect(find.text('おつかれさまでした'), findsOneWidget);
        expect(find.text('3:21'), findsOneWidget);
        expect(find.text('1 回'), findsOneWidget);
      });
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('interval walk: leaving during the countdown', (t) async {
      await t.pumpWidget(app(const IntervalIntroScreen()));
      await t.tap(find.text('はじめる'));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.text('2'), findsOneWidget);
      final NavigatorState nav = t.state(find.byType(Navigator));
      nav.pop();
      await t.pumpAndSettle();
      expect(find.text('はじめる'), findsOneWidget);
      await t.pump(const Duration(seconds: 10));
      expect(find.text('はじめる'), findsOneWidget);
    });

    test('interval summary: nothing walked, one second, over the plan', () {
      IntervalSummaryScreen s(int sec) => IntervalSummaryScreen(
        plan: const IntervalPlan(),
        walked: Duration(seconds: sec),
      );
      expect(s(0).briskRounds, 0);
      expect(s(1).briskRounds, 1);
      expect(s(180).briskRounds, 1);
      expect(s(360).briskRounds, 1);
      expect(s(361).briskRounds, 2);
      expect(s(1800).briskRounds, 5);
      expect(s(99999).briskRounds, 5);
    });

    test('time of a workout: under and over an hour', () {
      expect(clockOf(Duration.zero), '0:00');
      expect(clockOf(const Duration(seconds: 59)), '0:59');
      expect(clockOf(const Duration(minutes: 59, seconds: 59)), '59:59');
      expect(clockOf(const Duration(hours: 1)), '1:00:00');
      expect(
        clockOf(const Duration(hours: 3, minutes: 5, seconds: 7)),
        '3:05:07',
      );
    });

    for (final w in [320.0, 390.0]) {
      testWidgets('recording for 3 hours fits $w pt', (t) async {
        t.view.physicalSize = Size(w, 700);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        await skewed((jump) async {
          await t.pumpWidget(
            app(const WorkoutRecordingScreen(sport: 'ランニング')),
          );
          t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
          jump(const Duration(hours: 3, minutes: 5, seconds: 6));
          t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
          await t.pump(const Duration(seconds: 1));
          final time = find.text('3:05:07');
          expect(time, findsOneWidget);
          // One line, inside the screen.
          expect(t.getSize(time).height, lessThan(100));
          final r = t.getRect(time);
          expect(r.left, greaterThanOrEqualTo(0));
          expect(r.right, lessThanOrEqualTo(w));
          await t.tap(find.text('終了する'));
          await t.pumpAndSettle();
          expect(find.text('ランニング'), findsOneWidget);
          expect(find.text('3:05:07'), findsOneWidget);
        });
        await t.pumpWidget(const SizedBox());
      });
    }

    testWidgets('recording: pause, resume, back while paused', (t) async {
      await t.pumpWidget(app(const SportPickerScreen()));
      await t.tap(find.text('ヨガ'));
      await t.pumpAndSettle();
      await t.pump(const Duration(seconds: 5));
      expect(find.text('0:05'), findsOneWidget);
      await t.tap(find.text('一時停止'));
      await t.pump(const Duration(minutes: 10));
      expect(find.text('0:05'), findsOneWidget);
      expect(find.text('一時停止中'), findsOneWidget);
      await t.tap(find.text('再開する'));
      await t.pump(const Duration(seconds: 2));
      expect(find.text('0:07'), findsOneWidget);
      await t.tap(find.text('一時停止'));
      await t.pump();
      final NavigatorState nav = t.state(find.byType(Navigator));
      await nav.maybePop();
      await t.pumpAndSettle();
      // Back asks first; the session is still there behind the question.
      expect(find.text('記録を破棄しますか？'), findsOneWidget);
      expect(find.text('一時停止中'), findsOneWidget);
      await t.tap(find.text('破棄する'));
      await t.pumpAndSettle();
      expect(find.text('一時停止中'), findsNothing);
      await t.pump(const Duration(seconds: 5));
    });

    testWidgets('recording: finishing at once shows 0:00', (t) async {
      await t.pumpWidget(app(const WorkoutRecordingScreen(sport: 'ヨガ')));
      await t.tap(find.text('終了する'));
      await t.pumpAndSettle();
      expect(find.text('ヨガ'), findsOneWidget);
      expect(find.text('0:00'), findsOneWidget);
    });

    test('sport search: kana, spaces, case', () {
      const all = [...frequentSports, 'HIIT'];
      expect(filterSports(all, 'らん'), ['ランニング']);
      expect(filterSports(all, 'きんりょく'), ['筋力トレーニング']);
      expect(filterSports(all, ' ヨガ　'), ['ヨガ']);
      expect(filterSports(all, 'hiit'), ['HIIT']);
      expect(filterSports(all, 'ー'), ['ウォーキング', '筋力トレーニング']);
    });

    testWidgets('sport picker: no match says so, clearing brings all back', (
      t,
    ) async {
      await t.pumpWidget(app(const SportPickerScreen()));
      await t.enterText(find.byType(TextField), 'カバディ');
      await t.pump();
      expect(find.text('ヨガ'), findsNothing);
      expect(find.text('見つかりませんでした'), findsOneWidget);
      await t.enterText(find.byType(TextField), '');
      await t.pump();
      expect(find.text('見つかりませんでした'), findsNothing);
      for (final s in frequentSports) {
        expect(find.text(s), findsOneWidget);
      }
    });

    testWidgets('sport picker: a long list scrolls to its last row', (t) async {
      final many = [for (var i = 1; i <= 176; i++) '種目 $i'];
      await t.pumpWidget(app(SportPickerScreen(sports: many)));
      await t.drag(find.text('種目 3'), const Offset(0, -20000));
      await t.pumpAndSettle();
      await t.tap(find.text('種目 176'));
      await t.pumpAndSettle();
      expect(find.text('記録中'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    });
  });

  group('formatting', () {
    test('sleep time rounds to the minute before splitting', () {
      expect(Metric.sleep.format(419.6), '7:00');
      expect(Metric.sleep.format(419.4), '6:59');
      expect(Metric.sleep.format(0), '0:00');
      expect(Metric.sleep.format(605), '10:05');
    });

    test('skin temperature has no minus zero', () {
      expect(Metric.temp.format(-0.04), isNot(contains('−')));
      expect(Metric.temp.format(-0.04), Metric.temp.format(0));
      expect(Metric.temp.format(-0.05), '−0.1');
      expect(Metric.temp.format(0.25), '+0.3');
    });

    test('thousands separators', () {
      expect(grouped(0), '0');
      expect(grouped(999), '999');
      expect(grouped(1000), '1,000');
      expect(grouped(12345), '12,345');
      expect(grouped(1234567), '1,234,567');
      expect(Metric.steps.format(9999.6), '10,000');
      expect(Metric.steps.format(null), '—');
      expect(Metric.distance.format(0), '0.0');
    });
  });

  group('metric detail', () {
    final dates = {
      'new year': DateTime(2027, 1, 1),
      'march 1': DateTime(2027, 3, 1),
      'leap day': DateTime(2028, 2, 29),
      'dec 31': DateTime(2026, 12, 31),
    };
    for (final e in dates.entries) {
      testWidgets('ranges ending on ${e.key}', (t) async {
        final today = e.value;
        // Steps are 100 × day of month, so averages are easy to check.
        final ring = FakeRing(
          (d) => DailySummary(
            day: d,
            night: night(d),
            restingHeartRate: 50 + d.day % 7,
            hrvMs: 40,
            steps: d.day * 100,
          ),
        );
        await t.pumpWidget(
          app(
            MetricDetailScreen(ring: ring, today: today, metric: Metric.steps),
          ),
        );
        await t.pumpAndSettle();
        String md(DateTime d) => '${d.month}月${d.day}日';
        List<DateTime> lastDays(int n) => [
          for (var i = n - 1; i >= 0; i--)
            DateTime(today.year, today.month, today.day - i),
        ];
        String avg(Iterable<DateTime> ds) => grouped(
          (ds.map((d) => d.day * 100).reduce((a, b) => a + b) / ds.length)
              .round(),
        );

        // Week.
        final w = lastDays(7);
        final wEnd = w.first.month == w.last.month
            ? '${w.last.day}日'
            : md(w.last);
        expect(find.text('1日の平均 ・ ${md(w.first)}〜$wEnd'), findsOneWidget);
        expect(bigText(t), '${avg(w)} 歩');
        const wd = ['月', '火', '水', '木', '金', '土', '日'];
        final chart = t.widget<BarChart>(find.byType(BarChart));
        expect(chart.labels, [for (final d in w) wd[d.weekday - 1]]);
        expect(chart.values, [for (final d in w) d.day * 100]);

        // Month.
        await seg(t, '月');
        final m = lastDays(30);
        expect(
          find.text('1日の平均 ・ ${md(m.first)}〜${md(m.last)}'),
          findsOneWidget,
        );
        expect(bigText(t), '${avg(m)} 歩');
        final mc = t.widget<BarChart>(find.byType(BarChart));
        expect(mc.values.length, 30);
        for (var i = 0; i < 30; i++) {
          if (mc.labels[i].isNotEmpty) expect(mc.labels[i], '${m[i].day}');
        }

        // Six months: six calendar months ending with this one.
        await seg(t, '6か月');
        final months = [
          for (var i = 5; i >= 0; i--) DateTime(today.year, today.month - i),
        ];
        final hc = t.widget<BarChart>(find.byType(BarChart));
        expect(hc.labels, [for (final mo in months) '${mo.month}月']);
        expect(
          find.text('1日の平均 ・ ${months.first.month}月〜${months.last.month}月'),
          findsOneWidget,
        );
        // Every month is whole, apart from the current one.
        final inRange = <DateTime>[];
        for (var d = months.first;
            !d.isAfter(today);
            d = DateTime(d.year, d.month, d.day + 1)) {
          inRange.add(d);
        }
        for (var i = 0; i < 6; i++) {
          final ds = inRange.where(
            (d) => d.year == months[i].year && d.month == months[i].month,
          );
          expect(
            (hc.values[i]! - ds.map((d) => d.day * 100).reduce((a, b) => a + b) / ds.length)
                .abs(),
            lessThan(.001),
            reason: 'bar of ${months[i].month}月',
          );
        }
        // The big number is the average of the days, not of the bars.
        expect(bigText(t), '${avg(inRange)} 歩');

        // Day.
        await seg(t, '日');
        expect(find.text('今日の歩数'), findsOneWidget);
        expect(bigText(t), '${grouped(today.day * 100)} 歩');
        // Not the demo ring: there are no hour-by-hour values to draw
        // (the demo's chart is checked in bug3_real_ring_test.dart).
        expect(find.byType(BarChart), findsNothing);
      });
    }

    testWidgets('days without data leave gaps and are not counted', (t) async {
      final today = DateTime(2026, 12, 12);
      final ring = FakeRing(
        (d) => d.day.isEven
            ? DailySummary(day: d, steps: 0, restingHeartRate: 60)
            : DailySummary(day: d),
      );
      await t.pumpWidget(
        app(MetricDetailScreen(ring: ring, today: today, metric: Metric.steps)),
      );
      await t.pumpAndSettle();
      // 6..12: even days are 0, odd days missing.
      final c = t.widget<BarChart>(find.byType(BarChart));
      expect(c.values, [0, null, 0, null, 0, null, 0]);
      expect(bigText(t), '0 歩');
      expect(t.takeException(), isNull);
      for (final s in ['月', '6か月', '日']) {
        await seg(t, s);
        expect(t.takeException(), isNull);
      }
    });

    testWidgets('no data at all shows a dash, no card, no error', (t) async {
      final ring = FakeRing((d) => DailySummary(day: d));
      for (final m in [Metric.sleep, Metric.rhr, Metric.hrv, Metric.steps]) {
        await t.pumpWidget(
          app(
            MetricDetailScreen(
              key: ValueKey(m),
              ring: ring,
              today: DateTime(2027, 1, 1),
              metric: m,
            ),
          ),
        );
        await t.pumpAndSettle();
        for (final s in ['日', '週', '月', '6か月']) {
          if (find.byKey(ValueKey('seg-$s')).evaluate().isEmpty) continue;
          await seg(t, s);
          expect(bigText(t), startsWith('—'), reason: '${m.name} $s');
          expect(t.takeException(), isNull);
        }
        expect(find.textContaining('過去 30 日'), findsNothing);
        expect(find.text('歩数と眠り'), findsNothing);
      }
    });

    testWidgets('resting heart rate card is computed from the last 30 days', (
      t,
    ) async {
      final today = DateTime(2026, 12, 12);
      // 40 days ago and older: 90. Last 30 days: 52..60, today 70.
      final ring = FakeRing((d) {
        final ago = today.difference(d).inDays;
        return DailySummary(
          day: d,
          restingHeartRate: ago == 0 ? 70 : (ago >= 30 ? 90 : 52 + ago % 9),
        );
      });
      await t.pumpWidget(
        app(MetricDetailScreen(ring: ring, today: today, metric: Metric.rhr)),
      );
      await t.pumpAndSettle();
      expect(bigText(t), '70 bpm');
      expect(find.text('いつもより高めです'), findsOneWidget);
      expect(find.text('過去 30 日は 52〜70 bpm'), findsOneWidget);
    });

    testWidgets('steps and sleep sentence follows the data', (t) async {
      final today = DateTime(2026, 12, 12);
      Future<void> show(int deepAfterBusy, int deepAfterQuiet) async {
        // Odd days are busy (9,000 steps). The night after belongs to the
        // next, even, day.
        final ring = FakeRing(
          (d) => DailySummary(
            day: d,
            steps: d.day.isOdd ? 9000 : 3000,
            night: night(
              d,
              deep: d.subtract(const Duration(days: 1)).day.isOdd
                  ? deepAfterBusy
                  : deepAfterQuiet,
            ),
          ),
        );
        await t.pumpWidget(
          app(
            MetricDetailScreen(
              key: UniqueKey(),
              ring: ring,
              today: today,
              metric: Metric.steps,
            ),
          ),
        );
        await t.pumpAndSettle();
      }

      await show(80, 58);
      expect(find.textContaining('平均 22 分長く'), findsOneWidget);
      // No difference, or the other way round: nothing is claimed.
      await show(60, 60);
      expect(find.text('歩数と眠り'), findsNothing);
      await show(50, 80);
      expect(find.text('歩数と眠り'), findsNothing);
    });

    testWidgets('blood pressure shows both numbers, like the list', (t) async {
      final today = DateTime(2026, 12, 12);
      final ring = MockRingDevice();
      final days = await loadMetrics(ring, today, 7);
      final sys = average(days.map((d) => d.bpSys))!.round();
      final dia = average(days.map((d) => d.bpDia))!.round();
      await t.pumpWidget(
        app(MetricDetailScreen(ring: ring, today: today, metric: Metric.bp)),
      );
      await t.pumpAndSettle();
      expect(bigText(t), '$sys/$dia mmHg');
      expect(find.text('推定した参考値です。医療機器ではありません。'), findsOneWidget);
    });

    testWidgets('workouts are counted, not averaged to zero', (t) async {
      final today = DateTime(2026, 12, 12);
      await t.pumpWidget(
        app(
          MetricDetailScreen(
            ring: MockRingDevice(),
            today: today,
            metric: Metric.workouts,
          ),
        ),
      );
      await t.pumpAndSettle();
      // Fixture: Dec 9 (1), Dec 11 (1), Dec 12 (2).
      final c = t.widget<BarChart>(find.byType(BarChart));
      expect(c.values, [0, 0, 0, 1, 0, 1, 2]);
      expect(bigText(t), '4 回');
      expect(find.text('合計 ・ 12月6日〜12日'), findsOneWidget);
      await seg(t, '月');
      expect(bigText(t), '4 回');
      await seg(t, '6か月');
      expect(bigText(t), '4 回');
      expect(find.text('合計 ・ 7月〜12月'), findsOneWidget);
    });

    testWidgets('all data: each value equals today on its detail page', (
      t,
    ) async {
      for (final today in [DateTime(2026, 12, 12), DateTime(2027, 1, 1)]) {
        final ring = MockRingDevice();
        final m = (await loadMetrics(ring, today, 183)).last;
        await t.pumpWidget(
          app(AllDataScreen(key: UniqueKey(), ring: ring, today: today)),
        );
        await t.pumpAndSettle();
        for (final k in Metric.values) {
          final row = find.byKey(ValueKey('metric-${k.name}'));
          await t.scrollUntilVisible(
            row,
            100,
            scrollable: find.byType(Scrollable).first,
          );
          final want =
              '${k.format(k.value(m), day: m)}'
              '${k.unit.isEmpty ? '' : ' ${k.unit}'}';
          expect(
            find.descendant(of: row, matching: find.text(want)),
            findsOneWidget,
            reason: '${k.name} on $today',
          );
        }
        // The two day views show the same number.
        for (final k in [Metric.rhr, Metric.steps]) {
          await t.pumpWidget(
            app(
              MetricDetailScreen(
                key: UniqueKey(),
                ring: ring,
                today: today,
                metric: k,
                initial: DetailRange.day,
              ),
            ),
          );
          await t.pumpAndSettle();
          expect(bigText(t), '${k.format(k.value(m))} ${k.unit}');
        }
      }
    });

    testWidgets('all data: every row opens its page and comes back', (t) async {
      await t.pumpWidget(
        app(AllDataScreen(ring: MockRingDevice(), today: DateTime(2026, 12, 12))),
      );
      await t.pumpAndSettle();
      for (final k in Metric.values) {
        final row = find.byKey(ValueKey('metric-${k.name}'));
        await t.scrollUntilVisible(
          row,
          100,
          scrollable: find.byType(Scrollable).first,
        );
        await t.tap(row);
        await t.pumpAndSettle();
        expect(find.byKey(const ValueKey('detail-big')), findsOneWidget);
        expect(find.text(k.label), findsWidgets);
        await t.tap(find.byKey(const ValueKey('back')).last);
        await t.pumpAndSettle();
        expect(find.byKey(const ValueKey('detail-big')), findsNothing);
      }
    });
  });

  group('data and AI', () {
    test('summary numbers follow the data, across a year end', () async {
      final today = DateTime(2027, 1, 5);
      final ring = FakeRing(
        (d) => DailySummary(
          day: d,
          // Bed at 23:40 and 0:20 in turns: mean 0:00, ±20 min.
          night: SleepNight(
            bedtime: d.day.isEven
                ? d.subtract(const Duration(minutes: 20))
                : d.add(const Duration(minutes: 20)),
            segments: const [SleepSegment(SleepStage.light, 0, 419)],
          ),
          restingHeartRate: d.day.isEven ? 60 : 61,
          hrvMs: 40,
          steps: 12345,
        ),
      );
      final s = aiSummary(await loadMetrics(ring, today, 30));
      expect(s, startsWith('12/7〜1/5 の記録 (参考値): '));
      expect(s, contains('平均睡眠 6時間59分'));
      // 16 nights at 0:20 and 14 at 23:40.
      expect(s, contains('就寝 0:01 (±20分)'));
      expect(s, contains('安静時心拍数 61 bpm'));
      expect(s, contains('HRV 40 ms'));
      expect(s, contains('1日平均 12,345 歩'));
      expect(s, endsWith('。'));
    });

    test('summary with no data is empty, with some data has no gaps', () async {
      final none = await loadMetrics(
        FakeRing((d) => DailySummary(day: d)),
        DateTime(2027, 1, 5),
        30,
      );
      expect(aiSummary(none), '');
      final stepsOnly = await loadMetrics(
        FakeRing((d) => DailySummary(day: d, steps: 500)),
        DateTime(2027, 1, 5),
        30,
      );
      expect(aiSummary(stepsOnly), '12/7〜1/5 の記録 (参考値): 1日平均 500 歩。');
    });

    testWidgets('copy puts the whole summary on the clipboard', (t) async {
      String? copied;
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      addTearDown(
        () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      final today = DateTime(2026, 12, 12);
      final ring = MockRingDevice();
      await t.pumpWidget(app(DataAiScreen(ring: ring, today: today)));
      await t.pumpAndSettle();
      await t.tap(find.text('コピー'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
      expect(copied, aiSummary(await loadMetrics(ring, today, 30)));
      expect(copied, isNotEmpty);
      expect(find.text('コピーしました'), findsOneWidget);
      await t.pumpAndSettle(const Duration(seconds: 3));
    });

    testWidgets('nothing recorded: no empty copy, and it says so', (t) async {
      String? copied;
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      addTearDown(
        () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await t.pumpWidget(
        app(
          DataAiScreen(
            ring: FakeRing((d) => DailySummary(day: d)),
            today: DateTime(2026, 12, 12),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.text('コピー'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
      expect(copied, isNull);
      expect(find.text('コピーしました'), findsNothing);
      expect(find.text('まだ記録がありません'), findsWidgets);
      await t.pumpAndSettle(const Duration(seconds: 3));
    });
  });

  group('settings', () {
    testWidgets('every monitor keeps its interval while navigating', (t) async {
      final st = AppSettings();
      await t.pumpWidget(app(MonitoringScreen(settings: st)));
      // 体表温 is not listed: the ring has no setting for it.
      final listed = Monitor.values.where((m) => m != Monitor.temp);
      expect(find.byKey(const ValueKey('monitor-temp')), findsNothing);
      for (final m in listed) {
        final pick = m.options.firstWhere((o) => o != m.initial);
        await t.tap(find.byKey(ValueKey('monitor-${m.name}')));
        await t.pumpAndSettle();
        expect(find.byIcon(Icons.check), findsOneWidget);
        await t.tap(find.byKey(ValueKey('option-$pick')).last);
        await t.pumpAndSettle();
        expect(find.byIcon(Icons.check), findsOneWidget);
        await t.tap(find.byKey(const ValueKey('back')).last);
        await t.pumpAndSettle();
        expect(st.monitor(m), pick);
        expect(
          find.descendant(
            of: find.byKey(ValueKey('monitor-${m.name}')),
            matching: find.text(pick),
          ),
          findsOneWidget,
        );
      }
      // A new page on the same settings still shows them.
      await t.pumpWidget(app(MonitoringScreen(key: UniqueKey(), settings: st)));
      for (final m in listed) {
        expect(
          find.descendant(
            of: find.byKey(ValueKey('monitor-${m.name}')),
            matching: find.text(st.monitor(m)),
          ),
          findsOneWidget,
        );
      }
    });

    testWidgets('SpO2, HRV and stress offer only オフ / オン', (t) async {
      final st = AppSettings();
      await t.pumpWidget(app(MonitoringScreen(settings: st)));
      for (final m in [Monitor.spo2, Monitor.hrv, Monitor.stress]) {
        final row = find.byKey(ValueKey('monitor-${m.name}'));
        expect(find.descendant(of: row, matching: find.text('オン')),
            findsOneWidget, reason: m.name);
        await t.tap(row);
        await t.pumpAndSettle();
        expect(find.byKey(const ValueKey('option-オフ')), findsOneWidget);
        expect(find.byKey(const ValueKey('option-オン')), findsOneWidget);
        expect(find.textContaining('ごと'), findsNothing, reason: m.name);
        expect(find.text('睡眠中'), findsNothing);
        await t.tap(find.byKey(const ValueKey('back')).last);
        await t.pumpAndSettle();
      }
      // The switch-only rows look like the heart rate row.
      final heights = {
        for (final m in [
          Monitor.heartRate,
          Monitor.spo2,
          Monitor.hrv,
          Monitor.stress,
        ])
          t.getSize(find.byKey(ValueKey('monitor-${m.name}'))).height,
      };
      expect(heights.length, 1, reason: 'peer rows share one height');
    });

    testWidgets('notices: the switch and the row each toggle once', (t) async {
      final st = AppSettings();
      await t.pumpWidget(app(NotifyScreen(settings: st)));
      final offered = [
        for (final n in Notice.values)
          if (n != Notice.line) n,
      ];
      for (final n in offered) {
        final row = find.byKey(ValueKey('notice-${n.name}'));
        final sw = find.descendant(of: row, matching: find.byType(Switch));
        await t.tap(sw);
        await t.pumpAndSettle();
        expect(st.notice(n), !n.initial, reason: 'switch ${n.name}');
        await t.tap(
          find.descendant(of: row, matching: find.text(n.label)),
        );
        await t.pumpAndSettle();
        expect(st.notice(n), n.initial, reason: 'row ${n.name}');
      }
      await t.pumpWidget(app(NotifyScreen(key: UniqueKey(), settings: st)));
      expect(
        t.widgetList<Switch>(find.byType(Switch)).map((s) => s.value),
        [for (final n in offered) n.initial],
      );
    });
  });
}
