import 'package:material_ui/material_ui.dart';

import '../../../theme/design_tokens.g.dart';
import '../../text.dart';
import '../../widgets/me_settings.dart';
import 'toggles.dart';

/// 通知 settings (design: NotifySettings).
class NotifySettingsData {
  const NotifySettingsData({required this.ringName, required this.toggles});
  final String ringName;
  final List<MeToggle> toggles;
}

class NotifySettingsView extends StatefulWidget {
  const NotifySettingsView({
    super.key,
    required this.data,
    this.onBack,
    this.onToggle,
  });
  final NotifySettingsData data;
  final VoidCallback? onBack;
  final void Function(String key, bool value)? onToggle;

  @override
  State<NotifySettingsView> createState() => _NotifySettingsViewState();
}

class _NotifySettingsViewState extends State<NotifySettingsView>
    with MeToggleState<NotifySettingsView> {
  @override
  void initState() {
    super.initState();
    seed(widget.data.toggles);
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    return MePage(
      title: '通知',
      gap: 10,
      onBack: widget.onBack,
      children: [
        MeLede('${d.ringName}からのまとめは週に 1 回。そのほかは、必要なときだけお知らせします。'),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
              child: Text(
                '${d.ringName}からのお知らせ',
                style: DText.s13w500h18.css.tint(DColors.cFF6E6E73),
              ),
            ),
            // gap 10, margin-bottom -4.
            const SizedBox(height: 6),
            MeGroup(
              items: [
                for (final t in d.toggles) toggleItem(t, widget.onToggle),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
