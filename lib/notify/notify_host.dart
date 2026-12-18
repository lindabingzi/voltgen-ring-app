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

/// Lets the app take every notice back on ログアウト and アカウントを削除.
class NotifyControl {
  _NotifyHostState? _host;

  /// Stops the policy of the host that is up and cancels every notice,
  /// on [notifier] too when no host is up. The host stays quiet until
  /// [resume].
  Future<void> forget(Notifier? notifier) async {
    try {
      final h = _host;
      if (h != null) {
        await h._forget();
      } else if (notifier != null) {
        for (final k in NoticeKind.values) {
          await notifier.cancel(k);
        }
      }
    } catch (e) {
      debugPrint('notify: not cancelled ($e)');
    }
  }

  /// After a [forget] that was not followed through (a failed delete).
  void resume() => _host?._resume();
}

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
    this.control,
  });
  final RingDevice ring;
  final NotifyControl? control;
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

  /// Counts policy changes, so one that waited is not opened late.
  int _gen = 0;

  /// After [NotifyControl.forget]: no policy until [_resume].
  bool _quiet = false;

  /// The week of the notice set when the app started, before a run
  /// sets a new one: the notice that launched the app opens it.
  DateTime? _launchWeek;

  /// The notifiers whose launching notice was handled. It stays the
  /// same for the whole run, and hosts come again after ログアウト.
  static final _launchSeen = Expando<bool>('launch');

  @override
  void initState() {
    super.initState();
    widget.control?._host = this;
    _open();
    _launchWeek = _policy?.weeklyEnd;
    final n = widget.notifier;
    if (n != null) {
      _taps = n.taps.listen(_opened);
      if (_launchSeen[n] != true) {
        _launchSeen[n] = true;
        n.launchedBy().then((k) {
          if (k != null) _opened(k, week: _launchWeek);
        }).catchError((Object _) {});
      }
    }
  }

  Future<void> _forget() async {
    _quiet = true;
    _gen++;
    final p = _policy;
    _policy = null;
    if (p != null) {
      await p.forget();
    } else {
      final n = widget.notifier;
      if (n != null) {
        for (final k in NoticeKind.values) {
          await n.cancel(k);
        }
      }
    }
  }

  void _resume() {
    if (!_quiet || !mounted) return;
    _quiet = false;
    _gen++;
    _open();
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

  /// A weekly notice opens the seven days it summed up.
  void _opened(NoticeKind k, {DateTime? week}) {
    if (k != NoticeKind.weekly || !mounted) return;
    final today = week ?? _policy?.weeklyEnd ?? clock.now();
    Navigator.of(context)
        .push(pushRoute<void>(WeeklyScreen(ring: widget.ring, today: today)));
  }

  @override
  void didUpdateWidget(NotifyHost old) {
    super.didUpdateWidget(old);
    if (old.control != widget.control) {
      if (old.control?._host == this) old.control!._host = null;
      widget.control?._host = this;
    }
    if (old.ring != widget.ring || old.notifier != widget.notifier) {
      // The new policy reads what the old one kept: it starts once the
      // old one's last run has ended.
      final old = _policy;
      _policy = null;
      final gen = ++_gen;
      unawaited((old?.stop() ?? Future<void>.value()).whenComplete(() {
        if (mounted && gen == _gen && !_quiet) _open();
      }));
    }
  }

  @override
  void dispose() {
    if (widget.control?._host == this) widget.control!._host = null;
    _gen++;
    _policy?.stop();
    _taps?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
