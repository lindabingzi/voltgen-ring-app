/// A finished workout. Auto-detected ones are inferred from ring data and
/// need no input from the user.
enum WorkoutKind { intervalWalk, strength, walking, running }

class Workout {
  const Workout({
    required this.kind,
    required this.start,
    required this.minutes,
    required this.kcal,
    this.auto = false,
  });
  final WorkoutKind kind;
  final DateTime start;
  final int minutes;

  /// Estimated value (推定値), shown with 約.
  final int kcal;
  final bool auto;

  String get name => switch (kind) {
        WorkoutKind.intervalWalk => 'メリハリウォーク',
        WorkoutKind.strength => '筋力トレーニング',
        WorkoutKind.walking => 'ウォーキング',
        WorkoutKind.running => 'ランニング',
      };
}

List<Workout> fixtureWorkouts() => [
      Workout(
          kind: WorkoutKind.intervalWalk,
          start: DateTime(2026, 12, 12, 17, 20),
          minutes: 30,
          kcal: 138),
      Workout(
          kind: WorkoutKind.strength,
          start: DateTime(2026, 12, 12, 7, 30),
          minutes: 25,
          kcal: 104),
      Workout(
          kind: WorkoutKind.walking,
          start: DateTime(2026, 12, 11, 18, 40),
          minutes: 32,
          kcal: 118,
          auto: true),
      Workout(
          kind: WorkoutKind.running,
          start: DateTime(2026, 12, 9, 7, 10),
          minutes: 24,
          kcal: 236,
          auto: true),
    ];
