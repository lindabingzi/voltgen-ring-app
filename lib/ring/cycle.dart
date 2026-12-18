import 'dart:math' as math;

/// Menstrual cycle, estimated from the last period start and the user's
/// usual cycle length. Dates are estimates (目安), not predictions to
/// rely on.
enum CyclePhase { period, afterPeriod, secondHalf, beforePeriod }

class CycleInfo {
  const CycleInfo({
    required this.lastStart,
    this.cycleLength = 28,
    this.periodLength = 5,
  });
  final DateTime lastStart;
  final int cycleLength;
  final int periodLength;

  static int daysBetween(DateTime a, DateTime b) => _days(a, b);

  static int _days(DateTime a, DateTime b) =>
      DateTime.utc(b.year, b.month, b.day)
          .difference(DateTime.utc(a.year, a.month, a.day))
          .inDays;

  /// 1-based day since the last period started. Keeps counting past
  /// [cycleLength] when the next period is late: the app never assumes
  /// a period that was not recorded.
  int dayOn(DateTime today) {
    final d = _days(lastStart, today);
    return d < 0 ? d % cycleLength + 1 : d + 1;
  }

  CyclePhase phaseOn(DateTime today) {
    final d = dayOn(today);
    if (d <= periodLength) return CyclePhase.period;
    if (d <= cycleLength ~/ 2 - 1) return CyclePhase.afterPeriod;
    if (d <= cycleLength - 7) return CyclePhase.secondHalf;
    return CyclePhase.beforePeriod;
  }

  /// Estimated start of the next period. In the past when it is late.
  DateTime nextStart(DateTime today) => DateTime(
      lastStart.year, lastStart.month, lastStart.day + cycleLength);

  int daysUntilNext(DateTime today) => cycleLength - dayOn(today) + 1;

  /// Days past the estimated start with no period yet; 0 when on time.
  int lateDays(DateTime today) => math.max(0, dayOn(today) - cycleLength - 1);

  /// First and last day (1-based) of each phase, in order. The same
  /// bounds as [phaseOn], so every day belongs to one phase only.
  List<(CyclePhase, int, int)> get ranges {
    final out = <(CyclePhase, int, int)>[];
    var from = 1;
    for (final (phase, last) in [
      (CyclePhase.period, periodLength),
      (CyclePhase.afterPeriod, cycleLength ~/ 2 - 1),
      (CyclePhase.secondHalf, cycleLength - 7),
      (CyclePhase.beforePeriod, cycleLength),
    ]) {
      // A long period in a short cycle can leave a phase with no days.
      if (last < from) continue;
      out.add((phase, from, last));
      from = last + 1;
    }
    return out;
  }
}

extension CyclePhaseText on CyclePhase {
  String get label => switch (this) {
        CyclePhase.period => '生理中',
        CyclePhase.afterPeriod => '生理のあと',
        CyclePhase.secondHalf => '周期の後半',
        CyclePhase.beforePeriod => '生理前',
      };

  /// One soft sentence per phase.
  String get note => switch (this) {
        CyclePhase.period => '無理をせず、あたたかく過ごしましょう。',
        CyclePhase.afterPeriod => '体が軽く感じやすいころです。',
        CyclePhase.secondHalf => '少しずつ、ゆっくりペースに。',
        CyclePhase.beforePeriod => '眠りが浅くなりやすいころです。',
      };
}

/// Usual cycle and period length learned from recorded period starts.
///
/// Recent cycles weigh more. Gaps that look like a missed record are
/// left out. With few records the user's own setting still counts, and
/// [spread] says how far the date may move for her.
class CycleEstimate {
  const CycleEstimate(this.cycleLength, this.spread, this.cycles);
  final int cycleLength;

  /// Plus or minus days around the estimated start; 0 = not known yet.
  final int spread;

  /// Number of full cycles the estimate rests on.
  final int cycles;

  /// The shortest and longest cycle the app works with.
  static const minLength = 21, maxLength = 40;

  /// Two starts closer than this are not two cycles. Well under the
  /// shortest cycle, so an early period still counts; the store uses the
  /// same number to tell a new period from days of the same one.
  static const minGap = 15;

  static CycleEstimate from(List<DateTime> starts, {required int usual}) {
    final sorted = [...starts]..sort();
    var gaps = [
      for (var i = 1; i < sorted.length; i++)
        CycleInfo.daysBetween(sorted[i - 1], sorted[i]),
    ].where((g) => g >= minGap && g <= 60).toList();
    if (gaps.length >= 3) {
      final m = ([...gaps]..sort())[gaps.length ~/ 2];
      // About double the usual length: a period was not recorded.
      gaps = gaps.where((g) => g <= m * 1.6).toList();
    }
    if (gaps.length > 6) gaps = gaps.sublist(gaps.length - 6);
    if (gaps.isEmpty) return CycleEstimate(usual, 0, 0);
    // Her setting counts as much as three cycles would, until she has
    // them.
    var sum = usual * math.max(0, 3 - gaps.length).toDouble();
    var weight = math.max(0, 3 - gaps.length).toDouble();
    for (var i = 0; i < gaps.length; i++) {
      final w = 1 + i * .5; // newer cycles weigh more
      sum += gaps[i] * w;
      weight += w;
    }
    final mean = sum / weight;
    var spread = 0;
    if (gaps.length >= 2) {
      final v = gaps.map((g) => (g - mean) * (g - mean)).reduce((a, b) => a + b) /
          gaps.length;
      spread = math.sqrt(v).round().clamp(0, 7);
    }
    return CycleEstimate(
        mean.round().clamp(minLength, maxLength), spread, gaps.length);
  }
}
