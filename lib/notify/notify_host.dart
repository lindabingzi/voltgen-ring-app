import 'dart:async';

import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../ring/ring_device.dart';
import '../screens/settings/settings_state.dart';
import '../screens/weekly_screen.dart';
import '../store/app_state.dart';
import '../widgets/nav.dart';
import 'notifier.dart';
import 'notify_policy.dart';

/// Keeps a [NotifyPolicy] for the ring that is open, and opens 今週のまとめ
/// when its notice is tapped. Does nothing without a [notifier].
class NotifyHost extends StatefulWidget {
  const NotifyHost({
    super.key,
    required this.ring,
    required this.settings,
    required this.child,
    this.notifier,
    this.saved,
  });
  final RingDevice ring;
  final AppSettings settings;
  final Notifier? notifier;
  final AppState? saved;
  final Widget child;

  @override
  State<NotifyHost> createState() => _NotifyHostState();
}

class _NotifyHostState extends State<NotifyHost> {
  NotifyPolicy? _policy;
  StreamSubscription<NoticeKind>? _taps;

  @override
  void initState() {
    super.initState();
    _open();
    final n = widget.notifier;
    if (n != null) {
      _taps = n.taps.listen(_opened);
      n.launchedBy().then((k) {
        if (k != null) _opened(k);
      }).catchError((Object _) {});
    }
  }

  void _open() {
    final n = widget.notifier;
    if (n == null) return;
    _policy = NotifyPolicy(
        ring: widget.ring,
        notifier: n,
        settings: widget.settings,
        saved: widget.saved)
      ..start();
  }

  void _opened(NoticeKind k) {
    if (k != NoticeKind.weekly || !mounted) return;
    Navigator.of(context).push(
        pushRoute<void>(WeeklyScreen(ring: widget.ring, today: clock.now())));
  }

  @override
  void didUpdateWidget(NotifyHost old) {
    super.didUpdateWidget(old);
    if (old.ring != widget.ring || old.notifier != widget.notifier) {
      _policy?.stop();
      _open();
    }
  }

  @override
  void dispose() {
    _policy?.stop();
    _taps?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
