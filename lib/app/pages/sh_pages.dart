import 'package:material_ui/material_ui.dart';

import '../../data/day_metrics.dart';
import '../../ring/ring_device.dart';
import '../../theme/design_tokens.g.dart';
import '../../ui/screens/sh/all_data.dart';
import '../../ui/screens/sh/detail.dart';
import '../../ui/screens/sh/weekly.dart';
import '../../ui/widgets/v_page.dart';
import '../adapters/home_data.dart';
import '../app_model.dart';
import '../ring_loader.dart';
import '../routes.dart';

Future<List<DayMetrics>> _days(RingDevice ring, DateTime today, int n) =>
    loadMetrics(ring, today, n);

/// Shown while a pushed page reads its days: the page colour only.
Widget _blank(bool female) => VPage(
  color: female ? DFColors.cFFFAF3EF : DColors.cFFF5F5F7,
  child: const SizedBox.shrink(),
);

/// 今週のまとめ. [today] is the last day of the week (a weekly notice
/// opens the week it summed up); the app's day by default.
class WeeklyPage extends StatelessWidget {
  const WeeklyPage({super.key, this.today});
  final DateTime? today;

  @override
  Widget build(BuildContext context) {
    final m = AppScope.of(context);
    final end = today ?? m.today;
    return RingLoader<List<DayMetrics>>(
      args: end,
      load: (ring, _) => _days(ring, end, 14),
      builder: (context, _, days, _) => days == null
          ? _blank(m.female)
          : ListenableBuilder(
              listenable: Listenable.merge([?m.cycle]),
              builder: (context, _) => WeeklyView(
                data: weeklyData(
                  today: end,
                  days: days,
                  watcher: m.watcher,
                  female: m.female,
                  cycle: m.cycle,
                ),
                female: m.female,
                onBack: () => goBack(context),
                onOpen: (s) => openScreen(context, s),
              ),
            ),
    );
  }
}

/// 安静時心拍数 (design: Detail).
class HeartDetailPage extends StatefulWidget {
  const HeartDetailPage({super.key});

  @override
  State<HeartDetailPage> createState() => _HeartDetailPageState();
}

class _HeartDetailPageState extends State<HeartDetailPage> {
  int _period = 0;

  @override
  Widget build(BuildContext context) {
    final m = AppScope.of(context);
    return RingLoader<List<DayMetrics>>(
      // Six months, for 6か月.
      load: (ring, today) => _days(ring, today, 182),
      builder: (context, _, days, _) => days == null
          ? _blank(m.female)
          : HeartDetailView(
              data: heartData(
                days: days,
                period: _period,
                demo: isDemo(m.ring),
                female: m.female,
                cycle: m.female ? cycleNote(m.cycle, m.today) : null,
              ),
              female: m.female,
              onBack: () => goBack(context),
              onPeriod: (i) => setState(() => _period = i),
              onOpen: (s) => openScreen(context, s),
            ),
    );
  }
}

/// 歩数 (design: DetailSteps). Opens on 週, as the prototype.
class StepsDetailPage extends StatefulWidget {
  const StepsDetailPage({super.key});

  @override
  State<StepsDetailPage> createState() => _StepsDetailPageState();
}

class _StepsDetailPageState extends State<StepsDetailPage> {
  int _period = 1;

  @override
  Widget build(BuildContext context) {
    final m = AppScope.of(context);
    return RingLoader<List<DayMetrics>>(
      load: (ring, today) => _days(ring, today, 30),
      builder: (context, _, days, _) => days == null
          ? _blank(m.female)
          : StepsDetailView(
              data: stepsData(
                days: days,
                period: _period,
                demo: isDemo(m.ring),
                female: m.female,
              ),
              female: m.female,
              onBack: () => goBack(context),
              onPeriod: (i) => setState(() => _period = i),
            ),
    );
  }
}

/// すべてのデータ.
class AllDataPage extends StatelessWidget {
  const AllDataPage({super.key});

  @override
  Widget build(BuildContext context) {
    final m = AppScope.of(context);
    return RingLoader<List<DayMetrics>>(
      load: (ring, today) => _days(ring, today, 1),
      builder: (context, _, days, _) => days == null
          ? _blank(m.female)
          : AllDataView(
              data: allData(
                days.single,
                cycle: m.female ? m.cycle : null,
                today: m.today,
              ),
              female: m.female,
              onBack: () => goBack(context),
              onOpen: (s) => openScreen(context, s),
            ),
    );
  }
}
