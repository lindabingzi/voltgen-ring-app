import 'package:material_ui/material_ui.dart';

import '../../theme/tokens.dart';
import '../../widgets/sub_page.dart';
import 'settings_state.dart';

/// Few notices by design: one summary a week, the rest only when needed.
class NotifyScreen extends StatelessWidget {
  const NotifyScreen({super.key, required this.settings});
  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => SubPage(
        title: '通知',
        children: [
          RowGroup([
            for (final n in Notice.values)
              ListRow(
                key: ValueKey('notice-${n.name}'),
                label: n.label,
                sub: n.sub,
                trailing: Switch(
                  value: settings.notice(n),
                  onChanged: (v) => settings.setNotice(n, v),
                  activeTrackColor: Tk.ink,
                  activeThumbColor: Colors.white,
                  inactiveTrackColor: Tk.line,
                  inactiveThumbColor: Colors.white,
                  trackOutlineColor: const WidgetStatePropertyAll(
                    Colors.transparent,
                  ),
                ),
                onTap: () => settings.setNotice(n, !settings.notice(n)),
              ),
          ]),
          const FootNote('まとめは週 1 回。ほかは必要なときだけ。'),
        ],
      ),
    );
  }
}
