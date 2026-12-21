// Builds the 運動＆休憩 pages' data. Sessions come from the WorkoutStore;
// the ring gives no live heart rate or calories yet, so those are null
// (shown —) except on the demo ring, which keeps the prototype's curve.
import 'dart:math' as math;

import '../../data/day_metrics.dart';
import '../../data/days.dart';
import '../../data/sports.dart';
import '../../ring/activity.dart';
import '../../store/workout_store.dart';
import '../../ui/screens/mv/interval_walk.dart';
import '../../ui/screens/mv/relax.dart';
import '../../ui/screens/mv/sport.dart';
import '../../ui/screens/mv/sport_rec.dart';
import '../app_model.dart';
import 'home_data.dart';

/// Saved sessions, newest first; the demo ring adds the prototype's.
List<WorkoutRecord> recentWorkouts(AppModel m) {
  final all = [
    ...?m.workouts?.all,
    if (isDemo(m.ring))
      for (final w in fixtureWorkouts()) WorkoutRecord.fixture(w),
  ]..sort((a, b) => b.start.compareTo(a.start));
  return all.take(10).toList();
}

SportKind _kind(WorkoutRecord w) {
  if (w.kind == SessionKind.intervalWalk) return SportKind.interval;
  final s = w.sport;
  if (s.contains('ラン') || s == 'マラソン') return SportKind.running;
  if (s.contains('ウォーキング') || s == 'ハイキング' || s == '登山') {
    return SportKind.walking;
  }
  return SportKind.strength;
}

String _when(DateTime start, int minutes) =>
    '${jpDate(start)} ${hm(start)} ・ $minutes 分';

List<RecentSport> sportRows(List<WorkoutRecord> records) => [
  for (final w in records)
    RecentSport(
      kind: _kind(w),
      title: w.sport,
      when: _when(w.start, w.minutes),
      kcal: w.kcal,
      auto: w.auto,
    ),
];

SportData sportData(AppModel m, List<RecentSport> recent) {
  final today = m.today;
  SportCycle? cycle;
  final store = m.cycle;
  if (m.female && store != null && store.hasData && !store.lock) {
    final c = store.info;
    cycle = SportCycle(
      label: '${phaseLabel(c, today)} ・ ${c.dayOn(today)} 日目',
      text: friendlyPhaseLine(c.phaseOn(today)),
    );
  }
  return SportData(
    date: jpDate(today),
    walkMinutes: walkPlan(m).totalMinutes,
    sportCount: allSports.length,
    recent: recent,
    cycle: cycle,
  );
}

/// 運動を記録's list: the picker's sports in the design's groups.
SportListData sportListData() {
  final cats = [
    for (final (name, sports) in sportGroups)
      SportCategory(name, sports.length, sports),
  ];
  return SportListData(
    frequent: frequentSports,
    total: allSports.length,
    categories: cats,
  );
}

/// メリハリウォーク: 3 minutes fast and 3 slow, 5 times. The heart-rate
/// targets would come from the fitness check, which needs a live heart
/// rate the ring does not give yet: these are the prototype's.
IwPlan walkPlan(AppModel m) =>
    IwPlan(fastTarget: 114, slowTarget: 90, watcher: m.watcher);

/// Live heart rate during a session: the prototype's curve on the demo
/// ring, nothing on a real one.
int? Function(Duration) liveHeartRate(AppModel m, {bool walk = false}) {
  if (!isDemo(m.ring)) return (_) => null;
  return (t) {
    final s = t.inSeconds;
    if (!walk) return 118 + (12 * math.sin(s / 40)).round();
    final fast = (s ~/ 180).isEven;
    final into = s % 180;
    final target = fast ? 116 : 86;
    final from = fast ? 88 : 114;
    return (from + (target - from) * math.min(1, into / 60)).round();
  };
}

String _range(DateTime start, int seconds) =>
    '${jpDate(start)} ${hm(start)} – ${hm(start.add(Duration(seconds: seconds)))}';

/// The result of a sport: just recorded ([saved] false when too short),
/// or opened again from 最近の運動.
SportDoneData sportDone(
  String sport,
  DateTime start,
  Duration took, {
  int? kcal,
  bool saved = true,
}) => SportDoneData(
  sport: sport,
  range: _range(start, took.inSeconds),
  minutes: took.inMinutes,
  kcal: kcal,
  heart: const [],
  saved: saved,
);

IwSummaryData walkSummary(
  AppModel m,
  DateTime start,
  Duration walked, {
  int? kcal,
}) {
  final plan = walkPlan(m);
  final full = walked >= plan.total;
  final f = m.female;
  return IwSummaryData(
    plan: plan,
    start: '${jpDate(start)} ${hm(start)}',
    line: full
        ? (f ? '最後まで歩けたね。' : '最後まで歩きました。')
        : (f ? '${walked.inMinutes} 分歩いたよ。' : '${walked.inMinutes} 分歩きました。'),
    minutes: walked.inMinutes,
    km: '—',
    kcal: kcal,
    heart: const [],
    phaseKcal: const [],
  );
}

RelaxResultData relaxResult(AppModel m, int minutes) => RelaxResultData(
  minutes: minutes,
  line: m.female ? 'ゆっくり呼吸できたね。' : 'ゆっくり呼吸できました。',
);
