import 'package:material_ui/material_ui.dart';

import '../../notify/notifier.dart';
import '../../theme/tokens.dart';
import '../../widgets/sub_page.dart';
import 'settings_state.dart';

/// Few notices by design: one summary a week, the rest only when needed.
///
/// The phone is asked for permission only when a switch is turned on.
/// While the phone does not allow notices every switch shows off, and
/// is kept off, so a later permission turns on only what is chosen.
class NotifyScreen extends StatefulWidget {
  const NotifyScreen({super.key, required this.settings, this.notifier});
  final AppSettings settings;

  /// Null: [appNotifier]. Without one the switches ask nothing.
  final Notifier? notifier;

  /// The line shown when the phone does not allow notices.
  static const deniedLine = '端末の設定で通知がオフになっています';

  @override
  State<NotifyScreen> createState() => _NotifyScreenState();
}

class _NotifyScreenState extends State<NotifyScreen>
    with WidgetsBindingObserver {
  Notifier? get _notifier => widget.notifier ?? appNotifier;

  /// Unknown until asked; switches show off meanwhile only if denied.
  bool? _permitted;
  bool _asking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Back from the phone's settings: the answer may have changed.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _check() async {
    final n = _notifier;
    if (n == null) return;
    bool ok;
    try {
      ok = await n.permitted();
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    if (!ok) _allOff();
    setState(() => _permitted = ok);
  }

  void _allOff() {
    for (final k in _offered) {
      widget.settings.setNotice(k, false);
    }
  }

  static final _offered = [
    for (final n in Notice.values)
      if (n != Notice.line) n,
  ];

  Future<void> _set(Notice k, bool on) async {
    final n = _notifier;
    if (!on || n == null || _permitted == true) {
      widget.settings.setNotice(k, on);
      return;
    }
    if (_asking) return;
    _asking = true;
    bool ok;
    try {
      ok = await n.permitted() || await n.request();
    } catch (_) {
      ok = false;
    } finally {
      _asking = false;
    }
    if (!mounted) return;
    setState(() => _permitted = ok);
    if (ok) {
      widget.settings.setNotice(k, true);
    } else {
      widget.settings.setNotice(k, false);
      showToast(context, NotifyScreen.deniedLine);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = widget.settings;
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => SubPage(
        title: '通知',
        children: [
          RowGroup([
            for (final n in _offered)
              ListRow(
                key: ValueKey('notice-${n.name}'),
                label: n.label,
                sub: n.sub,
                trailing: Switch(
                  value: settings.notice(n) && _permitted != false,
                  onChanged: (v) => _set(n, v),
                  activeTrackColor: Tk.ink,
                  activeThumbColor: Colors.white,
                  inactiveTrackColor: Tk.line,
                  inactiveThumbColor: Colors.white,
                  trackOutlineColor: const WidgetStatePropertyAll(
                    Colors.transparent,
                  ),
                ),
                onTap: () => _set(n, !(settings.notice(n) && _permitted != false)),
              ),
            // No LINE link yet.
            ListRow(
              key: ValueKey('notice-${Notice.line.name}'),
              label: Notice.line.label,
              trailing: const Text('準備中',
                  style: TextStyle(fontSize: 15, color: Tk.grey2)),
            ),
          ]),
        ],
      ),
    );
  }
}
