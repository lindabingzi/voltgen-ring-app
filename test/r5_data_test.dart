import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voltgen_ring/notify/notifier.dart';
import 'package:voltgen_ring/notify/notify_host.dart';
import 'package:voltgen_ring/notify/notify_policy.dart';
import 'package:voltgen_ring/ring/models.dart';
import 'package:voltgen_ring/ring/ring_device.dart';
import 'package:voltgen_ring/screens/detail/all_data_screen.dart';
import 'package:voltgen_ring/screens/detail/metric_detail_screen.dart';
import 'package:voltgen_ring/screens/detail/metrics.dart';
import 'package:voltgen_ring/screens/settings/data_ai_screen.dart';
import 'package:voltgen_ring/screens/settings/settings_state.dart';
import 'package:voltgen_ring/screens/sleep_range_views.dart';
import 'package:voltgen_ring/screens/weekly_screen.dart';
import 'package:voltgen_ring/store/app_state.dart';

/// A ring with fixed data per day. Nothing is made up: a day without an
/// entry has no night and no values.
class _Ring implements RingDevice {
  _Ring();

  /// Minutes asleep of the night that ended on a day.
  final asleep = <DateTime, int>{};
  final steps = <DateTime, int>{};
  final _ctl = StreamController<RingStatus>.broadcast();
  RingStatus _latest = const RingStatus(
    link: RingLink.connected,
    batteryPercent: 80,
  );

  static DateTime _d(DateTime t) => DateTime(t.year, t.month, t.day);

  void emit(RingLink link) {
    _latest = RingStatus(link: link, batteryPercent: 80);
    _ctl.add(_latest);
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
    final m = asleep[_d(day)];
    return DailySummary(
      day: day,
      night: m == null
          ? null
          : SleepNight(
              bedtime: DateTime(day.year, day.month, day.day - 1, 23, 30),
              segments: [SleepSegment(SleepStage.light, 0, m)],
            ),
      steps: steps[_d(day)],
    );
  }
}

