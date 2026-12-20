import 'package:voltgen_ring/ui/screens/today.dart';
import 'package:voltgen_ring/ui/widgets/sleep_flow.dart';

/// The night drawn in the prototype (23:40 → 6:52), as fractions of 280.
List<FlowPart> prototypeNight() {
  const cuts = [
    0.0,
    12.6,
    37.2,
    61.8,
    72.2,
    78.7,
    103.3,
    122.7,
    143.4,
    169.4,
    194.0,
    207.0,
    229.0,
    254.9,
    274.4,
    280.0,
  ];
  const stages = [
    FlowStage.light,
    FlowStage.deep,
    FlowStage.light,
    FlowStage.rem,
    FlowStage.awake, //
    FlowStage.light,
    FlowStage.deep,
    FlowStage.light,
    FlowStage.rem,
    FlowStage.light,
    FlowStage.deep,
    FlowStage.light,
    FlowStage.rem,
    FlowStage.light,
    FlowStage.awake,
  ];
  return [
    for (var i = 0; i < stages.length; i++)
      FlowPart(stages[i], cuts[i] / 280, cuts[i + 1] / 280),
  ];
}

/// The data on the prototype's Today screen.
final todayFixture = TodayData(
  date: '12月12日(土)',
  battery: 78,
  watcher: 'ルナ',
  hours: 7,
  minutes: 12,
  line: 'よく眠れた夜でした。',
  parts: prototypeNight(),
  bedtime: '23:40',
  wake: '6:52',
  restingHr: '58',
  hrv: '42',
  steps: '6,840',
  weekLine: '睡眠が 18 分伸びました',
);
