import 'package:material_ui/material_ui.dart';

import '../../widgets/me_settings.dart';
import 'toggles.dart';

/// 健康モニタリング (design: Monitoring).
class MonitoringData {
  const MonitoringData({
    required this.ringName,
    required this.heartInterval,
    required this.toggles,
    required this.bloodPressure,
    this.cycleEstimate,
  });
  final String ringName;

  /// 30 分ごと
  final String heartInterval;

  /// 血中酸素, HRV, 体表温, ストレス.
  final List<MeToggle> toggles;

  /// 血圧 (推定・参考値), in its own group.
  final MeToggle bloodPressure;

  /// 生理周期の目安, in its own group (female only).
  final MeToggle? cycleEstimate;
}

class MonitoringView extends StatefulWidget {
  const MonitoringView({
    super.key,
    required this.data,
    this.female = false,
    this.onBack,
    this.onOpen,
    this.onToggle,
  });
  final MonitoringData data;

  /// Plum colours and friendly copy (design: FMonitoring).
  final bool female;
  final VoidCallback? onBack;

  /// Called with HeartRate.
  final ValueChanged<String>? onOpen;
  final void Function(String key, bool value)? onToggle;

  @override
  State<MonitoringView> createState() => _MonitoringViewState();
}

class _MonitoringViewState extends State<MonitoringView>
    with MeToggleState<MonitoringView> {
  @override
  void initState() {
    super.initState();
    final c = widget.data.cycleEstimate;
    seed([...widget.data.toggles, widget.data.bloodPressure, ?c]);
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final cycle = d.cycleEstimate;
    return MePage(
      title: '健康モニタリング',
      female: widget.female,
      onBack: widget.onBack,
      children: [
        MeLede(
          widget.female
              ? '${d.ringName}が自動で記録するよ。\n間隔を短くすると、バッテリーの減りが早くなるよ。'
              : '${d.ringName}が自動で測ります。間隔を短くするとバッテリーの減りが早くなります。',
        ),
        MeGroup(
          items: [
            MeItem(
              '心拍数',
              value: d.heartInterval,
              trailing: MeTrailing.chevron,
              onTap: () => widget.onOpen?.call('HeartRate'),
            ),
            for (final t in d.toggles) toggleItem(t, widget.onToggle),
          ],
        ),
        MeGroup(items: [toggleItem(d.bloodPressure, widget.onToggle)]),
        if (cycle != null) MeGroup(items: [toggleItem(cycle, widget.onToggle)]),
        const MeNote('表示される数値は参考値です。病気の診断・治療を目的としたものではありません。', strong: true),
      ],
    );
  }
}
