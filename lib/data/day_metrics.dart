// What the detail pages show for one day. Sleep, resting heart rate,
// HRV and steps come from the ring; the rest are fixtures for the demo
// ring (MockRingDevice) and null for a real one.
import 'dart:math' as math;

import '../ring/activity.dart';
import '../ring/models.dart';
import '../ring/ring_device.dart';
import 'days.dart';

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

/// The hour-by-hour day view is drawn from fixtures.
bool hasHourly(RingDevice ring) => _demo(ring);

/// True for the demo ring, whose values are fixtures.
bool isDemo(RingDevice ring) => _demo(ring);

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


num? total(Iterable<num?> xs) {
  final v = xs.whereType<num>();
  return v.isEmpty ? null : v.reduce((a, b) => a + b);
}

double? average(Iterable<num?> xs) {
  final v = xs.whereType<num>().toList();
  if (v.isEmpty) return null;
  return v.reduce((a, b) => a + b) / v.length;
}

/// The text summary for 自分の AI に相談する: the last days as one line.
String aiSummary(List<DayMetrics> days) {
  if (days.isEmpty) return '';
  final f = days.first.day, l = days.last.day;
  final parts = <String>[];
  final sleep = average(days.map((d) => d.sleepMin));
  if (sleep != null) {
    final m = sleep.round();
    parts.add('平均睡眠 ${m ~/ 60}時間${m % 60}分');
  }
  // Bedtimes as minutes after 18:00 so that 23:50 and 0:10 sit together.
  final beds = [
    for (final d in days)
      if (d.bedtime != null)
        ((d.bedtime!.hour * 60 + d.bedtime!.minute) - 18 * 60) % (24 * 60),
  ];
  if (beds.isNotEmpty) {
    final avg = average(beds)!;
    final sd = math.sqrt(
      beds.map((b) => (b - avg) * (b - avg)).reduce((a, b) => a + b) /
          beds.length,
    );
    final t = (avg.round() + 18 * 60) % (24 * 60);
    parts.add(
      '就寝 ${t ~/ 60}:${(t % 60).toString().padLeft(2, '0')}'
      ' (±${sd.round()}分)',
    );
  }
  final rhr = average(days.map((d) => d.rhr));
  if (rhr != null) parts.add('安静時心拍数 ${rhr.round()} bpm');
  final hrv = average(days.map((d) => d.hrv));
  if (hrv != null) parts.add('HRV ${hrv.round()} ms');
  final steps = average(days.map((d) => d.steps));
  if (steps != null) parts.add('1日平均 ${commas(steps.round())} 歩');
  if (parts.isEmpty) return '';
  return '${f.month}/${f.day}〜${l.month}/${l.day} の記録 (参考値): '
      '${parts.join('、')}。';
}
