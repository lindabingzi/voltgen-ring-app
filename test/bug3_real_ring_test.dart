import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voltgen_ring/ring/models.dart';
import 'package:voltgen_ring/ring/ring_device.dart';
import 'package:voltgen_ring/screens/detail/all_data_screen.dart';
import 'package:voltgen_ring/screens/detail/metric_detail_screen.dart';
import 'package:voltgen_ring/screens/detail/metrics.dart';
import 'package:voltgen_ring/screens/home_screen.dart';
import 'package:voltgen_ring/screens/settings/data_ai_screen.dart';
import 'package:voltgen_ring/widgets/sub_page.dart';

/// Stands for the real ring: not a [MockRingDevice], and only the days
/// in [days] have anything.
class RealRing implements RingDevice {
  RealRing(this.days);
  final Map<DateTime, DailySummary> days;

  @override
  Stream<RingStatus> get status => Stream.value(
      const RingStatus(link: RingLink.connected, batteryPercent: 60));

  @override
  Future<void> sync() async {}

  @override
  Future<DailySummary> summaryFor(DateTime day) async {
    final d = DateTime(day.year, day.month, day.day);
    return days[d] ?? DailySummary(day: d);
  }
}

/// The values a real ring has no source for.
const _noSource = [
  Metric.spo2,
  Metric.temp,
  Metric.stress,
  Metric.kcal,
  Metric.distance,
  Metric.workouts,
  Metric.bp,
];

const _soon = 'この項目は準備中です';

