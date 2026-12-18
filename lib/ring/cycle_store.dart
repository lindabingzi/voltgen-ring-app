import 'package:flutter/foundation.dart';

import 'cycle.dart';

DateTime _d(DateTime t) => DateTime(t.year, t.month, t.day);

/// What the user has told us about her cycle: the days a period was
/// really there, the usual lengths the estimate is built on, and how
/// private the page should be. Kept in memory until the local store
/// lands.
class CycleStore extends ChangeNotifier {
  /// [base] is a last period start already known (given at setup or
  /// restored). Without it the store is empty until she records a day.
  CycleStore(CycleInfo? base, {DateTime? today, this.authenticate})
      : _seed = base?.lastStart,
        _cycleLen = base?.cycleLength ?? 28,
        _periodLen = base?.periodLength ?? 5 {
    if (base == null) return;
    // The start given at setup counts as recorded.
    for (var i = 0; i < base.periodLength; i++) {
      final day = DateTime(
          base.lastStart.year, base.lastStart.month, base.lastStart.day + i);
      if (today == null || !day.isAfter(_d(today))) _recorded.add(day);
    }
  }

  final DateTime? _seed;
  int _cycleLen;
  int _periodLen;
  final _recorded = <DateTime>{};
  bool _hideOnHome = false;
  bool _lock = false;

  /// She set the lengths by hand; holds until the next period starts.
  bool _manual = false;

  /// Device unlock (Face ID, fingerprint, passcode). Null until the
  /// native side provides it; the lock then opens on a tap.
  final Future<bool> Function()? authenticate;

  static const minCycle = CycleEstimate.minLength,
      maxCycle = CycleEstimate.maxLength,
      minPeriod = 2,
      maxPeriod = 10;

  bool get hideOnHome => _hideOnHome;
  bool get lock => _lock;
  /// False until a period start is known; [info] needs it.
  bool get hasData => _recorded.isNotEmpty || _seed != null;

  int get cycleLength => hasData ? info.cycleLength : _cycleLen;
  int get periodLength => hasData ? info.periodLength : _periodLen;

  DateTime? get _lastRecorded => _recorded.isEmpty
      ? null
      : _recorded.reduce((a, b) => a.isAfter(b) ? a : b);

  /// First day of every recorded period, oldest first. A break of one
  /// day inside a period does not start a new one.
  List<DateTime> get starts {
    final days = _recorded.toList()..sort();
    return [
      for (var i = 0; i < days.length; i++)
        if (i == 0 || CycleInfo.daysBetween(days[i - 1], days[i]) > 2) days[i],
    ];
  }

  /// Recorded length of each finished period.
  List<int> get _periodLengths {
    final days = _recorded.toList()..sort();
    final out = <int>[];
    var run = 0;
    for (var i = 0; i < days.length; i++) {
      if (i > 0 && CycleInfo.daysBetween(days[i - 1], days[i]) > 2) {
        out.add(run);
        run = 0;
      }
      run++;
    }
    return out; // the latest period may still be going on
  }

  CycleEstimate get estimate => _manual
      ? CycleEstimate(_cycleLen, 0, 0)
      : CycleEstimate.from(starts, usual: _cycleLen);

  /// The estimate counts from the first day of the latest recorded
  /// period, with the lengths learned from her own records.
  CycleInfo get info {
    final s = starts;
    final past = _periodLengths;
    var period = _periodLen;
    if (!_manual && past.length >= 2) {
      period = ([...past]..sort())[past.length ~/ 2];
    }
    return CycleInfo(
      lastStart: s.isEmpty ? _seed! : s.last,
      cycleLength: estimate.cycleLength,
      periodLength: period.clamp(minPeriod, maxPeriod),
    );
  }

  bool isRecorded(DateTime day) => _recorded.contains(_d(day));

  /// Estimated period day: after everything recorded so far.
  bool isExpected(DateTime day) {
    if (!hasData) return false;
    final d = _d(day);
    final last = _lastRecorded;
    if (last != null && !d.isAfter(last)) return false;
    final i = info;
    if (d.isBefore(i.lastStart)) return false;
    // The period being recorded right now is not also estimated.
    if (CycleInfo.daysBetween(i.lastStart, d) < i.cycleLength) return false;
    return CycleInfo.daysBetween(i.lastStart, d) % i.cycleLength <
        i.periodLength;
  }

  /// Marks or unmarks a real period day. Days ahead cannot be recorded.
  void toggle(DateTime day, {required DateTime today}) {
    final d = _d(day);
    if (d.isAfter(_d(today))) return;
    final before = starts.length;
    if (!_recorded.remove(d)) _recorded.add(d);
    if (starts.length != before) _manual = false;
    notifyListeners();
  }

  void setCycleLength(int v) => _setLengths(cycle: v);
  void setPeriodLength(int v) => _setLengths(period: v);

  void _setLengths({int? cycle, int? period}) {
    _cycleLen = (cycle ?? cycleLength).clamp(minCycle, maxCycle);
    _periodLen = (period ?? periodLength).clamp(minPeriod, maxPeriod);
    _manual = true;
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
