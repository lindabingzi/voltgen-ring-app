import 'package:material_ui/material_ui.dart';

import '../../../theme/design_tokens.g.dart';
import '../../widgets/home_cards.dart';
import '../../widgets/sh_common.dart';
import '../../widgets/sh_home.dart';
import '../../widgets/tab_bar.dart';
import '../today.dart';

/// What the home page knows when there is no ordinary night to show
/// (designs: TodayFirst, TodayNone, TodayOff, TodaySync).
class HomeStatusData {
  const HomeStatusData({
    required this.date,
    required this.battery,
    this.restingHr,
    this.hrv,
    this.steps,
    this.weekLine,
    this.watcher = 'ルナ',
    this.lastNight,
    this.lastNightWhen,
    this.daysAway,
    this.batterySince,
    this.syncPercent,
  });
  final String date, watcher;
  final int battery;

  /// Null shows —.
  final String? restingHr, hrv, steps;

  /// 今週のまとめ line; no row when null.
  final String? weekLine;

  /// TodayNone: the last recorded night (7時間34分, 12/10 の夜).
  final String? lastNight, lastNightWhen;

  /// TodayOff: days without the ring, and when the battery was last read.
  final int? daysAway;
  final String? batterySince;

  /// TodaySync: how far the night has come over.
  final int? syncPercent;
}

/// Shared frame of the home page states: header, cards, tab bar.
class _HomeFrame extends StatelessWidget {
  const _HomeFrame({
    required this.date,
    required this.chips,
    required this.children,
    this.onTab,
  });
  final String date;
  final List<Widget> chips, children;
  final ValueChanged<VTab>? onTab;

  @override
  Widget build(BuildContext context) => ShPage(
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
        VTabBar(current: VTab.home, onTap: onTab ?? (_) {}),
      ],
    ),
  );
}

List<ShMetric> _metrics(HomeStatusData d, void Function(String) open) => [
  ShMetric(
    '安静時心拍数',
    DColors.cFFE5484D,
    d.restingHr ?? '—',
    unit: d.restingHr == null ? null : 'bpm',
    onTap: () => open('Detail'),
  ),
  ShMetric(
    'HRV',
    DColors.cFF5B57E8,
    d.hrv ?? '—',
    unit: d.hrv == null ? null : 'ms',
    onTap: () => open('AllData'),
  ),
  ShMetric(
    '歩数',
    DColors.cFFF2662F,
    d.steps ?? '—',
    unit: d.steps == null ? null : '歩',
    onTap: () => open('DetailSteps'),
  ),
];

Widget? _week(HomeStatusData d, void Function(String) open) =>
    d.weekLine == null
    ? null
    : SummaryRow(
        title: '今週のまとめ',
        line: d.weekLine!,
        onTap: () => open('Weekly'),
      );

/// First day with the ring: nothing measured overnight yet (design: TodayFirst).
class TodayFirstView extends StatelessWidget {
  const TodayFirstView({
    super.key,
    required this.data,
    this.onTab,
    this.onOpen,
  });
  final HomeStatusData data;
  final ValueChanged<VTab>? onTab;
  final ValueChanged<String>? onOpen;

  @override
  Widget build(BuildContext context) {
    void open(String s) => onOpen?.call(s);
    return _HomeFrame(
      date: data.date,
      onTab: onTab,
      chips: [ShBatteryChip(level: data.battery, onTap: () => open('Ring'))],
      children: [
        const ShNoticeHero(label: 'はじめての夜', message: '今夜から、\n眠りを見守ります。'),
        ShMetricTrio(metrics: _metrics(data, open)),
      ],
    );
  }
}

/// No record of last night (design: TodayNone).
class TodayNoneView extends StatelessWidget {
  const TodayNoneView({super.key, required this.data, this.onTab, this.onOpen});
  final HomeStatusData data;
  final ValueChanged<VTab>? onTab;
  final ValueChanged<String>? onOpen;

  @override
  Widget build(BuildContext context) {
    void open(String s) => onOpen?.call(s);
    final week = _week(data, open);
    return _HomeFrame(
      date: data.date,
      onTab: onTab,
      chips: [ShBatteryChip(level: data.battery, onTap: () => open('Ring'))],
      children: [
        ShNoticeHero(
          label: '昨夜の眠り',
          message: '昨夜の記録は\nありません',
          onTap: () => open('KirokuNone'),
        ),
        if (data.lastNight != null)
          ShLastRecordRow(
            duration: data.lastNight!,
            when: data.lastNightWhen ?? '',
            onTap: () => open('Kiroku'),
          ),
        ShMetricTrio(metrics: _metrics(data, open)),
        ?week,
      ],
    );
  }
}

/// The ring has been away for days (design: TodayOff).
class TodayOffView extends StatelessWidget {
  const TodayOffView({
    super.key,
    required this.data,
    this.onTab,
    this.onOpen,
    this.onReconnect,
  });
  final HomeStatusData data;
  final ValueChanged<VTab>? onTab;
  final ValueChanged<String>? onOpen;
  final VoidCallback? onReconnect;

  @override
  Widget build(BuildContext context) {
    void open(String s) => onOpen?.call(s);
    return _HomeFrame(
      date: data.date,
      onTab: onTab,
      chips: [
        ShBatteryChip(
          level: data.battery,
          kind: ShBattery.stale,
          since: data.batterySince,
          onTap: () => open('Ring'),
        ),
        const ShOfflineChip(),
      ],
      children: [
        ShOfflineCard(
          title: '${data.daysAway} 日間、${data.watcher}とつながっていません',
          onReconnect: onReconnect,
          onHelp: () => open('Help'),
        ),
        ShMetricTrio(metrics: _metrics(data, open), muted: true),
      ],
    );
  }
}

/// Last night is still syncing (design: TodaySync).
class TodaySyncView extends StatelessWidget {
  const TodaySyncView({super.key, required this.data, this.onTab, this.onOpen});
  final HomeStatusData data;
  final ValueChanged<VTab>? onTab;
  final ValueChanged<String>? onOpen;

  @override
  Widget build(BuildContext context) {
    void open(String s) => onOpen?.call(s);
    return _HomeFrame(
      date: data.date,
      onTab: onTab,
      chips: [
        ShBatteryChip(level: data.battery, onTap: () => open('Ring')),
        const ShSyncChip(),
      ],
      children: [
        ShSyncCard(percent: data.syncPercent ?? 0),
        ShMetricTrio(metrics: _metrics(data, open), muted: true),
      ],
    );
  }
}

/// An ordinary morning with a low battery (design: TodayLow).
class TodayLowView extends StatelessWidget {
  const TodayLowView({super.key, required this.data, this.onTab, this.onOpen});
  final TodayData data;
  final ValueChanged<VTab>? onTab;
  final ValueChanged<String>? onOpen;

  @override
  Widget build(BuildContext context) {
    void open(String s) => onOpen?.call(s);
    return _HomeFrame(
      date: data.date,
      onTab: onTab,
      chips: [
        ShBatteryChip(
          level: data.battery,
          kind: ShBattery.low,
          onTap: () => open('Ring'),
        ),
      ],
      children: [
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
        SummaryRow(
          title: '今週のまとめ',
          line: data.weekLine,
          onTap: () => open('Weekly'),
        ),
      ],
    );
  }
}
