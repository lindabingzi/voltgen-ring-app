import 'package:flutter/foundation.dart';

import 'cycle.dart';

DateTime _d(DateTime t) => DateTime(t.year, t.month, t.day);

/// What the user has told us about her cycle: the days a period was
/// really there, the usual lengths the estimate is built on, and how
/// private the page should be.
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

  DateTime? _seed;
  int _cycleLen;
  int _periodLen;
  final _recorded = <DateTime>{};

  /// Light bleeding between periods (少量の出血). Kept for her own
  /// record only: it never starts a period or changes an estimate.
  final _spotted = <DateTime>{};
  bool _hideOnHome = false;
  bool _lock = false;

  /// She set the lengths by hand; holds until the next period starts.
  bool _manual = false;

  /// Device unlock (Face ID, fingerprint, passcode). Without it the
  /// page asks the device itself.
  final Future<bool> Function()? authenticate;

  static const minCycle = CycleEstimate.minLength,
      maxCycle = CycleEstimate.maxLength,
      minPeriod = 2,
      maxPeriod = 10;

  static String _iso(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static DateTime? _day(Object? v) {
    final t = v is String ? DateTime.tryParse(v) : null;
    return t == null ? null : _d(t);
  }

  Map<String, dynamic> toJson() => {
        'seed': _seed == null ? null : _iso(_seed!),
        'cycleLength': _cycleLen,
        'periodLength': _periodLen,
        'manual': _manual,
        'recorded': [for (final d in _recorded.toList()..sort()) _iso(d)],
        'spotted': [for (final d in _spotted.toList()..sort()) _iso(d)],
        'hideOnHome': _hideOnHome,
        'lock': _lock,
      };

  /// Puts back what [toJson] wrote, replacing the current state. Values
  /// that cannot be read are skipped.
  void restore(Map<String, dynamic>? j) {
    if (j == null) return;
    _seed = _day(j['seed']);
    final c = j['cycleLength'], p = j['periodLength'], r = j['recorded'];
    if (c is int) _cycleLen = c.clamp(minCycle, maxCycle);
    if (p is int) _periodLen = p.clamp(minPeriod, maxPeriod);
    _manual = j['manual'] == true;
    _recorded
      ..clear()
      ..addAll([
        if (r is List)
          for (final v in r) ?_day(v),
      ]);
    final sp = j['spotted'];
    _spotted
      ..clear()
      ..addAll([
        if (sp is List)
          for (final v in sp) ?_day(v),
      ])
      ..removeAll(_recorded);
    _hideOnHome = j['hideOnHome'] == true;
    _lock = j['lock'] == true;
    notifyListeners();
  }

  bool get hideOnHome => _hideOnHome;
  bool get lock => _lock;
  /// False until a period start is known; [info] needs it.
  bool get hasData => _recorded.isNotEmpty || _seed != null;

  int get cycleLength => hasData ? info.cycleLength : _cycleLen;
  int get periodLength => hasData ? info.periodLength : _periodLen;

  DateTime? get _lastRecorded => _recorded.isEmpty
      ? null
      : _recorded.reduce((a, b) => a.isAfter(b) ? a : b);

  /// Recorded days grouped into periods, oldest first.
  ///
  /// A period cannot begin again within [CycleEstimate.minGap] days of
  /// the day the last one began: the shortest cycle is 21 days, and the
  /// estimate does not count a shorter gap either. So a recorded day
  /// that close belongs to the same period, however many days in between
  /// were left out (bleeding that paused, or days she did not record).
  List<List<DateTime>> get _periods {
    final out = <List<DateTime>>[];
    for (final d in _recorded.toList()..sort()) {
      if (out.isEmpty ||
          CycleInfo.daysBetween(out.last.first, d) >= CycleEstimate.minGap) {
        out.add([d]);
      } else {
        out.last.add(d);
      }
    }
    return out;
  }

  /// First day of every recorded period, oldest first.
  List<DateTime> get starts => [for (final p in _periods) p.first];

  /// Recorded days of each finished period. A day recorded after the
  /// longest period the app works with (spotting mid-cycle, a slip) is
  /// part of no period's length.
  List<int> get _periodLengths {
    final all = _periods;
    return [
      // The latest period may still be going on.
      for (final p in all.take(all.length - 1))
        p.where((d) => CycleInfo.daysBetween(p.first, d) < maxPeriod).length,
    ];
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

  bool isSpotted(DateTime day) => _spotted.contains(_d(day));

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
    _spotted.remove(d);
    if (starts.length != before) _manual = false;
    notifyListeners();
  }

  /// Marks or unmarks light bleeding on a day. It takes the place of a
  /// period record on that day, if there was one.
  void toggleSpot(DateTime day, {required DateTime today}) {
    final d = _d(day);
    if (d.isAfter(_d(today))) return;
    if (!_spotted.remove(d)) {
      if (_recorded.contains(d)) toggle(d, today: today);
      _spotted.add(d);
    }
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
