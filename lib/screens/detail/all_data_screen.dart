import 'package:material_ui/material_ui.dart';

import '../../ring/ring_device.dart';
import '../../widgets/sub_page.dart';
import '../sleep_range_views.dart' show SyncCount;
import 'metric_detail_screen.dart';
import 'metrics.dart';

/// すべてのデータ: every value the ring records, one level below the
/// home screen. Each row opens its own detail page. A value the ring
/// has no source for is not listed.
class AllDataScreen extends StatelessWidget {
  const AllDataScreen({super.key, required this.ring, required this.today});
  final RingDevice ring;
  final DateTime today;

  static const groups = {
    '睡眠と回復': [
      Metric.sleep,
      Metric.rhr,
      Metric.hrv,
      Metric.spo2,
      Metric.temp,
      Metric.stress,
    ],
    '活動': [Metric.steps, Metric.kcal, Metric.distance, Metric.workouts],
    '参考値': [Metric.bp],
  };

  @override
  Widget build(BuildContext context) {
    // A sync that ends while the page is open is read in.
    return SyncCount(ring: ring, builder: _page);
  }

  Widget _page(BuildContext context, int synced) {
    return FutureBuilder<List<DayMetrics>>(
      future: loadMetrics(ring, today, 1),
      builder: (context, snap) {
        final m = snap.data?.single;
        final shown = {
          for (final e in groups.entries)
            e.key: [
              for (final k in e.value)
                if (hasSource(ring, k)) k,
            ],
        }..removeWhere((_, v) => v.isEmpty);
        return SubPage(
          title: 'すべてのデータ',
          children: [
            for (final e in shown.entries) ...[
              GroupLabel(e.key),
              RowGroup([
                for (final k in e.value)
                  ListRow(
                    key: ValueKey('metric-${k.name}'),
                    icon: k.icon,
                    label: k.label,
                    trailing: ValueChevron(
                      m == null
                          ? null
                          : '${k.format(k.value(m), day: m)}'
                                '${k.unit.isEmpty ? '' : ' ${k.unit}'}',
                    ),
                    onTap: () => pushSub(
                      context,
                      MetricDetailScreen(ring: ring, today: today, metric: k),
                    ),
                  ),
              ]),
            ],
            const FootNote('表示される数値は参考値です。医療機器ではありません。'),
          ],
        );
      },
    );
  }
}
