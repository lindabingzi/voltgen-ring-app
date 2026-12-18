import 'models.dart';
import 'sleep_codec.dart' show RingPlatform;

/// Decoding for steps, heart rate and HRV as the native bridges send them.
/// The bridges pass SDK values through untouched; everything that needs a
/// decision is here, where it can be tested.
///
/// Wire shapes (method, argument `dayIndex`: 0 today, 1 yesterday, ...):
///
/// `steps` -> list of 15-minute slots.
///   Android `BleStepDetails`: {year, month, day, timeIndex, steps
///   (walkSteps), calorie, distance}.
///   iOS `QCSportModel`: {date ("yyyy-MM-dd HH:mm:ss"), steps
///   (totalStepCount), calorie (calories), distance}.
///
/// `heartRate` -> {interval, values, ...}: one value per slot from local
///   midnight, 0 for no reading.
///   Android `ReadHeartRateRsp`: interval in minutes, plus utc.
///   iOS `QCSchedualHeartRateModel`: interval in seconds, plus date.
///
/// `hrv` -> {values, ...}: milliseconds on a 5-minute grid from local
///   midnight, 0 for no reading.
///   Android `HRVRsp`: interval is the ring's own spacing in minutes.
///   iOS `QCHRVDayModel`: interval is the grid (5), plus date, start,
///   deviceInterval.

/// One reading at a local wall-clock time.
class VitalSample {
  const VitalSample(this.at, this.value);
  final DateTime at;
  final int value;
}

/// The readings of one calendar day.
class DaySamples {
  const DaySamples(this.day, this.samples);
  final DateTime day;
  final List<VitalSample> samples;
}

/// Step totals of one calendar day.
class StepsDay {
  const StepsDay({
    required this.day,
    required this.steps,
    this.caloriesRaw,
    this.distanceMeters,
  });
  final DateTime day;
  final int steps;
  final double? caloriesRaw;
  final int? distanceMeters;
}

/// Heart rates outside this range are sensor noise or filler bytes.
const minBpm = 30;
const maxBpm = 220;

/// 0 is "no reading"; 255 is the protocol's filler byte.
const maxHrvMs = 254;

/// Readings needed before a day without a night gets a resting value:
/// an hour at the usual 5-minute spacing.
const minDayReadings = 12;

/// Readings averaged for the night's lowest stable value.
const stableReadings = 3;

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

num? _num(Object? v) => v is num ? v : null;

DateTime? _ymd(Object? y, Object? m, Object? d) {
  final yy = _num(y)?.toInt(), mm = _num(m)?.toInt(), dd = _num(d)?.toInt();
  if (yy == null || mm == null || dd == null) return null;
  if (yy < 2020 || mm < 1 || mm > 12 || dd < 1 || dd > 31) return null;
  return DateTime(yy, mm, dd);
}

/// Reads the date from "yyyy-MM-dd" or "yyyy-MM-dd HH:mm:ss".
DateTime? _parseDay(Object? v) {
  if (v is! String || v.length < 10) return null;
  final p = v.substring(0, 10).split('-');
  if (p.length != 3) return null;
  return _ymd(int.tryParse(p[0]), int.tryParse(p[1]), int.tryParse(p[2]));
}

/// The ring's own date wins when it is next to the day that was asked
/// for (a read can cross midnight). A date further off is a ring clock
/// that was never set, so the asked day stands.
DateTime _dayOr(DateTime expected, DateTime? given) {
  final e = dateOnly(expected);
  if (given == null) return e;
  final off = DateTime.utc(given.year, given.month, given.day)
      .difference(DateTime.utc(e.year, e.month, e.day))
      .inDays;
  return off.abs() <= 1 ? given : e;
}

/// Sums the day's slots. Null when the ring sent no slots at all; a day
/// of slots that are all zero is a real 0.
StepsDay? decodeSteps(
    RingPlatform p, List<Map<Object?, Object?>> rows, DateTime expected) {
  DateTime? rowDay(Map<Object?, Object?> m) => switch (p) {
        RingPlatform.android => _ymd(m['year'], m['month'], m['day']),
        RingPlatform.ios => _parseDay(m['date']),
      };
  // The date of the rows that count: the asked day when any row carries
  // it (the buffer can still hold a slot of another day), else the first.
  final want = dateOnly(expected);
  DateTime? given;
  for (final m in rows) {
    final d = rowDay(m);
    if (d == null) continue;
    given ??= d;
    if (d == want) {
      given = d;
      break;
    }
  }
  final day = _dayOr(expected, given);
  var steps = 0, distance = 0, any = false, anyDistance = false;
  double? calories;
  for (final m in rows) {
    final s = _num(m['steps'])?.toInt();
    if (s == null || s < 0) continue;
    // A slot stamped with another date is another day's.
    final d = rowDay(m);
    if (d != null && d != given) continue;
    any = true;
    steps += s;
    final c = _num(m['calorie'])?.toDouble();
    if (c != null && c >= 0) calories = (calories ?? 0) + c;
    final dist = _num(m['distance'])?.toInt();
    if (dist != null && dist >= 0) {
      distance += dist;
      anyDistance = true;
    }
  }
  if (!any) return null;
  return StepsDay(
    day: day,
    steps: steps,
    caloriesRaw: calories,
    distanceMeters: anyDistance ? distance : null,
  );
}

