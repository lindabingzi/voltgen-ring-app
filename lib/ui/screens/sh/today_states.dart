import 'package:material_ui/material_ui.dart';

import '../../widgets/home_cards.dart';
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
    this.cycle,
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

  /// 生理周期 card (female home page only).
  final ShCycle? cycle;
}

List<ShMetric> _metrics(
  HomeStatusData d,
  bool female,
  void Function(String) open,
) => shHomeMetrics(
  female: female,
  restingHr: d.restingHr,
  hrv: d.hrv,
  steps: d.steps,
  open: open,
);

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
    this.female = false,
    this.onTab,
    this.onOpen,
  });
  final HomeStatusData data;
  final bool female;
  final ValueChanged<VTab>? onTab;
  final ValueChanged<String>? onOpen;

  @override
  Widget build(BuildContext context) {
    void open(String s) => onOpen?.call(s);
    return ShHomeFrame(
      date: data.date,
      female: female,
      onTab: onTab,
      chips: [ShBatteryChip(level: data.battery, onTap: () => open('Ring'))],
      children: [
        ShNoticeHero(
          label: 'はじめての夜',
          message: female ? '今夜から、\n眠りを見守るね。' : '今夜から、\n眠りを見守ります。',
        ),
        ShMetricTrio(metrics: _metrics(data, female, open)),
      ],
    );
  }
}

/// No record of last night (design: TodayNone).
class TodayNoneView extends StatelessWidget {
  const TodayNoneView({
    super.key,
    required this.data,
    this.female = false,
    this.onTab,
    this.onOpen,
  });
  final HomeStatusData data;
  final bool female;
  final ValueChanged<VTab>? onTab;
  final ValueChanged<String>? onOpen;

  @override
  Widget build(BuildContext context) {
    void open(String s) => onOpen?.call(s);
    Widget? cycle() => switch (female ? data.cycle : null) {
      final c? => ShCycleCard(cycle: c, onTap: () => open('Cycle')),
      null => null,
    };
    final week = _week(data, open);
    return ShHomeFrame(
      date: data.date,
      female: female,
      onTab: onTab,
      chips: [ShBatteryChip(level: data.battery, onTap: () => open('Ring'))],
      children: [
        ShNoticeHero(
          label: female ? 'きのうの眠り' : '昨夜の眠り',
          message: female ? 'きのうの夜は、\n記録がなかったよ。' : '昨夜の記録は\nありません',
          onTap: () => open('KirokuNone'),
        ),
        ?cycle(),
        if (data.lastNight != null)
          ShLastRecordRow(
            duration: data.lastNight!,
            when: data.lastNightWhen ?? '',
            onTap: () => open('Kiroku'),
          ),
        ShMetricTrio(metrics: _metrics(data, female, open)),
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
    this.female = false,
    this.onTab,
    this.onOpen,
    this.onReconnect,
  });
  final HomeStatusData data;
  final bool female;
  final ValueChanged<VTab>? onTab;
  final ValueChanged<String>? onOpen;
  final VoidCallback? onReconnect;

  @override
  Widget build(BuildContext context) {
    void open(String s) => onOpen?.call(s);
    Widget? cycle() => switch (female ? data.cycle : null) {
      final c? => ShCycleCard(cycle: c, onTap: () => open('Cycle')),
      null => null,
    };
    return ShHomeFrame(
      date: data.date,
      female: female,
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
          title:
              '${data.daysAway} 日間、${data.watcher}とつながって'
              '${female ? 'いないよ' : 'いません'}',
          onReconnect: onReconnect,
          onHelp: () => open('Help'),
        ),
        ?cycle(),
        ShMetricTrio(metrics: _metrics(data, female, open), muted: true),
      ],
    );
  }
}

/// Last night is still syncing (design: TodaySync).
class TodaySyncView extends StatelessWidget {
  const TodaySyncView({
    super.key,
    required this.data,
    this.female = false,
    this.onTab,
    this.onOpen,
  });
  final HomeStatusData data;
  final bool female;
  final ValueChanged<VTab>? onTab;
  final ValueChanged<String>? onOpen;

  @override
  Widget build(BuildContext context) {
    void open(String s) => onOpen?.call(s);
    return ShHomeFrame(
      date: data.date,
      female: female,
      onTab: onTab,
      chips: [
        ShBatteryChip(level: data.battery, onTap: () => open('Ring')),
        const ShSyncChip(),
      ],
      children: [
        ShSyncCard(percent: data.syncPercent ?? 0),
        ShMetricTrio(metrics: _metrics(data, female, open), muted: true),
      ],
    );
  }
}

/// An ordinary morning with a low battery (design: TodayLow).
class TodayLowView extends StatelessWidget {
  const TodayLowView({
    super.key,
    required this.data,
    this.onTab,
    this.onOpen,
    this.female = false,
  });
  final TodayData data;
  final ValueChanged<VTab>? onTab;
  final ValueChanged<String>? onOpen;
  final bool female;

  @override
  Widget build(BuildContext context) => TodayView(
    data: data,
    onTab: onTab,
    onOpen: onOpen,
    female: female,
    battery: ShBattery.low,
  );
}