DateTime _day(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

void main() {
  group('the same night reads the same in 週 and 月', () {
    testWidgets('6 h 59 min is under 7 hours in the week bar too', (t) async {
      final today = DateTime(2026, 12, 18);
      final ring = _Ring()..asleep[today] = 419;
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListView(
              children: [
                SleepWeekView(ring: ring, today: today),
                SleepMonthView(ring: ring, today: today),
              ],
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      // The month calls it 6 whole hours and no 7-hour night; the week
      // must not round it up to 7.0.
      expect(
        monthChartLabel([await ring.summaryFor(today)]),
        contains('7 時間以上の夜 0 日'),
      );
      expect(find.text('7.0'), findsNothing);
      expect(find.text('6.9'), findsOneWidget);
    });
  });

  group('the weekly notice and the page it opens', () {
    testWidgets('tapping opens the seven days the notice summed up', (t) async {
      // Computed on Sunday evening, shown on Monday 8:00, tapped then.
      final sunday = DateTime(2026, 12, 13, 21);
      final monday = DateTime(2026, 12, 14, 8, 5);
      var now = sunday;
      final ring = _Ring();
      for (var i = 0; i < 14; i++) {
        ring.asleep[_day(DateTime(2026, 12, 13), -i)] = 360;
      }
      // Monday's night is long: a window ending Monday moves the average.
      ring.asleep[DateTime(2026, 12, 14)] = 600;
      final n = FakeNotifier(allowed: true);
      await withClock(Clock(() => now), () async {
        await t.pumpWidget(
          MaterialApp(
            home: NotifyHost(
              ring: ring,
              settings: AppSettings(),
              notifier: n,
              child: const Scaffold(body: Text('home')),
            ),
          ),
        );
        await t.pumpAndSettle();
        await t.runAsync(() => pumpEventQueue());
        await t.pumpAndSettle();
        final body = n.pending[NoticeKind.weekly]!.$2;
        expect(body, contains('12/7〜12/13'));
        expect(body, contains('6 時間 0 分'));
        now = monday;
        n.tap(NoticeKind.weekly);
        await t.pumpAndSettle();
      });
      expect(find.byType(WeeklyScreen), findsOneWidget);
      expect(
        find.textContaining('6 時間 0 分', findRichText: true),
        findsOneWidget,
      );
    });

    testWidgets('the notice that launched the app opens its own week', (
      t,
    ) async {
      final ring = _Ring();
      for (var i = 0; i < 14; i++) {
        ring.asleep[_day(DateTime(2026, 12, 13), -i)] = 360;
      }
      ring.asleep[DateTime(2026, 12, 14)] = 600;
      // What the last run kept: a notice for the week ending 12/13.
      final saved = AppState.empty()
        ..save(AppState.notifyKey, {
          'sent': const [],
          'weekly': true,
          'weeklyEnd': '2026-12-13T00:00:00.000',
        });
      final n = FakeNotifier(allowed: true)..launched = NoticeKind.weekly;
      await withClock(Clock(() => DateTime(2026, 12, 14, 8, 5)), () async {
        await t.pumpWidget(
          MaterialApp(
            home: NotifyHost(
              ring: ring,
              settings: AppSettings(),
              notifier: n,
              saved: saved,
              child: const Scaffold(body: Text('home')),
            ),
          ),
        );
        await t.pumpAndSettle();
        await t.runAsync(() => pumpEventQueue());
        await t.pumpAndSettle();
      });
      expect(find.byType(WeeklyScreen), findsOneWidget);
      expect(
        find.textContaining('6 時間 0 分', findRichText: true),
        findsOneWidget,
      );
    });
  });

  group('pages that stay open read a finished sync', () {
    testWidgets('detail page', (t) async {
      final today = DateTime(2026, 12, 18);
      final ring = _Ring()..steps[today] = 1000;
      await t.pumpWidget(
        MaterialApp(
          home: MetricDetailScreen(
            ring: ring,
            today: today,
            metric: Metric.steps,
            initial: DetailRange.day,
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.textContaining('1,000', findRichText: true), findsWidgets);
      ring.steps[today] = 5000;
      ring.emit(RingLink.syncing);
      ring.emit(RingLink.connected);
      await t.pumpAndSettle();
      expect(find.textContaining('5,000', findRichText: true), findsWidgets);
      expect(find.textContaining('1,000', findRichText: true), findsNothing);
    });

    testWidgets('すべてのデータ', (t) async {
      final today = DateTime(2026, 12, 18);
      final ring = _Ring()..steps[today] = 1000;
      await t.pumpWidget(
        MaterialApp(
          home: AllDataScreen(ring: ring, today: today),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('1,000 歩'), findsOneWidget);
      ring.steps[today] = 5000;
      ring.emit(RingLink.syncing);
      ring.emit(RingLink.connected);
      await t.pumpAndSettle();
      expect(find.text('5,000 歩'), findsOneWidget);
    });

    testWidgets('データと AI 連携', (t) async {
      final today = DateTime(2026, 12, 18);
      final ring = _Ring()..steps[today] = 1000;
      await t.pumpWidget(
        MaterialApp(
          home: DataAiScreen(ring: ring, today: today),
        ),
      );
      await t.pumpAndSettle();
      expect(find.textContaining('1,000 歩'), findsOneWidget);
      ring.steps[today] = 5000;
      ring.emit(RingLink.syncing);
      ring.emit(RingLink.connected);
      await t.pumpAndSettle();
      expect(find.textContaining('5,000 歩'), findsOneWidget);
    });
  });

  group('year boundary: 12/28 to 1/3', () {
    final today = DateTime(2027, 1, 3);
    _Ring ring() {
      final r = _Ring();
      for (var i = 0; i < 7; i++) {
        r.asleep[_day(today, -i)] = 400 + i;
        r.steps[_day(today, -i)] = 1000 * (i + 1);
      }
      return r;
    }

    test('the weekly notice names the same days and average', () async {
      final r = ring();
      final body = weeklyBody(
        await loadDays(r, _day(today, -6), 7),
        await loadDays(r, _day(today, -13), 7),
      );
      expect(body, startsWith('12/28〜1/3 の平均睡眠は 6 時間 43 分です。'));
    });

    testWidgets('週 of the detail page and the weekly page agree', (t) async {
      final r = ring();
      await t.pumpWidget(
        MaterialApp(
          home: MetricDetailScreen(ring: r, today: today, metric: Metric.sleep),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('1日の平均 ・ 12月28日〜1月3日'), findsOneWidget);
      expect(find.textContaining('6:43', findRichText: true), findsOneWidget);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SleepWeekView(ring: r, today: today),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(
        find.textContaining('6 時間 43 分', findRichText: true),
        findsOneWidget,
      );
    });

    test('the AI summary covers 30 days across the new year', () async {
      final r = ring();
      final text = aiSummary(await loadMetrics(r, today, 30));
      expect(text, startsWith('12/5〜1/3 の記録 (参考値): 平均睡眠 6時間43分'));
      expect(text, contains('1日平均 4,000 歩'));
    });
  });
}