List<VitalSample> _slots(DateTime day, Object? values, int slotMinutes,
    bool Function(int) ok, DateTime? now) {
  final out = <VitalSample>[];
  if (values is! List || slotMinutes <= 0) return out;
  for (var i = 0; i < values.length; i++) {
    final minute = i * slotMinutes;
    // The Android buffer can run past the end of the day.
    if (minute >= 24 * 60) break;
    final v = _num(values[i])?.toInt();
    if (v == null || !ok(v)) continue;
    final at = DateTime(day.year, day.month, day.day, 0, minute);
    // A slot that has not happened yet holds what the ring's buffer had
    // there before. The Android SDK clears those only for a buffer of
    // exactly 288 bytes, and it comes in packets of 13.
    if (now != null && at.isAfter(now)) break;
    out.add(VitalSample(at, v));
  }
  return out;
}

/// Scheduled heart-rate readings of one day. Slots with no reading
/// (0, not worn), out-of-range values and slots later than [now] are
/// left out.
DaySamples decodeHeartRate(
    RingPlatform p, Map<Object?, Object?>? wire, DateTime expected,
    {DateTime? now}) {
  final w = wire ?? const {};
  final day = _dayOr(expected, _parseDay(w['date']));
  final raw = _num(w['interval'])?.toInt() ?? 0;
  final minutes = switch (p) {
    // ReadHeartRateRsp.range, minutes (default 5).
    RingPlatform.android => raw > 0 ? raw : 5,
    // QCSchedualHeartRateModel.secondInterval, seconds (commonly 300).
    RingPlatform.ios => raw >= 60 ? raw ~/ 60 : 5,
  };
  return DaySamples(
      day,
      _slots(
          day, w['values'], minutes, (v) => v >= minBpm && v <= maxBpm, now));
}

/// HRV readings of one day, in milliseconds. Both SDKs put them on a
/// 5-minute grid whatever the ring's own spacing is. Slots later than
/// [now] are left out.
DaySamples decodeHrv(
    RingPlatform p, Map<Object?, Object?>? wire, DateTime expected,
    {DateTime? now}) {
  final w = wire ?? const {};
  final day = _dayOr(expected, _parseDay(w['date']));
  final raw = _num(w['interval'])?.toInt() ?? 0;
  final minutes = switch (p) {
    // HRVRsp.getArray() is always the 288-slot grid; interval is the
    // ring's spacing and does not change the slot length.
    RingPlatform.android => 5,
    RingPlatform.ios => raw > 0 ? raw : 5,
  };
  return DaySamples(
      day,
      _slots(day, w['values'], minutes, (v) => v > 0 && v <= maxHrvMs, now));
}

bool _inDay(DateTime at, DateTime day) =>
    at.year == day.year && at.month == day.month && at.day == day.day;

List<VitalSample> _during(List<VitalSample> samples, SleepNight night) {
  final from = night.bedtime, to = night.wakeTime;
  return [
    for (final s in samples)
      if (!s.at.isBefore(from) && !s.at.isAfter(to)) s,
  ]..sort((a, b) => a.at.compareTo(b.at));
}

/// Resting heart rate for [day], a reference value (目安).
///
/// With the night that ended on [day]: the lowest average of
/// [stableReadings] readings in a row between bedtime and waking, so one
/// low blip does not count. Without a night, or with fewer readings than
/// that in it: the 10th percentile of the day's readings, once there are
/// [minDayReadings]. Otherwise null.
///
/// [samples] may hold other days; the night usually starts the evening
/// before.
int? restingHeartRate(List<VitalSample> samples,
    {required DateTime day, SleepNight? night}) {
  if (night != null) {
    final w = _during(samples, night);
    if (w.length >= stableReadings) {
      double? low;
      for (var i = 0; i + stableReadings <= w.length; i++) {
        var sum = 0;
        for (var j = i; j < i + stableReadings; j++) {
          sum += w[j].value;
        }
        final mean = sum / stableReadings;
        if (low == null || mean < low) low = mean;
      }
      return low!.round();
    }
  }
  final d = [
    for (final s in samples)
      if (_inDay(s.at, day)) s.value,
  ]..sort();
  if (d.length < minDayReadings) return null;
  return d[(d.length * 0.1).ceil() - 1];
}

/// HRV for [day] in milliseconds: the average of the readings during the
/// night that ended on [day], or of the whole day when there is no night
/// or it holds no reading. Null without readings.
int? hrvFor(List<VitalSample> samples,
    {required DateTime day, SleepNight? night}) {
  var v = night == null
      ? const <int>[]
      : [for (final s in _during(samples, night)) s.value];
  if (v.isEmpty) {
    v = [
      for (final s in samples)
        if (_inDay(s.at, day)) s.value,
    ];
  }
  if (v.isEmpty) return null;
  return (v.reduce((a, b) => a + b) / v.length).round();
}
