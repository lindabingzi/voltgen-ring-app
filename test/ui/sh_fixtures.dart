import 'package:voltgen_ring/theme/design_tokens.g.dart';
import 'package:voltgen_ring/ui/screens/sh/all_data.dart';
import 'package:voltgen_ring/ui/screens/sh/kiroku_states.dart';
import 'package:voltgen_ring/ui/screens/sleep_day.dart';
import 'package:voltgen_ring/ui/widgets/sh_sleep.dart';
import 'package:voltgen_ring/ui/widgets/sleep_cards.dart';
import 'package:voltgen_ring/ui/screens/sh/detail.dart';
import 'package:voltgen_ring/ui/screens/sh/today_states.dart';
import 'package:voltgen_ring/ui/screens/sh/weekly.dart';

/// Home page states as the prototype shows them.
const shTodayFirst = HomeStatusData(
  date: '12月12日(土)',
  battery: 78,
  steps: '320',
);

const shTodayNone = HomeStatusData(
  date: '12月12日(土)',
  battery: 78,
  steps: '6,840',
  weekLine: '睡眠が 18 分伸びました',
  lastNight: '7時間34分',
  lastNightWhen: '12/10 の夜',
);

const shTodayOff = HomeStatusData(
  date: '12月12日(土)',
  battery: 42,
  batterySince: '12/9',
  restingHr: '59',
  hrv: '40',
  steps: '5,210',
  daysAway: 3,
);

const shTodaySync = HomeStatusData(
  date: '12月12日(土)',
  battery: 78,
  syncPercent: 43,
);

const shWeekly = WeeklyData(
  range: '12月6日〜12日',
  headline: '寝る時刻がそろって、\n睡眠が 18 分伸びました。',
  line: '水曜日だけ短めでしたが、週末にしっかり取り戻せています。',
  figures: [
    WeekFigure('平均睡眠', DColors.cFF5B57E8, '7:02', '先週より +18分'),
    WeekFigure('就寝時刻', DColors.cFF5B57E8, '23:38', 'ばらつき ±18分'),
    WeekFigure('安静時心拍数', DColors.cFFE5484D, '59', '先週より −2', unit: 'bpm'),
    WeekFigure(
      '消費カロリー',
      DColors.cFFF2662F,
      '298',
      '1 日平均 ・ 先週より +6%',
      unit: 'kcal',
      noteDark: true,
    ),
  ],
  watcher: 'ルナ',
  advice: 'よく歩いた日ほど深く眠れていました。ひと駅分、歩いて帰ってみませんか。',
);

const shHeart = HeartDetailData(
  value: '58',
  hourly: [
    35, 30, 27, 24, 27, 32, 47, 71, 88, 77, 65, 83, //
    100, 80, 68, 74, 94, 118, 83, 65, 59, 53, 44, 38,
  ],
  status: 'いつもの範囲です',
  line: '過去 30 日は 56〜62 bpm。低めで安定しているほど、体が休めているサインです。',
);

const shSteps = StepsDetailData(
  caption: '1日の平均 ・ 12月6日〜12日',
  average: '7,780',
  bars: [82, 98, 68, 117, 130, 138, 91],
  days: ['日', '月', '火', '水', '木', '金', '土'],
  insight: '8,000 歩を超えた日は、深い睡眠が平均 18 分長くなっています。',
  insightNote: '過去 30 日のあなたの記録から',
  calories: '312 kcal',
  distance: '4.6 km',
);

const shAllData = AllDataValues(
  sleep: '7:12',
  restingHr: '58',
  hrv: '46',
  spo2: '97',
  skinTemp: '+0.2',
  stress: '低め',
  steps: '6,840',
  calories: '312',
  distance: '4.6',
  workouts: '2',
  bloodPressure: '118/76',
);

