import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../ring/models.dart';
import '../../ring/ring_device.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import '../../widgets/sub_page.dart';
import '../sleep_range_views.dart' show SyncCount;
import 'metrics.dart';

enum DetailRange { day, week, month, half }

/// Detail page of one value: a bar chart over 日 / 週 / 月 / 6か月 and,
/// for some values, one short card that puts the number in context.
class MetricDetailScreen extends StatefulWidget {
  const MetricDetailScreen({
    super.key,
    required this.ring,
    required this.today,
    required this.metric,
    this.initial,
  });
  final RingDevice ring;
  final DateTime today;
  final Metric metric;
  final DetailRange? initial;

  @override
  State<MetricDetailScreen> createState() => _MetricDetailScreenState();
}

class _MetricDetailScreenState extends State<MetricDetailScreen> {
  late Future<List<DayMetrics>> _days = _load();

  /// Syncs read in so far: a sync that ends while the page is open is
  /// read again, so the page agrees with home.
  int _synced = 0;

  /// One day that cannot be read counts as a day without a record, so it
  /// does not blank the page.
  Future<List<DayMetrics>> _load() async {
    // Six calendar months are 184 days at most.
    const n = 184;
    try {
      return await loadMetrics(widget.ring, widget.today, n);
    } catch (_) {
      return loadMetrics(_EmptyOnError(widget.ring), widget.today, n);
    }
  }
  late final bool _hourly = hasHourly(widget.ring, widget.metric);
  late DetailRange _range =
      widget.initial ??
      (widget.metric == Metric.rhr ? DetailRange.day : DetailRange.week);

  @override
  Widget build(BuildContext context) => SyncCount(
    ring: widget.ring,
    builder: (context, synced) {
      if (synced != _synced) {
        _synced = synced;
        _days = _load();
      }
      return _page(context);
    },
  );

  Widget _page(BuildContext context) {
    final k = widget.metric;
    if (!hasSource(widget.ring, k)) {
      return SubPage(title: k.label, children: const [_SoonCard()]);
    }
    final ranges = [
      if (k.intraday) DetailRange.day,
      DetailRange.week,
      DetailRange.month,
      DetailRange.half,
    ];
    const names = {
      DetailRange.day: '日',
      DetailRange.week: '週',
      DetailRange.month: '月',
      DetailRange.half: '6か月',
    };
    return FutureBuilder<List<DayMetrics>>(
      future: _days,
      builder: (context, snap) {
        final days = snap.data;
        return SubPage(
          title: k.label,
          children: [
            Segmented<DetailRange>(
              values: ranges,
              labels: [for (final r in ranges) names[r]!],
              value: _range,
              onChanged: (r) => setState(() => _range = r),
            ),
            const SizedBox(height: 12),
            if (days != null) ...[
              _ChartCard(
                metric: k,
                range: _range,
                days: days,
                hourly: _hourly,
              ),
              ..._extras(k, days),
            ],
          ],
        );
      },
    );
  }

  List<Widget> _extras(Metric k, List<DayMetrics> days) {
    final today = days.last;
    switch (k) {
      case Metric.rhr:
        final last30 = days.sublist(days.length - 30).map((d) => d.rhr);
        final v = last30.whereType<int>();
        if (v.isEmpty || today.rhr == null) return const [];
        final lo = v.reduce(math.min), hi = v.reduce(math.max);
        final avg = average(v)!;
        final t = today.rhr!;
        final head = (t - avg).abs() <= 3
            ? 'いつもの範囲です'
            : (t > avg ? 'いつもより高めです' : 'いつもより低めです');
        return [
          const SizedBox(height: 12),
          _TextCard(head, '過去 30 日は $lo〜$hi bpm'),
        ];
      case Metric.steps:
        final ins = stepsSleepInsight(days.sublist(days.length - 31));
        return [
          if (ins != null) ...[
            const SizedBox(height: 12),
            _TextCard('歩数と眠り', '8,000 歩を超えた日は、深い睡眠が平均 $ins 分長くなっています。'),
          ],
          // A real ring gives neither yet: no rows of dashes.
          if (hasSource(widget.ring, Metric.kcal)) ...[
          const SizedBox(height: 12),
          RowGroup([
            for (final m in [Metric.kcal, Metric.distance])
              ListRow(
                icon: m.icon,
                label: m.label,
                trailing: Text(
                  '${m.format(m.value(today))} ${m.unit}',
                  style: const TextStyle(fontSize: 15, color: Tk.grey1),
                ),
              ),
          ]),
          ],
          const FootNote('歩数は、手の動きから数えた目安です。'),
        ];
      case Metric.kcal:
        return const [FootNote('消費カロリーは推定値です。')];
      case Metric.temp:
        return const [FootNote('いつもの体表温との差です。')];
      case Metric.bp:
        return const [FootNote('推定した参考値です。医療機器ではありません。')];
      default:
        return const [];
    }
  }
}

