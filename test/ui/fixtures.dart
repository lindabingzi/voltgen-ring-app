import 'package:voltgen_ring/ui/screens/sleep_day.dart';
import 'package:voltgen_ring/ui/screens/today.dart';
import 'package:voltgen_ring/ui/widgets/sleep_cards.dart';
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

/// The night on the prototype's Kiroku screen.
const nightFixture = NightData(
  title: '12月11日(金) の夜',
  bedMinute: 23 * 60 + 40,
  total: 432,
  score: 92,
  shares: [20, 53, 22, 5],
  line: '深い睡眠が全体の 20%。いつも (16%) より多く、よく休めた夜でした。',
  blocks: [
    StageBlock(Stage.light, 0, 20),
    StageBlock(Stage.deep, 20, 38),
    StageBlock(Stage.light, 58, 38),
    StageBlock(Stage.rem, 96, 16),
    StageBlock(Stage.awake, 112, 10),
    StageBlock(Stage.light, 122, 38),
    StageBlock(Stage.deep, 160, 30),
    StageBlock(Stage.light, 190, 32),
    StageBlock(Stage.rem, 222, 40),
    StageBlock(Stage.light, 262, 38),
    StageBlock(Stage.deep, 300, 20),
    StageBlock(Stage.light, 320, 34),
    StageBlock(Stage.rem, 354, 40),
    StageBlock(Stage.light, 394, 30),
    StageBlock(Stage.awake, 424, 8),
  ],
  stats: [
    StageStat(Stage.deep, 20, 88, 'いつもより +20分', strong: true),
    StageStat(Stage.light, 53, 230, 'いつも通り'),
    StageStat(Stage.rem, 22, 96, 'いつも通り'),
    StageStat(Stage.awake, 5, 18, '1 回だけ'),
  ],
  compare: [
    CompareRow('寝つくまで', 'いつもは 15分', '12分'),
    CompareRow('夜中の目覚め', 'いつもは 2回', '1回'),
    CompareRow('睡眠中の心拍数', 'いつもは 54 bpm', '52 bpm'),
  ],
  nap: (when: '12月11日 13:10 – 13:35', line: '30 分以内の短い昼寝でした', minutes: 25),
);
