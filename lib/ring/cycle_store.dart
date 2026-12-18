import 'package:flutter/foundation.dart';

import 'cycle.dart';

DateTime _d(DateTime t) => DateTime(t.year, t.month, t.day);
DateTime _prev(DateTime t) => DateTime(t.year, t.month, t.day - 1);

/// What the user has told us about her cycle: the days a period was
/// really there, the usual lengths the estimate is built on, and how
/// private the page should be. Kept in memory until the local store
/// lands.
class CycleStore extends ChangeNotifier {
  CycleStore(CycleInfo base, {DateTime? today, this.authenticate})
      : _base = base {
    // The start given at setup counts as recorded.
    for (var i = 0; i < base.periodLength; i++) {
      final day = DateTime(
          base.lastStart.year, base.lastStart.month, base.lastStart.day + i);
      if (today == null || !day.isAfter(_d(today))) _recorded.add(day);
    }
  }

  CycleInfo _base;
  final _recorded = <DateTime>{};
  bool _hideOnHome = false;
  bool _lock = false;

  /// Device unlock (Face ID, fingerprint, passcode). Null until the
  /// native side provides it; the lock then opens on a tap.
  final Future<bool> Function()? authenticate;

  static const minCycle = 21, maxCycle = 40, minPeriod = 2, maxPeriod = 10;

  bool get hideOnHome => _hideOnHome;
  bool get lock => _lock;
  int get cycleLength => _base.cycleLength;
  int get periodLength => _base.periodLength;

  DateTime? get _lastRecorded => _recorded.isEmpty
      ? null
      : _recorded.reduce((a, b) => a.isAfter(b) ? a : b);

  /// The estimate counts from the first day of the latest recorded
  /// period.
  CycleInfo get info {
    var start = _lastRecorded;
    if (start == null) return _base;
    while (_recorded.contains(_prev(start!))) {
      start = _prev(start);
    }
    return CycleInfo(
      lastStart: start,
      cycleLength: _base.cycleLength,
      periodLength: _base.periodLength,
    );
  }

  bool isRecorded(DateTime day) => _recorded.contains(_d(day));

  /// Estimated period day: after everything recorded so far.
  bool isExpected(DateTime day) {
    final d = _d(day);
    final last = _lastRecorded;
    if (last != null && !d.isAfter(last)) return false;
    final i = info;
    if (d.isBefore(i.lastStart)) return false;
    // The period being recorded right now is not also estimated.
    if (CycleInfo.daysBetween(i.lastStart, d) < i.cycleLength) return false;
    return i.dayOn(d) <= i.periodLength;
  }

  /// Marks or unmarks a real period day. Days ahead cannot be recorded.
  void toggle(DateTime day, {required DateTime today}) {
    final d = _d(day);
    if (d.isAfter(_d(today))) return;
    if (!_recorded.remove(d)) _recorded.add(d);
    notifyListeners();
  }

  void setCycleLength(int v) => _setLengths(cycle: v);
  void setPeriodLength(int v) => _setLengths(period: v);

  void _setLengths({int? cycle, int? period}) {
    _base = CycleInfo(
      lastStart: _base.lastStart,
      cycleLength: (cycle ?? _base.cycleLength).clamp(minCycle, maxCycle),
      periodLength: (period ?? _base.periodLength).clamp(minPeriod, maxPeriod),
    );
    notifyListeners();
  }

  set hideOnHome(bool v) {
    _hideOnHome = v;
    notifyListeners();
  }

  set lock(bool v) {
    _lock = v;
    notifyListeners();
  }
}
