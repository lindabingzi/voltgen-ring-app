import 'package:material_ui/material_ui.dart';

import '../../theme/design_tokens.g.dart';
import '../widgets/home_cards.dart';
import '../widgets/sh_common.dart';
import '../widgets/sh_home.dart';
import '../widgets/sleep_flow.dart';
import '../widgets/tab_bar.dart';

/// What the home page shows on a normal morning (design: Today).
class TodayData {
  const TodayData({
    required this.date,
    required this.battery,
    required this.watcher,
    required this.hours,
    required this.minutes,
    required this.line,
    required this.parts,
    required this.bedtime,
    required this.wake,
    required this.restingHr,
    required this.hrv,
    required this.steps,
    required this.weekLine,
    this.cycle,
  });
  final String date,
      watcher,
      line,
      bedtime,
      wake,
      restingHr,
      hrv,
      steps,
      weekLine;
  final int battery, hours, minutes;
  final List<FlowPart> parts;

  /// 生理周期 card (female home page only).
  final ShCycle? cycle;
}

class TodayView extends StatelessWidget {
  const TodayView({
    super.key,
    required this.data,
    this.onTab,
    this.onOpen,
    this.female = false,
    this.battery = ShBattery.normal,
  });
  final TodayData data;
  final ValueChanged<VTab>? onTab;

  /// Called with the design screen the user is going to (Kiroku, Detail, ...).
  final ValueChanged<String>? onOpen;

  /// The female home page (design: FToday).
  final bool female;

  /// How the battery chip reads (low: TodayLow).
  final ShBattery battery;

  @override
  Widget build(BuildContext context) {
    void open(String s) => onOpen?.call(s);
    final cycle = female ? data.cycle : null;
    return ShHomeFrame(
      date: data.date,
      female: female,
      onTab: onTab,
      chips: [
        ShBatteryChip(
          level: data.battery,
          kind: battery,
          onTap: () => open('Ring'),
        ),
      ],
      children: [
        SleepHeroCard(
          label: '${data.watcher}が見た、${female ? 'きのう' : '昨夜'}の眠り',
          hours: data.hours,
          minutes: data.minutes,
          line: data.line,
          parts: data.parts,
          bedtime: data.bedtime,
          wake: data.wake,
          onTap: () => open('Kiroku'),
        ),
        if (cycle != null)
          ShCycleCard(cycle: cycle, onTap: () => open('Cycle')),
        ShMetricTrio(
          metrics: shHomeMetrics(
            female: female,
            restingHr: data.restingHr,
            hrv: data.hrv,
            steps: data.steps,
            open: open,
          ),
        ),
        SummaryRow(
          title: '今週のまとめ',
          line: data.weekLine,
          onTap: () => open('Weekly'),
        ),
      ],
    );
  }
}

/// 安静時心拍数・HRV・歩数 for the home page; a null value shows —.
List<ShMetric> shHomeMetrics({
  required bool female,
  required String? restingHr,
  required String? hrv,
  required String? steps,
  required void Function(String) open,
}) => [
  ShMetric(
    '安静時心拍数',
    DColors.cFFE5484D,
    restingHr ?? '—',
    unit: restingHr == null ? null : 'bpm',
    onTap: () => open('Detail'),
  ),
  ShMetric(
    'HRV',
    female ? DFColors.cFF9A4F78 : DColors.cFF5B57E8,
    hrv ?? '—',
    unit: hrv == null ? null : 'ms',
    onTap: () => open('AllData'),
  ),
  ShMetric(
    '歩数',
    DColors.cFFF2662F,
    steps ?? '—',
    unit: steps == null ? null : '歩',
    onTap: () => open('DetailSteps'),
  ),
];

/// Shared frame of the home page states: header, cards, tab bar.
class ShHomeFrame extends StatelessWidget {
  const ShHomeFrame({
    super.key,
    this.female = false,
    required this.date,
    required this.chips,
    required this.children,
    this.onTab,
  });
  final String date;
  final List<Widget> chips, children;
  final ValueChanged<VTab>? onTab;
  final bool female;

  @override
  Widget build(BuildContext context) => ShPage(
    female: female,
    child: Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 62, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ShDateHeader(date: date, chips: chips),
                for (final c in children) ...[const SizedBox(height: 12), c],
              ],
            ),
          ),
        ),
        VTabBar(current: VTab.home, female: female, onTap: onTab ?? (_) {}),
      ],
    ),
  );
}
