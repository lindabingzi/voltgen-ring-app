/// Domain models. Health values are shown as reference values (参考値),
/// never as a diagnosis.
enum SleepStage { awake, rem, light, deep }

class SleepSegment {
  const SleepSegment(this.stage, this.startMin, this.minutes);
  final SleepStage stage;

  /// Minutes from the start of the night.
  final int startMin;
  final int minutes;
}

class SleepNight {
  const SleepNight({
    required this.bedtime,
    required this.segments,
  });
  final DateTime bedtime;
  final List<SleepSegment> segments;

  int get spanMinutes =>
      segments.isEmpty ? 0 : segments.last.startMin + segments.last.minutes;

  /// Time asleep: everything except awake segments.
  int get asleepMinutes => segments
      .where((s) => s.stage != SleepStage.awake)
      .fold(0, (a, s) => a + s.minutes);

  DateTime get wakeTime => bedtime.add(Duration(minutes: spanMinutes));
}

class DailySummary {
  const DailySummary({
    required this.day,
    this.night,
    this.restingHeartRate,
    this.hrvMs,
    this.steps,
  });
  final DateTime day;
  final SleepNight? night;
  final int? restingHeartRate;
  final int? hrvMs;
  final int? steps;
}

/// What the ring recorded for one calendar day, besides sleep. A null
/// field means unknown: not worn, not read yet, or not supported.
class DayVitals {
  const DayVitals({
    required this.day,
    this.steps,
    this.restingHeartRate,
    this.hrvMs,
    this.caloriesRaw,
    this.distanceMeters,
  });
  final DateTime day;
  final int? steps;

  /// Reference value (目安), see `restingHeartRate` in vitals_codec.dart.
  final int? restingHeartRate;
  final int? hrvMs;

  /// Calories as the SDK reports them. The unit is not confirmed on a
  /// real ring yet, so nothing shows this.
  final double? caloriesRaw;
  final int? distanceMeters;

  bool get isEmpty =>
      steps == null &&
      restingHeartRate == null &&
      hrvMs == null &&
      caloriesRaw == null &&
      distanceMeters == null;
}

enum RingLink { disconnected, connecting, syncing, connected }

class RingStatus {
  const RingStatus({required this.link, this.batteryPercent, this.name});
  final RingLink link;
  final int? batteryPercent;
  final String? name;
}