const shWeek = SleepWeekData(
  title: '12月6日 – 12日',
  nightsSlept: 6,
  avgMinutes: 426,
  avgScore: 88,
  line: '6 日のうち 5 日が 85 点以上。9日(水) だけ、寝た時刻が遅く短めでした。',
  nights: [
    WeekNight(
      weekday: '日',
      day: '6',
      label: '12月6日(日) 7時間30分、スコア 93',
      minutes: 450,
      score: 93,
      shares: [4, 22, 55, 19],
    ),
    WeekNight(
      weekday: '月',
      day: '7',
      label: '12月7日(月) 7時間5分、スコア 87',
      minutes: 425,
      score: 87,
      shares: [6, 21, 56, 17],
    ),
    WeekNight(
      weekday: '火',
      day: '8',
      label: '12月8日(火) 7時間20分、スコア 90',
      minutes: 440,
      score: 90,
      shares: [5, 22, 55, 18],
    ),
    WeekNight(
      weekday: '水',
      day: '9',
      label: '12月9日(水) 5時間41分、スコア 72',
      minutes: 341,
      score: 72,
      shares: [10, 21, 57, 12],
      low: true,
      open: 'KirokuLow',
    ),
    WeekNight(
      weekday: '木',
      day: '10',
      label: '12月10日(木) 7時間48分、スコア 96',
      minutes: 468,
      score: 96,
      shares: [4, 23, 52, 21],
    ),
    WeekNight(
      weekday: '金',
      day: '11',
      label: '12月11日(金) 7時間12分、スコア 92',
      minutes: 432,
      score: 92,
      shares: [5, 22, 53, 20],
      open: 'Kiroku',
    ),
    WeekNight(weekday: '土', day: '12', label: '12月12日(土) 今夜'),
  ],
  spread: 'ばらつき ±32分',
  bedWake: [
    BedWake(80, 530),
    BedWake(105, 530),
    BedWake(90, 530),
    BedWake(185, 525, odd: true),
    BedWake(60, 530),
    BedWake(100, 530),
    null,
  ],
  bedLine: '9日(水) は 1:05 に寝ました。ほかの夜は 23:00〜23:45 です。',
  compare: [
    CompareRow('平均睡眠時間', '先週は 6時間48分', '7時間06分'),
    CompareRow('平均スコア', '先週は 85', '88'),
    CompareRow('就寝時刻のばらつき', '先週は ±41分', '±32分'),
  ],
);

final shMonth = SleepMonthData(
  title: '2026年12月',
  month: 12,
  avgScore: 87,
  line: 'ルナが見守った 9 日のうち、5 日が 90 点以上でした。',
  watcher: 'ルナ',
  days: [
    const MonthDay.blank(),
    const MonthDay.blank(),
    const MonthDay(MonthDayKind.score, day: 1, score: 84),
    const MonthDay(MonthDayKind.none, day: 2, open: 'KirokuNone'),
    const MonthDay(MonthDayKind.score, day: 3, score: 79),
    const MonthDay(MonthDayKind.score, day: 4, score: 91),
    const MonthDay(MonthDayKind.none, day: 5, open: 'KirokuNone'),
    const MonthDay(MonthDayKind.score, day: 6, score: 93),
    const MonthDay(MonthDayKind.score, day: 7, score: 87),
    const MonthDay(MonthDayKind.score, day: 8, score: 90),
    const MonthDay(MonthDayKind.score, day: 9, score: 72, open: 'KirokuLow'),
    const MonthDay(MonthDayKind.score, day: 10, score: 96),
    const MonthDay(MonthDayKind.score, day: 11, score: 92, open: 'Kiroku'),
    const MonthDay(MonthDayKind.tonight, day: 12),
    for (var d = 13; d <= 31; d++) MonthDay(MonthDayKind.future, day: d),
  ],
);

const shLow = SleepLowData(
  night: NightData(
    title: '12月9日(水) の夜',
    bedMinute: 65,
    total: 341,
    score: 72,
    shares: [12, 57, 21, 10],
    line: '睡眠時間が短く、深い睡眠も少なめでした。寝た時刻が、いつもより 1 時間 25 分遅かった夜です。',
    blocks: [
      StageBlock(Stage.light, 0, 24),
      StageBlock(Stage.deep, 24, 26),
      StageBlock(Stage.light, 50, 42),
      StageBlock(Stage.rem, 92, 16),
      StageBlock(Stage.awake, 108, 14),
      StageBlock(Stage.light, 122, 48),
      StageBlock(Stage.deep, 170, 15),
      StageBlock(Stage.light, 185, 40),
      StageBlock(Stage.rem, 225, 30),
      StageBlock(Stage.awake, 255, 10),
      StageBlock(Stage.light, 265, 42),
      StageBlock(Stage.rem, 307, 26),
      StageBlock(Stage.awake, 333, 8),
    ],
    stats: [
      StageStat(Stage.deep, 12, 41, 'いつもより −27分', strong: true),
      StageStat(Stage.light, 57, 196, 'いつも通り'),
      StageStat(Stage.rem, 21, 72, 'いつもより −24分', strong: true),
      StageStat(Stage.awake, 9, 32, '2 回'),
    ],
    compare: [
      CompareRow('就寝時刻', 'いつもは 23:40 ごろ', '1:05'),
      CompareRow('寝つくまで', 'いつもは 15分', '28分'),
      CompareRow('睡眠中の心拍数', 'いつもは 54 bpm', '55 bpm'),
    ],
  ),
  tipTitle: '今夜は 30 分早く、0:30 までに布団へ',
  tipLine: 'ここ 3 日、寝た時刻がだんだん遅くなっています（23:30 → 23:45 → 1:05）。起きる時刻はほぼ同じなので、睡眠時間が短くなっています。',
  remindAt: '0:00',
  ticks: [120, 240, 360],
);
