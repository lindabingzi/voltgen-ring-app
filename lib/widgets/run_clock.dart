import 'package:clock/clock.dart';

/// Elapsed time measured against the wall clock, so it stays right when
/// the app is in the background and Dart timers are not firing.
class RunClock {
  DateTime? _since;
  DateTime? _seen;
  Duration _banked = Duration.zero;

  bool get running => _since != null;

  Duration get elapsed {
    final since = _since;
    if (since == null) return _banked;
    final now = clock.now();
    final seen = _seen ?? since;
    if (now.isBefore(seen)) {
      // The wall clock was set back. Keep what was counted and go on
      // from here, so the time never runs backwards.
      _banked += seen.difference(since);
      _since = _seen = now;
      return _banked;
    }
    _seen = now;
    return _banked + now.difference(since);
  }

  void start() => _since ??= _seen = clock.now();

  void pause() {
    _banked = elapsed;
    _since = _seen = null;
  }
}
