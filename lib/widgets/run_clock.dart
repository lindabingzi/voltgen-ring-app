import 'package:clock/clock.dart';

/// Elapsed time measured against the wall clock, so it stays right when
/// the app is in the background and Dart timers are not firing.
class RunClock {
  DateTime? _since;
  Duration _banked = Duration.zero;

  bool get running => _since != null;

  Duration get elapsed =>
      _banked +
      (_since == null ? Duration.zero : clock.now().difference(_since!));

  void start() => _since ??= clock.now();

  void pause() {
    _banked = elapsed;
    _since = null;
  }
}
