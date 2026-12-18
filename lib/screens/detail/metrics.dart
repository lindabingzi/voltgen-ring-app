import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../ring/activity.dart';
import '../../ring/models.dart';
import '../../ring/ring_device.dart';
import '../../theme/tokens.dart';
import '../sleep_screen.dart' show stageMinutes;

/// Everything the detail pages show for one day.
///
/// Sleep, resting heart rate, HRV and steps come from [RingDevice]. The
/// other values (SpO2, skin temperature, stress, calories, distance,
/// workouts, blood pressure) are fixtures for the demo ring and null for
/// a real one, until the ring interface exposes them.
class DayMetrics {
  const DayMetrics({
    required this.day,
    this.bedtime,
    this.sleepMin,
    this.deepMin,
    this.rhr,
    this.hrv,
    this.spo2,
    this.tempDelta,
    this.stress,
    this.steps,
    this.kcal,
    this.distanceKm,
    this.workouts,
    this.bpSys,
    this.bpDia,
  });
  final DateTime day;
  final DateTime? bedtime;
  final int? sleepMin, deepMin, rhr, hrv, spo2, stress, steps, kcal;
  final int? workouts, bpSys, bpDia;
  final double? tempDelta, distanceKm;
}

/// Only the demo ring has fixtures. A real ring shows what it measured.
bool _demo(RingDevice ring) => ring is MockRingDevice;

/// False for a value a real ring has no source for yet.
bool hasSource(RingDevice ring, Metric m) =>
    _demo(ring) ||
    m == Metric.sleep ||
    m == Metric.rhr ||
    m == Metric.hrv ||
    m == Metric.steps;

/// The hour-by-hour day view is drawn from fixtures.
bool hasHourly(RingDevice ring, Metric m) => _demo(ring) && m.intraday;

/// Loads [n] days ending with [last].
Future<List<DayMetrics>> loadMetrics(
  RingDevice ring,
  DateTime last,
  int n,
) async {
  final fixture = _demo(ring);
  final days = [
    for (var i = n - 1; i >= 0; i--)
      DateTime(last.year, last.month, last.day - i),
  ];
  final sums = await Future.wait(days.map(ring.summaryFor));
  return [for (final s in sums) _fromSummary(s, fixture ? last : null)];
}

/// Smooth day-to-day wobble for fixture data.
double _wave(DateTime d, double a, double b) {
  final x = d.difference(DateTime(2026)).inDays.toDouble();
  return a * math.sin(.45 * x) + b * math.sin(1.7 * x + 1);
}

/// [anchor] is set for fixture data: that day keeps the ring's own values
/// so the detail pages agree with the home screen.
DayMetrics _fromSummary(DailySummary s, DateTime? anchor) {
  final d = s.day.day + s.day.month * 31;
  final night = s.night;
  var steps = s.steps;
  var rhr = s.restingHeartRate;
  var hrv = s.hrvMs;
  if (anchor != null) {
    // The mock ring returns the same numbers every day. Vary them so the
    // charts have a shape. Steps follow the mock's deep sleep of the
    // night after, as in real life.
    int k(DateTime d) => (d.add(const Duration(days: 1)).day * 37) % 30;
    if (steps != null) steps += (k(s.day) - k(anchor)) * 60;
    if (rhr != null) {
      rhr += (_wave(s.day, 2, 1.2) - _wave(anchor, 2, 1.2)).round();
    }
    if (hrv != null) {
      hrv += (_wave(s.day, 4, 2) - _wave(anchor, 4, 2)).round();
    }
  }
  // A real ring: nothing is made up.
  if (anchor == null) {
    return DayMetrics(
      day: s.day,
      bedtime: night?.bedtime,
      sleepMin: night?.asleepMinutes,
      deepMin: night == null ? null : stageMinutes(night)[SleepStage.deep],
      rhr: rhr,
      hrv: hrv,
      steps: steps,
    );
  }
  final st = steps ?? 0;
  return DayMetrics(
    day: s.day,
    bedtime: night?.bedtime,
    sleepMin: night?.asleepMinutes,
    deepMin: night == null ? null : stageMinutes(night)[SleepStage.deep],
    rhr: rhr,
    hrv: hrv,
    steps: steps,
    // Fixtures below.
    spo2: 96 + d % 3,
    tempDelta: ((d * 5) % 7 - 3) / 10,
    stress: 25 + (d * 11) % 40,
    kcal: steps == null ? null : (st * 0.0456).round(),
    distanceKm: steps == null ? null : (st * 0.00067 * 10).round() / 10,
    workouts: fixtureWorkouts()
        .where(
          (w) =>
              w.start.year == s.day.year &&
              w.start.month == s.day.month &&
              w.start.day == s.day.day,
        )
        .length,
    bpSys: 114 + d % 8,
    bpDia: 72 + d % 6,
  );
}

