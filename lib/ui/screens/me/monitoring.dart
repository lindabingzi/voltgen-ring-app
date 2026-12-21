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
  });
  final String ringName;

  /// 30 分ごと
  final String heartInterval;

  /// 血中酸素, HRV, 体表温, ストレス.
  final List<MeToggle> toggles;

  /// 血圧 (推定・参考値), in its own group.
  final MeToggle bloodPressure;
}

class MonitoringView extends StatefulWidget {
  const MonitoringView({
    super.key,
    required this.data,
    this.onBack,
    this.onOpen,
    this.onToggle,
  });
  final MonitoringData data;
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
    seed([...widget.data.toggles, widget.data.bloodPressure]);
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    return MePage(
      title: '健康モニタリング',
      onBack: widget.onBack,
      children: [
        MeLede('${d.ringName}が自動で測ります。間隔を短くするとバッテリーの減りが早くなります。'),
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
        const MeNote('表示される数値は参考値です。病気の診断・治療を目的としたものではありません。'),
      ],
    );
  }
}