/// Reads through to [ring]; a day that throws comes back empty.
class _EmptyOnError implements RingDevice {
  const _EmptyOnError(this.ring);
  final RingDevice ring;

  @override
  Stream<RingStatus> get status => ring.status;

  @override
  Future<void> sync() => ring.sync();

  @override
  Future<DailySummary> summaryFor(DateTime day) async {
    try {
      return await ring.summaryFor(day);
    } catch (_) {
      return DailySummary(day: day);
    }
  }
}

/// Extra minutes of deep sleep on the night after a day of 8,000 steps or
/// more, compared with other days. Null when the gap is too small to say.
int? stepsSleepInsight(List<DayMetrics> days) {
  final hi = <int>[], lo = <int>[];
  for (var i = 0; i + 1 < days.length; i++) {
    final s = days[i].steps, deep = days[i + 1].deepMin;
    if (s == null || deep == null) continue;
    (s >= 8000 ? hi : lo).add(deep);
  }
  if (hi.length < 3 || lo.length < 3) return null;
  final gap = (average(hi)! - average(lo)!).round();
  return gap >= 5 ? gap : null;
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.metric,
    required this.range,
    required this.days,
    this.hourly = true,
  });
  final Metric metric;
  final DetailRange range;
  final List<DayMetrics> days;

  /// False when there are no hour-by-hour values: the day view is the
  /// number alone.
  final bool hourly;

  @override
  Widget build(BuildContext context) {
    final k = metric;
    final today = days.last;
    String md(DateTime d) => '${d.month}月${d.day}日';
    // Workouts are counted; every other value is a daily average.
    final head = k == Metric.workouts ? '合計' : '1日の平均';
    late final String caption;
    late final List<DayMetrics> shown;
    late final List<num?> bars;
    late final List<String> labels;
    switch (range) {
      case DetailRange.day:
        caption = '今日の${k.label}';
        shown = [today];
        final v = k.value(today)?.round();
        bars = v == null || !hourly
            ? List.filled(24, null)
            : (k == Metric.rhr ? hourlyHeartRate(v) : hourlySteps(v));
        labels = [for (var h = 0; h < 24; h++) h % 6 == 0 ? '$h時' : ''];
      case DetailRange.week:
        final w = days.sublist(days.length - 7);
        final end = w.first.day.month == w.last.day.month
            ? '${w.last.day.day}日'
            : md(w.last.day);
        caption = '$head ・ ${md(w.first.day)}〜$end';
        shown = w;
        bars = [for (final d in w) k.value(d)];
        const wd = ['月', '火', '水', '木', '金', '土', '日'];
        labels = [for (final d in w) wd[d.day.weekday - 1]];
      case DetailRange.month:
        final m = days.sublist(days.length - 30);
        caption = '$head ・ ${md(m.first.day)}〜${md(m.last.day)}';
        shown = m;
        bars = [for (final d in m) k.value(d)];
        labels = [
          for (var i = 0; i < m.length; i++)
            i % 7 == 2 ? '${m[i].day.day}' : '',
        ];
      case DetailRange.half:
        final t = today.day;
        final months = [
          for (var i = 5; i >= 0; i--) DateTime(t.year, t.month - i),
        ];
        List<DayMetrics> of(DateTime mo) => [
          for (final d in days)
            if (d.day.year == mo.year && d.day.month == mo.month) d,
        ];
        bars = [
          for (final mo in months)
            k == Metric.workouts
                ? total(of(mo).map(k.value))
                : average(of(mo).map(k.value)),
        ];
        // The number is taken over the days, so a month that has only
        // just begun does not weigh as much as a whole one.
        shown = [for (final mo in months) ...of(mo)];
        caption = '$head ・ ${months.first.month}月〜${months.last.month}月';
        labels = [for (final mo in months) '${mo.month}月'];
    }
    final values = shown.map(k.value);
    final big = k == Metric.workouts ? total(values) : average(values);
    // Blood pressure reads as two numbers, as in the list.
    final dia = k == Metric.bp
        ? average(shown.map((d) => d.bpDia))?.round()
        : null;
    return CardBox(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              caption,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Tk.grey1,
              ),
            ),
            const SizedBox(height: 6),
            Text.rich(
              key: const ValueKey('detail-big'),
              semanticsLabel: k.spoken(
                big,
                day: DayMetrics(day: today.day, bpDia: dia),
              ),
              TextSpan(
                children: [
                  TextSpan(
                    text: k.format(
                      big,
                      day: DayMetrics(day: today.day, bpDia: dia),
                    ),
                    style: const TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (k.unit.isNotEmpty)
                    TextSpan(
                      text: ' ${k.unit}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: Tk.grey1,
                      ),
                    ),
                ],
              ),
            ),
            if (hourly || range != DetailRange.day) ...[
              const SizedBox(height: 16),
              BarChart(
                semanticsLabel: _chartLabel(k, bars),
                values: bars,
                labels: labels,
                color: k.color,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// One short line for the chart: its highest bar.
String _chartLabel(Metric k, List<num?> bars) {
  final v = bars.whereType<num>();
  if (v.isEmpty) return '${k.label}のグラフ、記録なし';
  final hi = v.reduce(math.max);
  return '${k.label}のグラフ、${k == Metric.sleep ? '最長' : '最高'} '
      '${k.spoken(hi)}';
}

/// A value the ring gives nothing for yet.
class _SoonCard extends StatelessWidget {
  const _SoonCard();

  @override
  Widget build(BuildContext context) => const CardBox(
    child: Padding(
      padding: EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      child: Center(
        child: Text(
          'この項目は準備中です',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
      ),
    ),
  );
}

class _TextCard extends StatelessWidget {
  const _TextCard(this.title, this.body);
  final String title, body;

  @override
  Widget build(BuildContext context) => CardBox(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: const TextStyle(fontSize: 14, height: 1.5, color: Tk.grey1),
          ),
        ],
      ),
    ),
  );
}

