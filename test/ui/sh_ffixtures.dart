// Female (F*) versions of the sh group's prototype data.
import 'package:voltgen_ring/theme/design_tokens.g.dart';
import 'package:voltgen_ring/ui/screens/sh/all_data.dart';
import 'package:voltgen_ring/ui/screens/sh/detail.dart';
import 'package:voltgen_ring/ui/screens/sh/kiroku_states.dart';
import 'package:voltgen_ring/ui/screens/sh/weekly.dart';
import 'package:voltgen_ring/ui/screens/sh/today_states.dart';
import 'package:voltgen_ring/ui/screens/sleep_day.dart';
import 'package:voltgen_ring/ui/screens/today.dart';
import 'package:voltgen_ring/ui/widgets/sh_home.dart';

import 'fixtures.dart';
import 'sh_fixtures.dart';

const fCycle = ShCycle(
  day: 11,
  phase: '生理のあと',
  next: '次は 12月30日ごろ',
  line: '体が軽く感じやすいころ。\n好きなこと、やってみない？',
);

TodayData fToday({int battery = 78}) => TodayData(
  date: '12月12日(土)',
  battery: battery,
  watcher: 'ルナ',
  hours: 7,
  minutes: 12,
  line: 'ぐっすり眠れたね。',
  parts: prototypeNight(),
  bedtime: '23:40',
  wake: '6:52',
  restingHr: '58',
  hrv: '42',
  steps: '6,840',
  weekLine: '眠りが 18 分のびたよ',
  cycle: fCycle,
);

const fTodayFirst = HomeStatusData(
  date: '12月12日(土)',
  battery: 78,
  steps: '320',
);

const fTodayNone = HomeStatusData(
  date: '12月12日(土)',
  battery: 78,
  steps: '6,840',
  weekLine: '眠りが 18 分のびたよ',
  lastNight: '7時間34分',
  lastNightWhen: '12/10 の夜',
  cycle: fCycle,
);

const fTodayOff = HomeStatusData(
  date: '12月12日(土)',
  battery: 42,
  batterySince: '12/9',
  restingHr: '59',
  hrv: '40',
  steps: '5,210',
  daysAway: 3,
  cycle: fCycle,
);

const fTodaySync = HomeStatusData(
  date: '12月12日(土)',
  battery: 78,
  syncPercent: 43,
);

/// FKiroku: the same night, in the female copy.
final fNight = NightData(
  title: nightFixture.title,
  bedMinute: nightFixture.bedMinute,
  total: nightFixture.total,
  score: nightFixture.score,
  shares: nightFixture.shares,
  line: '深い眠りが全体の 20%。いつも (16%) より\n多くて、よく休めた夜だったね。',
  blocks: nightFixture.blocks,
  stats: nightFixture.stats,
  compare: nightFixture.compare,
  nap: (when: '12月11日 13:10 – 13:35', line: '30 分以内の、短いお昼寝だったね', minutes: 25),
  cycle: (phase: '生理のあと', line: 'ぐっすり眠りやすいころだよ。\n夜ふかしは、ほどほどにね。'),
);

final fWeek = SleepWeekData(
  title: shWeek.title,
  nightsSlept: shWeek.nightsSlept,
  avgMinutes: shWeek.avgMinutes,
  avgScore: shWeek.avgScore,
  line: '6 日のうち 5 日が 85 点以上。9日(水) だけ、寝るのが遅くて短めだったね。',
  nights: shWeek.nights,
  spread: shWeek.spread,
  bedWake: shWeek.bedWake,
  bedLine: '9日(水) は 1:05 に寝たね。ほかの夜は 23:00〜23:45 だよ。',
  compare: shWeek.compare,
);

final fMonth = SleepMonthData(
  title: shMonth.title,
  month: shMonth.month,
  avgScore: shMonth.avgScore,
  line: 'ルナが見守った 9 日のうち、5 日が 90 点以上だったよ。',
  watcher: shMonth.watcher,
  days: shMonth.days,
);

final fLow = SleepLowData(
  night: NightData(
    title: shLow.night.title,
    bedMinute: shLow.night.bedMinute,
    total: shLow.night.total,
    score: shLow.night.score,
    shares: shLow.night.shares,
    line: '眠った時間が短くて、深い眠りも少なめだったね。寝るのが、いつもより 1 時間 25 分遅かった夜だよ。',
    blocks: shLow.night.blocks,
    stats: shLow.night.stats,
    compare: shLow.night.compare,
  ),
  tipTitle: '今夜は 30 分早く、0:30 までにお布団へ',
  tipLine:
      'ここ 3 日、寝る時刻がだんだん遅くなっているよ（23:30 → 23:45 → 1:05）。'
      '起きる時刻はほぼ同じだから、眠る時間が短くなっているみたい。',
  remindAt: shLow.remindAt,
  ticks: shLow.ticks,
);

const fWeekly = WeeklyData(
  range: '12月6日〜12日',
  headline: '寝る時刻がそろって、\n眠りが 18 分伸びたよ。',
  line: '水曜日だけ短めだったけど、\n週末にしっかり取り戻せたね。',
  figures: [
    WeekFigure('平均睡眠', DFColors.cFF9A4F78, '7:02', '先週より +18分'),
    WeekFigure('就寝時刻', DFColors.cFF9A4F78, '23:38', 'ばらつき ±18分'),
    WeekFigure('安静時心拍数', DFColors.cFFE5484D, '59', '先週より −2', unit: 'bpm'),
    WeekFigure('歩数', DFColors.cFFF2662F, '7,420', '先週より +6%', unit: '歩'),
  ],
  watcher: 'ルナ',
  advice: 'よく歩いた日ほど深く眠れたよ。\nひと駅分、歩いて帰ってみない？',
  nextWeek: (phase: '周期の後半へ', line: '火曜日ごろから、周期の後半に入るよ。\n少しずつ、ゆっくりペースにね。'),
);

final fHeart = HeartDetailData(
  value: shHeart.value,
  hourly: shHeart.hourly,
  status: 'いつもの範囲だよ',
  line: '過去 30 日は 56〜62 bpm。低めで安定しているほど、体が休めているサインだよ。',
  cycle: (phase: '生理のあと', line: '周期の後半は、少し高めに出ることがあるよ。\nいつもと違っても、心配いらないよ。'),
);

final fSteps = StepsDetailData(
  caption: shSteps.caption,
  average: shSteps.average,
  bars: shSteps.bars,
  days: shSteps.days,
  insight: '8,000 歩を超えた日は、\n深い眠りが平均 18 分長くなっていたよ。',
  insightNote: shSteps.insightNote,
  calories: shSteps.calories,
  distance: shSteps.distance,
);

const fAllData = AllDataValues(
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
  cycleDay: '11',
  cyclePhase: '生理のあと',
);
