import 'package:material_ui/material_ui.dart';

import '../../theme/tokens.dart';
import '../../widgets/sub_page.dart';
import 'settings_state.dart';

class MonitoringScreen extends StatelessWidget {
  const MonitoringScreen({super.key, required this.settings});
  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => SubPage(
        title: '健康モニタリング',
        children: [
          RowGroup([
            // The ring has no setting for skin temperature.
            for (final m in Monitor.values)
              if (m != Monitor.temp)
              ListRow(
                key: ValueKey('monitor-${m.name}'),
                icon: m.icon,
                label: m.label,
                // No 参考値 line: 血圧 (推定) already says so, and the
                // row keeps the height of its peers.
                trailing: ValueChevron(settings.monitor(m)),
                onTap: () => pushSub(
                  context,
                  IntervalScreen(monitor: m, settings: settings),
                ),
              ),
          ]),
          const FootNote('間隔を短くすると、バッテリーの減りが早くなります。'),
        ],
      ),
    );
  }
}

/// Picks how often one value is measured.
class IntervalScreen extends StatelessWidget {
  const IntervalScreen({
    super.key,
    required this.monitor,
    required this.settings,
  });
  final Monitor monitor;
  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        final cur = settings.monitor(monitor);
        return SubPage(
          title: monitor.label,
          children: [
            RowGroup([
              for (final o in monitor.options)
                ListRow(
                  key: ValueKey('option-$o'),
                  label: o,
                  trailing: SizedBox(
                    width: 22,
                    child: o == cur
                        ? const Icon(Icons.check, size: 20, color: Tk.ink)
                        : null,
                  ),
                  onTap: () => settings.setMonitor(monitor, o),
                ),
            ]),
            FootNote(
              monitor == Monitor.bp
                  ? '推定した参考値です。医療機器ではありません。'
                  : 'オフにすると、自動では記録されません。',
            ),
          ],
        );
      },
    );
  }
}