/// Hour-by-hour values for one day (fixture, demo ring only: see
/// [hasHourly]).
List<int> hourlyHeartRate(int rhr) => [
  for (var h = 0; h < 24; h++)
    rhr + (h < 6 ? h % 3 : (h < 9 ? 8 + h : 14 + (h * 7) % 13)),
];

List<int> hourlySteps(int total) {
  const w = [
    0,
    0,
    0,
    0,
    0,
    0,
    2,
    6,
    10,
    4,
    3,
    5,
    8,
    6,
    3,
    4,
    5,
    9,
    12,
    7,
    4,
    2,
    1,
    0,
  ];
  final sum = w.reduce((a, b) => a + b);
  return [for (final x in w) total * x ~/ sum];
}

enum Metric {
  sleep,
  rhr,
  hrv,
  spo2,
  temp,
  stress,
  steps,
  kcal,
  distance,
  workouts,
  bp;

  String get label => switch (this) {
    sleep => '睡眠時間',
    rhr => '安静時心拍数',
    hrv => '心拍変動 (HRV)',
    spo2 => '血中酸素',
    temp => '体表温',
    stress => 'ストレス',
    steps => '歩数',
    kcal => '消費カロリー',
    distance => '距離',
    workouts => '運動',
    bp => '血圧 (推定)',
  };

  String get unit => switch (this) {
    sleep || stress || bp => '',
    rhr => 'bpm',
    hrv => 'ms',
    spo2 => '%',
    temp => '℃',
    steps => '歩',
    kcal => 'kcal',
    distance => 'km',
    workouts => '回',
  };

  IconData get icon => switch (this) {
    sleep => Icons.nightlight_outlined,
    rhr => Icons.favorite_border,
    hrv => Icons.monitor_heart_outlined,
    spo2 => Icons.water_drop_outlined,
    temp => Icons.thermostat_outlined,
    stress => Icons.spa_outlined,
    steps => Icons.directions_walk,
    kcal => Icons.local_fire_department_outlined,
    distance => Icons.place_outlined,
    workouts => Icons.fitness_center,
    bp => Icons.speed,
  };

  Color get color => switch (this) {
    sleep => Tk.sleepDeep,
    rhr || bp => Tk.heart,
    hrv || stress => Tk.hrv,
    spo2 => Tk.spo2,
    temp => Tk.grey1,
    steps || kcal || distance || workouts => Tk.activity,
  };

  /// Bars start at zero for amounts; levels are drawn relative to their
  /// own range so small changes stay visible.
  bool get zeroBased =>
      this == steps || this == kcal || this == distance || this == workouts;

  /// Has an hour-by-hour day view.
  bool get intraday => this == rhr || this == steps;

  num? value(DayMetrics m) => switch (this) {
    sleep => m.sleepMin,
    rhr => m.rhr,
    hrv => m.hrv,
    spo2 => m.spo2,
    temp => m.tempDelta,
    stress => m.stress,
    steps => m.steps,
    kcal => m.kcal,
    distance => m.distanceKm,
    workouts => m.workouts,
    bp => m.bpSys,
  };

  /// Value as shown, without the unit.
  String format(num? v, {DayMetrics? day}) {
    if (v == null) return '—';
    final min = v.round();
    // Rounded first, so −0.04 is +0.0 and not −0.0.
    final tenths = (v * 10).round();
    return switch (this) {
      sleep => '${min ~/ 60}:${(min % 60).toString().padLeft(2, '0')}',
      temp => '${tenths >= 0 ? '+' : '−'}${(tenths.abs() / 10).toStringAsFixed(1)}',
      stress => v < 40 ? '低め' : (v < 60 ? 'ふつう' : '高め'),
      distance => v.toStringAsFixed(1),
      bp => day?.bpDia == null ? '${v.round()}' : '${v.round()}/${day!.bpDia}',
      _ => grouped(v.round()),
    };
  }
}

extension MetricSpeech on Metric {
  /// Value as a screen reader says it, with the unit: 「6 時間 21 分」,
  /// not 「6:21」, which reads as a clock time.
  String spoken(num? v, {DayMetrics? day}) {
    if (v == null) return '記録なし';
    if (this == Metric.sleep) {
      final m = v.round();
      return '${m ~/ 60} 時間 ${m % 60} 分';
    }
    final s = format(v, day: day);
    return unit.isEmpty ? s : '$s $unit';
  }
}

String grouped(int n) => n.toString().replaceAllMapped(
  RegExp(r'(\d)(?=(\d{3})+$)'),
  (m) => '${m[1]},',
);

num? total(Iterable<num?> xs) {
  final v = xs.whereType<num>();
  return v.isEmpty ? null : v.reduce((a, b) => a + b);
}

double? average(Iterable<num?> xs) {
  final v = xs.whereType<num>().toList();
  if (v.isEmpty) return null;
  return v.reduce((a, b) => a + b) / v.length;
}
