import 'package:material_ui/material_ui.dart';

import '../../theme/design_tokens.g.dart';
import '../widgets/home_cards.dart';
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
}

class TodayView extends StatelessWidget {
  const TodayView({super.key, required this.data, this.onTab, this.onOpen});
  final TodayData data;
  final ValueChanged<VTab>? onTab;

  /// Called with the design screen the user is going to (Kiroku, Detail, ...).
  final ValueChanged<String>? onOpen;

  @override
  Widget build(BuildContext context) {
    void open(String s) => onOpen?.call(s);
    return ColoredBox(
      color: DColors.cFFF5F5F7,
      child: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 62, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DateHeader(
                    date: data.date,
                    battery: data.battery,
                    onBattery: () => open('Ring'),
                  ),
                  const SizedBox(height: 12),
                  SleepHeroCard(
                    label: '${data.watcher}が見た、昨夜の眠り',
                    hours: data.hours,
                    minutes: data.minutes,
                    line: data.line,
                    parts: data.parts,
                    bedtime: data.bedtime,
                    wake: data.wake,
                    onTap: () => open('Kiroku'),
                  ),
                  const SizedBox(height: 12),
                  MetricTrio(
                    metrics: [
                      Metric(
                        '安静時心拍数',
                        DColors.cFFE5484D,
                        data.restingHr,
                        'bpm',
                        onTap: () => open('Detail'),
                      ),
                      Metric(
                        'HRV',
                        DColors.cFF5B57E8,
                        data.hrv,
                        'ms',
                        onTap: () => open('AllData'),
                      ),
                      Metric(
                        '歩数',
                        DColors.cFFF2662F,
                        data.steps,
                        '歩',
                        onTap: () => open('DetailSteps'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SummaryRow(
                    title: '今週のまとめ',
                    line: data.weekLine,
                    onTap: () => open('Weekly'),
                  ),
                ],
              ),
            ),
          ),
          VTabBar(current: VTab.home, onTap: onTab ?? (_) {}),
        ],
      ),
    );
  }
}