/// Plain bar chart in one data colour. Missing values leave a gap.
/// Every bar starts at zero, so SpO2 96 and 98 % look as close as they
/// are. Signed values (体表温's change) grow up or down from a zero line.
class BarChart extends StatelessWidget {
  const BarChart({
    super.key,
    required this.values,
    required this.labels,
    required this.color,
    this.height = 140,
    this.semanticsLabel,
  });

  /// The whole chart as one short line for screen readers. The bars
  /// and axis labels are not read one by one.
  final String? semanticsLabel;
  final List<num?> values;
  final List<String> labels;
  final Color color;
  final double height;

  /// Height of the bar for [x], from the zero line.
  static double barHeight(List<num?> values, num x, double height) {
    final (up, down) = _extent(values);
    if (x == 0) return 0;
    return math.max(2, height * x.abs() / (up + down));
  }

  /// Largest value above zero and largest below it (as a positive number).
  /// Both zero when nothing is above or below.
  static (num, num) _extent(List<num?> values) {
    final v = values.whereType<num>();
    final up = v.fold<num>(0, math.max);
    final down = -v.fold<num>(0, math.min);
    return up + down == 0 ? (1, 0) : (up, down);
  }

  @override
  Widget build(BuildContext context) {
    final (up, down) = _extent(values);
    final above = height * up / (up + down);
    final below = height - above;

    final gap = values.length > 12 ? 3.0 : 12.0;
    final radius = values.length > 12 ? 2.0 : 6.0;
    final hasLabels = labels.any((l) => l.isNotEmpty);
    return Semantics(
      container: true,
      label: semanticsLabel,
      excludeSemantics: true,
      child: Column(
      children: [
        SizedBox(
          height: height,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < values.length; i++) ...[
                if (i > 0) SizedBox(width: gap),
                Expanded(
                  child: Column(
                    children: [
                      for (final (h, a, show) in [
                        (above, Alignment.bottomCenter, (num x) => x > 0),
                        (below, Alignment.topCenter, (num x) => x < 0),
                      ])
                        SizedBox(
                          height: h,
                          child: Align(
                            alignment: a,
                            child: values[i] == null || !show(values[i]!)
                                ? const SizedBox.shrink()
                                : Container(
                                    constraints:
                                        const BoxConstraints(maxWidth: 28),
                                    height:
                                        barHeight(values, values[i]!, height),
                                    decoration: BoxDecoration(
                                      color: color,
                                      borderRadius:
                                          BorderRadius.circular(radius),
                                    ),
                                  ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        if (hasLabels) ...[
          const SizedBox(height: 6),
          SizedBox(
            // One line of 11 px labels, at the user's text size.
            height: MediaQuery.textScalerOf(context).scale(16),
            child: Row(
              children: [
                for (var i = 0; i < labels.length; i++) ...[
                  if (i > 0) SizedBox(width: gap),
                  Expanded(
                    child: OverflowBox(
                      minWidth: 0,
                      maxWidth: MediaQuery.textScalerOf(context).scale(48),
                      child: Text(
                        labels[i],
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 11, color: Tk.grey2),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
      ),
    );
  }
}
