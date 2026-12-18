import 'models.dart';

/// Which native SDK produced a payload. The two SDKs number sleep stages
/// differently, so stage codes are decoded here, where they can be tested.
enum RingPlatform { android, ios }

/// One raw segment as sent over the platform channel.
class RawSleepSegment {
  const RawSleepSegment(this.start, this.end, this.code);

  /// Unix seconds.
  final int start;
  final int end;

  /// Stage code as the SDK reports it.
  final int code;

  static RawSleepSegment fromWire(Map<Object?, Object?> m) => RawSleepSegment(
        (m['start'] as num).toInt(),
        (m['end'] as num).toInt(),
        (m['type'] as num).toInt(),
      );
}

/// Maps an SDK stage code to a stage. Null means no data or not worn.
///
/// Android `SleepDisplay.SleepDataBean.type` (checked in the 1.0.0.91 AAR
/// bytecode, which differs from the PDF): 1 deep, 2 light, 3 awake, 4 REM,
/// 5 none. iOS `SLEEPTYPE`: 0 none, 1 awake, 2 light, 3 deep, 4 REM,
/// 5 not worn.
SleepStage? stageFor(RingPlatform p, int code) {
  switch (p) {
    case RingPlatform.android:
      return switch (code) {
        1 => SleepStage.deep,
        2 => SleepStage.light,
        3 => SleepStage.awake,
        4 => SleepStage.rem,
        _ => null,
      };
    case RingPlatform.ios:
      return switch (code) {
        1 => SleepStage.awake,
        2 => SleepStage.light,
        3 => SleepStage.deep,
        4 => SleepStage.rem,
        _ => null,
      };
  }
}

/// Builds a night from raw segments. Returns null when nothing usable is
/// left after dropping no-data and not-worn segments.
SleepNight? decodeNight(RingPlatform p, List<RawSleepSegment> raw) {
  var kept = [
    for (final r in raw)
      if (r.end > r.start && stageFor(p, r.code) != null) r,
  ]..sort((a, b) => a.start.compareTo(b.start));
  if (kept.isEmpty) return null;
  kept = _mainBlock(p, kept);
  final t0 = kept.first.start;
  final segments = <SleepSegment>[];
  for (final r in kept) {
    final startMin = ((r.start - t0) / 60).round();
    final minutes = ((r.end - r.start) / 60).round();
    if (minutes <= 0) continue;
    final stage = stageFor(p, r.code)!;
    // Merge back-to-back pieces of the same stage.
    if (segments.isNotEmpty) {
      final last = segments.last;
      if (last.stage == stage && last.startMin + last.minutes == startMin) {
        segments[segments.length - 1] =
            SleepSegment(stage, last.startMin, last.minutes + minutes);
        continue;
      }
    }
    segments.add(SleepSegment(stage, startMin, minutes));
  }
  if (segments.isEmpty) return null;
  final night = SleepNight(
    bedtime: DateTime.fromMillisecondsSinceEpoch(t0 * 1000),
    segments: segments,
  );
  // A few minutes of "sleep" is the ring resting on a desk, not a night.
  return night.asleepMinutes < minNightMinutes ? null : night;
}

const minNightMinutes = 30;

/// A day's data can hold the night and a nap hours later. Pieces more
/// than an hour apart are separate sleeps; the one with the most sleep
/// is the night.
List<RawSleepSegment> _mainBlock(RingPlatform p, List<RawSleepSegment> sorted) {
  final blocks = <List<RawSleepSegment>>[[]];
  for (final r in sorted) {
    final b = blocks.last;
    if (b.isNotEmpty && r.start - b.last.end > 3600) {
      blocks.add([r]);
    } else {
      b.add(r);
    }
  }
  int asleep(List<RawSleepSegment> b) => b
      .where((r) => stageFor(p, r.code) != SleepStage.awake)
      .fold(0, (a, r) => a + r.end - r.start);
  return blocks.reduce((a, b) => asleep(b) > asleep(a) ? b : a);
}

/// The day a night belongs to: the local date the user woke up.
DateTime nightDay(SleepNight n) {
  final w = n.wakeTime;
  return DateTime(w.year, w.month, w.day);
}
