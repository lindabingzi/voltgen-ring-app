import 'dart:async';

import 'package:clock/clock.dart';

import 'ring/models.dart';
import 'ring/ring_device.dart';

/// When the app itself asks the ring for new data.
///
/// The ring syncs on a fresh connection only, so a ring that stays
/// connected would show the morning's steps all day. The app asks again
/// when it comes back to the foreground after [staleAfter], and when the
/// home page is pulled down. It never asks while a sync runs or without
/// a link, and a failed sync waits for the next occasion like any other.
class SyncPolicy {
  SyncPolicy(this.ring, {Clock? clock}) : _fixed = clock {
    _last = _now;
    // Heard as it happens, also in the background where nothing is
    // rebuilt: a sync that ended there is not running on return.
    _sub = ring.status.listen((s) => saw(s.link), onError: (_) {});
  }

  late final StreamSubscription<RingStatus> _sub;

  final RingDevice ring;
  final Clock? _fixed;

  /// Data older than this is read again when the app comes back.
  static const staleAfter = Duration(minutes: 15);

  DateTime get _now => (_fixed ?? clock).now();

  RingLink? _link;
  bool _running = false;

  /// End of the last sync, or of the last try. Starts at the opening of
  /// the app: the ring syncs by itself when it connects.
  late DateTime _last;

  /// Every status of the ring passes through here.
  void saw(RingLink? link) {
    if (link == null) return;
    // A sync that somebody else started has finished.
    if (_link == RingLink.syncing && link == RingLink.connected) _last = _now;
    _link = link;
  }

  void dispose() => _sub.cancel();

  bool get _idle => !_running && _link == RingLink.connected;

  /// The app is in the foreground again. True when a sync was started.
  Future<bool> resumed() async {
    final age = _now.difference(_last);
    // A clock set back makes the age negative: how old the data is, is
    // not known, so it counts as old.
    if (!_idle || (!age.isNegative && age < staleAfter)) return false;
    return _sync();
  }

  /// The user asked for it. True when a sync was started.
  Future<bool> refresh() async => _idle && await _sync();

  Future<bool> _sync() async {
    _running = true;
    try {
      await ring.sync();
    } catch (_) {
      // Not tried again until the next occasion.
    } finally {
      _running = false;
      _last = _now;
    }
    return true;
  }
}
