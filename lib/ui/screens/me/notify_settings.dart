import 'package:material_ui/material_ui.dart';

import '../../../theme/design_tokens.g.dart';
import '../../css.dart';
import '../../text.dart' hide CssText, CssLine, CssRun;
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
    this.female = false,
    this.onBack,
    this.onToggle,
  });
  final NotifySettingsData data;

  /// Plum colours and friendly copy (design: FNotifySettings).
  final bool female;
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
      female: widget.female,
      onBack: widget.onBack,
      children: [
        MeLede(
          widget.female
              ? 'まとめは週に 1 回。\nそのほかは、必要なときだけお知らせするね。'
              : '${d.ringName}からのまとめは週に 1 回。そのほかは、必要なときだけお知らせします。',
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
              child: CssText(
                '${d.ringName}からのお知らせ',
                style: DText.s13w500h18.css.tint(
                  widget.female ? MeLook.female.dim : MeLook.male.dim,
                ),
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
