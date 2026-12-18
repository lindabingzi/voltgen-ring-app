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

  /// 1-based day of the current cycle.
  int dayOn(DateTime today) => _days(lastStart, today) % cycleLength + 1;

  CyclePhase phaseOn(DateTime today) {
    final d = dayOn(today);
    if (d <= periodLength) return CyclePhase.period;
    if (d <= cycleLength ~/ 2 - 1) return CyclePhase.afterPeriod;
    if (d <= cycleLength - 7) return CyclePhase.secondHalf;
    return CyclePhase.beforePeriod;
  }

  DateTime nextStart(DateTime today) {
    final t = DateTime(today.year, today.month, today.day);
    return t.add(Duration(days: cycleLength - dayOn(today) + 1));
  }

  int daysUntilNext(DateTime today) => cycleLength - dayOn(today) + 1;

  /// First and last day (1-based) of each phase, in order.
  List<(CyclePhase, int, int)> get ranges => [
        for (final r in [
          (CyclePhase.period, 1, periodLength),
          (CyclePhase.afterPeriod, periodLength + 1, cycleLength ~/ 2 - 1),
          (CyclePhase.secondHalf, cycleLength ~/ 2, cycleLength - 7),
          (CyclePhase.beforePeriod, cycleLength - 6, cycleLength),
        ])
          // A long period in a short cycle can leave a phase with no days.
          if (r.$3 >= r.$2) r,
      ];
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
        CyclePhase.period => '無理をせず、あたたかくして過ごしましょう。',
        CyclePhase.afterPeriod => '体が軽く感じやすいころです。',
        CyclePhase.secondHalf => '少しずつ、ゆっくりペースに。',
        CyclePhase.beforePeriod => '眠りが浅くなりやすいころです。',
      };
}