void main() {
  // The day the demo workouts sit on.
  final today = DateTime(2026, 12, 12);
  DateTime back(int n) => DateTime(today.year, today.month, today.day - n);

  SleepNight night(DateTime d, int deep) => SleepNight(
        bedtime: d.subtract(const Duration(minutes: 30)),
        segments: [
          const SleepSegment(SleepStage.light, 0, 200),
          SleepSegment(SleepStage.deep, 200, deep),
        ],
      );

  /// Today and three days ago have values; yesterday has steps only;
  /// every other day is empty.
  RealRing ring() => RealRing({
        today: DailySummary(
            day: today,
            night: night(today, 100),
            restingHeartRate: 60,
            hrvMs: 40,
            steps: 5000),
        back(1): DailySummary(day: back(1), steps: 9000),
        back(3): DailySummary(
            day: back(3),
            night: night(back(3), 60),
            restingHeartRate: 64,
            hrvMs: 50,
            steps: 1000),
      });

  Future<void> show(WidgetTester t, Widget page) async {
    await t.binding.setSurfaceSize(const Size(390, 1600));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(MaterialApp(home: page));
    await t.pumpAndSettle();
  }

  String row(WidgetTester t, Metric m) => t
      .widget<ValueChevron>(find.descendant(
          of: find.byKey(ValueKey('metric-${m.name}')),
          matching: find.byType(ValueChevron)))
      .value!;

  group('a real ring', () {
    test('has no value where it has no source', () async {
      final m = (await loadMetrics(ring(), today, 1)).single;
      for (final k in _noSource) {
        expect(k.value(m), isNull, reason: k.name);
      }
      expect(m.bpDia, isNull);
      // What it measured is passed on untouched.
      expect(m.steps, 5000);
      expect(m.rhr, 60);
      expect(m.hrv, 40);
      expect(m.sleepMin, 300);
      expect(m.deepMin, 100);
    });

    test('an empty day stays empty, not zero', () async {
      final days = await loadMetrics(ring(), today, 7);
      final empty = days[days.length - 3]; // two days ago
      for (final k in Metric.values) {
        expect(k.value(empty), isNull, reason: k.name);
      }
      // Averages skip it.
      expect(average(days.map((d) => d.steps)), 5000);
      expect(average(days.map((d) => d.rhr)), 62);
      expect(average(days.map((d) => d.hrv)), 45);
      expect(average(days.map((d) => d.sleepMin)), 280);
    });

    testWidgets('すべてのデータ lists only what has a source', (t) async {
      await show(t, AllDataScreen(ring: ring(), today: today));
      for (final k in _noSource) {
        expect(find.byKey(ValueKey('metric-${k.name}')), findsNothing,
            reason: k.name);
        expect(find.text(k.label), findsNothing, reason: k.name);
      }
      // A group left with no rows is not shown either.
      expect(find.text('参考値'), findsNothing);
      expect(find.text('活動'), findsOneWidget);
      expect(find.text(_soon), findsNothing);
      // The rows left keep one height and one trailing element.
      for (final k in Metric.values.where((k) => !_noSource.contains(k))) {
        final r = find.byKey(ValueKey('metric-${k.name}'));
        expect(t.getSize(r).height, 54, reason: k.name);
      }
      expect(row(t, Metric.steps), '5,000 歩');
      expect(row(t, Metric.rhr), '60 bpm');
      expect(row(t, Metric.hrv), '40 ms');
      expect(row(t, Metric.sleep), '5:00');
    });

    for (final k in _noSource) {
      testWidgets('${k.name}: the detail page says it is not ready',
          (t) async {
        await show(
            t, MetricDetailScreen(ring: ring(), today: today, metric: k));
        expect(find.text(k.label), findsOneWidget);
        expect(find.text(_soon), findsOneWidget);
        expect(find.byKey(const ValueKey('detail-big')), findsNothing);
        expect(find.byType(BarChart), findsNothing);
        expect(find.textContaining(RegExp(r'\d')), findsNothing);
        expect(t.takeException(), isNull);
      });
    }

    for (final k in const [Metric.rhr, Metric.steps]) {
      testWidgets('${k.name}: the day view is the number, no hourly chart',
          (t) async {
        await show(
            t,
            MetricDetailScreen(
                ring: ring(),
                today: today,
                metric: k,
                initial: DetailRange.day));
        expect(find.text('今日の${k.label}'), findsOneWidget);
        expect(
            t.widget<Text>(find.byKey(const ValueKey('detail-big'))).textSpan!
                .toPlainText(),
            k == Metric.rhr ? '60 bpm' : '5,000 歩');
        expect(find.byType(BarChart), findsNothing);
        expect(find.text('6時'), findsNothing);
      });
    }

    testWidgets('rhr week: measured days only, empty days are gaps',
        (t) async {
      await show(
          t,
          MetricDetailScreen(
              ring: ring(),
              today: today,
              metric: Metric.rhr,
              initial: DetailRange.week));
      final chart = t.widget<BarChart>(find.byType(BarChart));
      expect(chart.values, [null, null, null, 64, null, null, 60]);
      expect(
          t.widget<Text>(find.byKey(const ValueKey('detail-big'))).textSpan!
              .toPlainText(),
          '62 bpm');
    });

    testWidgets('steps: week average skips empty days; no kcal or km',
        (t) async {
      await show(
          t,
          MetricDetailScreen(
              ring: ring(), today: today, metric: Metric.steps));
      expect(t.widget<BarChart>(find.byType(BarChart)).values,
          [null, null, null, 1000, null, 9000, 5000]);
      expect(
          t.widget<Text>(find.byKey(const ValueKey('detail-big'))).textSpan!
              .toPlainText(),
          '5,000 歩');
      // No source for either yet: no rows of dashes.
      expect(find.text('— kcal'), findsNothing);
      expect(find.text('— km'), findsNothing);
      // Too few days to say anything about steps and sleep.
      expect(find.text('歩数と眠り'), findsNothing);
    });

    test('歩数と眠り skips days without steps or without a night', () {
      DayMetrics d(int i, {int? steps, int? deep}) => DayMetrics(
          day: DateTime(2026, 11, 1 + i), steps: steps, deepMin: deep);
      // Three active and three quiet days, each followed by a night,
      // with empty days in between.
      final days = [
        d(0, steps: 9000), d(1, deep: 90, steps: 9000),
        d(2, deep: 90, steps: 9000), d(3, deep: 90),
        d(4), d(5, steps: 100),
        d(6, deep: 60, steps: 100), d(7, deep: 60, steps: 100),
        d(8, deep: 60), d(9, steps: 12000), d(10),
      ];
      expect(stepsSleepInsight(days), 30);
      // With the gaps counted as 0 steps the quiet side would change.
      expect(stepsSleepInsight([d(0), d(1, deep: 10), d(2, deep: 10)]), isNull);
    });

    testWidgets('home shows what the ring gave and — for the rest', (t) async {
      await show(
          t,
          Scaffold(
              body: HomeScreen(
                  ring: RealRing({back(1): DailySummary(day: back(1))}),
                  today: today)));
      expect(find.textContaining('—', findRichText: true), findsNWidgets(3));
      expect(find.text('昨夜の記録は\nありません'), findsOneWidget);
    });

    testWidgets('the AI text has measured values only, averaged over '
        'the days that have them', (t) async {
      final text = aiSummary(await loadMetrics(ring(), today, 30));
      expect(
          text,
          '11/13〜12/12 の記録 (参考値): 平均睡眠 4時間40分、就寝 23:30 (±0分)、'
          '安静時心拍数 62 bpm、HRV 45 ms、1日平均 5,000 歩。');
      for (final w in ['酸素', '体表温', 'ストレス', '血圧', 'kcal', 'km', '運動']) {
        expect(text, isNot(contains(w)), reason: w);
      }
      await show(t, DataAiScreen(ring: ring(), today: today));
      expect(find.text(text), findsOneWidget);

      // Nothing measured: nothing to copy.
      await show(t, DataAiScreen(ring: RealRing({}), today: today));
      expect(find.text('まだ記録がありません'), findsOneWidget);
    });
  });

  group('the demo ring keeps its fixtures', () {
    testWidgets('すべてのデータ and the hourly view', (t) async {
      await show(t, AllDataScreen(ring: MockRingDevice(), today: today));
      for (final k in _noSource) {
        expect(row(t, k), isNot(startsWith('—')), reason: k.name);
      }
      await show(
          t,
          MetricDetailScreen(
              ring: MockRingDevice(), today: today, metric: Metric.rhr));
      expect(
          t.widget<BarChart>(find.byType(BarChart)).values, hasLength(24));
      await show(
          t,
          MetricDetailScreen(
              ring: MockRingDevice(),
              today: today,
              metric: Metric.steps,
              initial: DetailRange.day));
      final dc = t.widget<BarChart>(find.byType(BarChart));
      expect(dc.values, hasLength(24));
      expect(dc.labels.where((l) => l.isNotEmpty), ['0時', '6時', '12時', '18時']);
      expect(dc.values.whereType<num>().reduce((a, b) => a + b),
          lessThanOrEqualTo(6840));
      await show(
          t,
          MetricDetailScreen(
              ring: MockRingDevice(), today: today, metric: Metric.spo2));
      expect(find.text(_soon), findsNothing);
      expect(find.byType(BarChart), findsOneWidget);
    });
  });
}
