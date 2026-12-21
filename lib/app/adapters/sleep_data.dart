// Builds the sleep pages' data (Kiroku, KirokuWeek, KirokuMonth,
// KirokuLow) and the home page's night from what the ring recorded.
//
// The sleep pages name a night by the evening it starts (「12月11日(金)
// の夜」 is the night that ends on the 12th morning), as the prototype
// does. The ring gives a night under the day it ends: night [start] is
// `summaryFor(start + 1).night`.
import 'dart:math' as math;

import '../../data/days.dart';
import '../../ring/models.dart';
import '../../ui/screens/sh/kiroku_states.dart';
import '../../ui/screens/sleep_day.dart';
import '../../ui/widgets/sh_sleep.dart';
import '../../ui/widgets/sleep_cards.dart';
import '../../ui/widgets/sleep_flow.dart';

/// The night that starts on the evening of [start] (null when none).
SleepNight? nightOf(List<DailySummary> byWake, DateTime start) {
  final wake = addDays(start, 1);
  for (final d in byWake) {
    if (sameDay(d.day, wake)) return d.night;
  }
  return null;
}

/// 「12月11日(金) の夜」
String nightTitle(DateTime start) => '${jpDate(start)} の夜';

int _minuteOfDay(DateTime t) => t.hour * 60 + t.minute;

/// Bedtime as minutes after 18:00, so 23:50 and 0:10 sit together.
int _bedKey(DateTime t) => (_minuteOfDay(t) - 18 * 60) % 1440;

String _clockOfKey(int k) {
  final t = (k + 18 * 60) % 1440;
  return '${t ~/ 60}:${(t % 60).toString().padLeft(2, '0')}';
}

Stage _stage(SleepStage s) => switch (s) {
  SleepStage.awake => Stage.awake,
  SleepStage.rem => Stage.rem,
  SleepStage.light => Stage.light,
  SleepStage.deep => Stage.deep,
};

FlowStage _flow(SleepStage s) => switch (s) {
  SleepStage.awake => FlowStage.awake,
  SleepStage.rem => FlowStage.rem,
  SleepStage.light => FlowStage.light,
  SleepStage.deep => FlowStage.deep,
};

/// The home page's night chart: each segment as a share of the night.
List<FlowPart> flowParts(SleepNight n) {
  final span = n.spanMinutes == 0 ? 1 : n.spanMinutes;
  return [
    for (final s in n.segments)
      FlowPart(
        _flow(s.stage),
        s.startMin / span,
        (s.startMin + s.minutes) / span,
      ),
  ];
}

/// Percent of the night in deep, light, REM and awake (in that order),
/// summing to 100.
List<int> stageShares(SleepNight n) {
  final by = stageMinutes(n);
  final span = n.spanMinutes;
  if (span == 0) return const [0, 0, 0, 0];
  const order = [
    SleepStage.deep,
    SleepStage.light,
    SleepStage.rem,
    SleepStage.awake,
  ];
  final raw = [for (final s in order) by[s]! * 100 / span];
  final out = [for (final r in raw) r.floor()];
  // Largest remainders take what rounding left, so the bar is whole.
  var left = 100 - out.fold(0, (a, b) => a + b);
  final idx = [0, 1, 2, 3]
    ..sort((a, b) => (raw[b] - out[b]).compareTo(raw[a] - out[a]));
  for (final i in idx) {
    if (left <= 0) break;
    out[i]++;
    left--;
  }
  return out;
}

int _awakenings(SleepNight n) {
  final s = n.segments;
  var c = 0;
  for (var i = 1; i < s.length - 1; i++) {
    if (s[i].stage == SleepStage.awake) c++;
  }
  return c;
}

/// The usual night: averages of [before] (the nights before this one).
class _Usual {
  _Usual(List<SleepNight> before)
    : count = before.length,
      asleep = averageOf(before.map((n) => n.asleepMinutes)),
      deepShare = before.isEmpty
          ? null
          : (before.map((n) => stageShares(n)[0]).reduce((a, b) => a + b) /
                    before.length)
                .round(),
      bedKey = averageOf(before.map((n) => _bedKey(n.bedtime))),
      wakes = averageOf(before.map(_awakenings)),
      stage = {
        for (final s in SleepStage.values)
          s: averageOf(before.map((n) => stageMinutes(n)[s])),
      };
  final int count;
  final int? asleep, deepShare, bedKey, wakes;
  final Map<SleepStage, int?> stage;
  bool get known => count > 0;
}

String _signed(int m) => m >= 0 ? '+$m分' : '−${-m}分';

/// One night on the sleep tab (Kiroku). [before] are earlier nights for
/// 「いつもと比べて」 (up to 14).
NightData nightData(
  SleepNight n,
  DateTime start, {
  required List<SleepNight> before,
  bool female = false,
  ({String phase, String line})? cycle,
}) {
  final usual = _Usual(before);
  final shares = stageShares(n);
  final by = stageMinutes(n);
  final deep = shares[0];
  final String line;
  if (usual.deepShare == null) {
    line = female
        ? '深い眠りが全体の $deep%。'
        : '深い睡眠が全体の $deep%。${nightSentence(n.asleepMinutes)}';
  } else {
    final u = usual.deepShare!;
    final more = deep - u >= 2, less = u - deep >= 2;
    line = female
        ? '深い眠りが全体の $deep%。いつも ($u%) ${more
              ? 'より\n多くて、よく休めた夜だったね。'
              : less
              ? 'より\n少なめの夜だったね。'
              : 'と\n同じくらいの夜だったね。'}'
        : '深い睡眠が全体の $deep%。いつも ($u%) ${more
              ? 'より多く、よく休めた夜でした。'
              : less
              ? 'より少なめの夜でした。'
              : 'と同じくらいの夜でした。'}';
  }
  const order = [
    SleepStage.deep,
    SleepStage.light,
    SleepStage.rem,
    SleepStage.awake,
  ];
  final stats = <StageStat>[];
  for (final (i, s) in order.indexed) {
    final m = by[s]!;
    if (s == SleepStage.awake) {
      final c = _awakenings(n);
      stats.add(StageStat(_stage(s), shares[i], m, c <= 1 ? '$c 回だけ' : '$c 回'));
      continue;
    }
    final u = usual.stage[s];
    final diff = u == null ? 0 : m - u;
    stats.add(
      StageStat(
        _stage(s),
        shares[i],
        m,
        u == null || diff.abs() < 10 ? 'いつも通り' : 'いつもより ${_signed(diff)}',
        strong: u != null && diff.abs() >= 15,
      ),
    );
  }
  String usualOr(String Function() f) => usual.known ? f() : 'いつもは —';
  final compare = [
    CompareRow(
      '就寝時刻',
      usualOr(() => 'いつもは ${_clockOfKey(usual.bedKey!)} ごろ'),
      hm(n.bedtime),
    ),
    CompareRow(
      '睡眠時間',
      usualOr(() => 'いつもは ${hoursMinutesTight(usual.asleep!)}'),
      hoursMinutesTight(n.asleepMinutes),
    ),
    CompareRow(
      '夜中の目覚め',
      usualOr(() => 'いつもは ${usual.wakes}回'),
      '${_awakenings(n)}回',
    ),
  ];
  return NightData(
    title: nightTitle(start),
    bedMinute: _minuteOfDay(n.bedtime),
    total: n.spanMinutes,
    asleep: n.asleepMinutes,
    score: sleepScore(n),
    shares: shares,
    line: line,
    blocks: [
      for (final s in n.segments)
        StageBlock(_stage(s.stage), s.startMin, s.minutes),
    ],
    stats: stats,
    compare: compare,
    cycle: cycle,
  );
}

/// A short night (KirokuLow): the night and one tip for tonight.
SleepLowData lowData(
  SleepNight n,
  DateTime start, {
  required List<SleepNight> before,
  bool female = false,
  ({String phase, String line})? cycle,
}) {
  final night = nightData(
    n,
    start,
    before: before,
    female: female,
    cycle: cycle,
  );
  final usual = _Usual(before);
  // Tonight: half an hour before last night's bedtime, on the quarter.
  final key = _bedKey(n.bedtime) - 30;
  final target = (key ~/ 15) * 15;
  final late = usual.bedKey == null ? 0 : _bedKey(n.bedtime) - usual.bedKey!;
  final tipLine = late >= 30
      ? (female
            ? '寝た時刻が、いつもより ${late ~/ 60 > 0 ? '${late ~/ 60} 時間 ' : ''}${late % 60} 分遅かったよ。'
            : '寝た時刻が、いつもより ${late ~/ 60 > 0 ? '${late ~/ 60} 時間 ' : ''}${late % 60} 分遅かった夜です。')
      : (female ? '睡眠時間が、いつもより短めだったよ。' : '睡眠時間が、いつもより短めの夜でした。');
  return SleepLowData(
    night: night,
    tipTitle: '今夜は 30 分早く、${_clockOfKey(target)} までに布団へ',
    tipLine: tipLine,
    remindAt: _clockOfKey(target - 30),
    ticks: [for (var t = 120; t < n.spanMinutes; t += 120) t],
  );
}

/// The open name of a night: the page and the evening it starts.
String nightOpen(DateTime start, SleepNight n) =>
    '${sleepScore(n) < lowScore ? 'KirokuLow' : 'Kiroku'}@${isoDay(start)}';

String isoDay(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// The seven nights that start on [first] … [first]+6 (KirokuWeek).
/// [byWake] holds the summaries from [first]+1 to [first]+7, [earlier]
/// the seven before, for 「先週は」. [today] marks 今夜.
SleepWeekData weekData({
  required DateTime first,
  required DateTime today,
  required List<DailySummary> byWake,
  required List<DailySummary> earlier,
}) {
  final last = addDays(first, 6);
  final title = first.month == last.month
      ? '${first.month}月${first.day}日 – ${last.day}日'
      : '${first.month}月${first.day}日 – ${last.month}月${last.day}日';
  final nights = <WeekNight>[];
  final bedWake = <BedWake?>[];
  final slept = <(DateTime, SleepNight)>[];
  for (var i = 0; i < 7; i++) {
    final s = addDays(first, i);
    // Tonight's night has not happened yet, whatever a store returns.
    final n = s.isBefore(dayOf(today)) ? nightOf(byWake, s) : null;
    final head = '${s.month}月${s.day}日(${jpWeekday(s)})';
    if (n == null) {
      final tonight = !s.isBefore(dayOf(today));
      nights.add(
        WeekNight(
          weekday: jpWeekday(s),
          day: '${s.day}',
          label: tonight ? '$head 今夜' : '$head 記録なし',
          open: tonight ? null : 'KirokuNone@${isoDay(s)}',
        ),
      );
      bedWake.add(null);
      continue;
    }
    slept.add((s, n));
    final score = sleepScore(n);
    final sh = stageShares(n);
    nights.add(
      WeekNight(
        weekday: jpWeekday(s),
        day: '${s.day}',
        label: '$head ${hoursMinutesTight(n.asleepMinutes)}、スコア $score',
        minutes: n.asleepMinutes,
        score: score,
        shares: [sh[3], sh[2], sh[1], sh[0]],
        low: score < lowScore,
        open: nightOpen(s, n),
      ),
    );
    // Minutes after 22:00.
    bedWake.add(
      BedWake(
        (_minuteOfDay(n.bedtime) - 22 * 60) % 1440,
        (_minuteOfDay(n.wakeTime) - 22 * 60) % 1440,
      ),
    );
  }
  final keys = [for (final (_, n) in slept) _bedKey(n.bedtime)];
  final mean = keys.isEmpty ? 0 : keys.reduce((a, b) => a + b) / keys.length;
  final sd = keys.isEmpty
      ? 0
      : math
            .sqrt(
              keys.map((k) => (k - mean) * (k - mean)).reduce((a, b) => a + b) /
                  keys.length,
            )
            .round();
  // A night more than an hour off the others is marked.
  final odd = <int>{};
  for (var i = 0; i < 7; i++) {
    final b = bedWake[i];
    if (b == null) continue;
    final k = (b.bed + 22 * 60 - 18 * 60) % 1440;
    if ((k - mean).abs() > 60) odd.add(i);
  }
  for (final i in odd) {
    final b = bedWake[i]!;
    bedWake[i] = BedWake(b.bed, b.wake, odd: true);
  }
  final scores = [for (final (_, n) in slept) sleepScore(n)];
  final avgScore = averageOf(scores);
  final avgMin = averageOf(slept.map((e) => e.$2.asleepMinutes));
  final good = scores.where((s) => s >= 85).length;
  final lowNights = [
    for (final (s, n) in slept)
      if (sleepScore(n) < lowScore) s,
  ];
  final line = slept.isEmpty
      ? '記録がたまると表示されます'
      : '${slept.length} 日のうち $good 日が 85 点以上。'
            '${lowNights.length == 1 ? '${lowNights.first.day}日(${jpWeekday(lowNights.first)}) だけ、短めでした。' : ''}';
  String bedLine;
  final normal = [
    for (final (i, b) in bedWake.indexed)
      if (b != null && !odd.contains(i)) (b.bed + 22 * 60 - 18 * 60) % 1440,
  ]..sort();
  final range = normal.isEmpty
      ? ''
      : '${_clockOfKey(normal.first)}〜${_clockOfKey(normal.last)}';
  if (odd.length == 1) {
    final i = odd.first;
    final s = addDays(first, i);
    final n = nightOf(byWake, s)!;
    bedLine =
        '${s.day}日(${jpWeekday(s)}) は ${hm(n.bedtime)} に寝ました。'
        '${range.isEmpty ? '' : 'ほかの夜は $range です。'}';
  } else {
    bedLine = range.isEmpty ? '' : '寝た時刻は $range です。';
  }
  // Last week: the seven nights before.
  final prev = [
    for (var i = 0; i < 7; i++) ?nightOf(earlier, addDays(first, i - 7)),
  ];
  final prevAvg = averageOf(prev.map((n) => n.asleepMinutes));
  final prevScore = averageOf(prev.map(sleepScore));
  int? spread(List<SleepNight> ns) {
    if (ns.isEmpty) return null;
    final k = ns.map((n) => _bedKey(n.bedtime)).toList();
    final m = k.reduce((a, b) => a + b) / k.length;
    return math
        .sqrt(
          k.map((x) => (x - m) * (x - m)).reduce((a, b) => a + b) / k.length,
        )
        .round();
  }

  final prevSpread = spread(prev);
  return SleepWeekData(
    title: title,
    nightsSlept: slept.length,
    avgMinutes: avgMin,
    avgScore: avgScore,
    line: line,
    nights: nights,
    spread: 'ばらつき ±$sd分',
    bedWake: bedWake,
    bedLine: bedLine,
    compare: [
      CompareRow(
        '平均睡眠時間',
        prevAvg == null ? '先週は —' : '先週は ${hoursMinutesTight(prevAvg)}',
        avgMin == null ? '—' : hoursMinutesTight(avgMin),
      ),
      CompareRow(
        '平均スコア',
        prevScore == null ? '先週は —' : '先週は $prevScore',
        avgScore == null ? '—' : '$avgScore',
      ),
      CompareRow(
        '就寝時刻のばらつき',
        prevSpread == null ? '先週は —' : '先週は ±$prevSpread分',
        slept.isEmpty ? '—' : '±$sd分',
      ),
    ],
  );
}

/// The month of [month] up to [today] (KirokuMonth). [byWake] holds the
/// summaries from the 2nd of the month to the day after the last night.
SleepMonthData monthData({
  required DateTime month,
  required DateTime today,
  required List<DailySummary> byWake,
  required String watcher,
  bool female = false,
}) {
  final first = DateTime(month.year, month.month);
  final daysIn = DateTime(month.year, month.month + 1, 0).day;
  final lead = first.weekday % 7; // Sunday first
  final t = dayOf(today);
  final days = <MonthDay>[
    for (var i = 0; i < lead; i++) const MonthDay.blank(),
  ];
  final scores = <int>[];
  for (var d = 1; d <= daysIn; d++) {
    final s = DateTime(month.year, month.month, d);
    if (s.isAfter(t)) {
      days.add(MonthDay(MonthDayKind.future, day: d));
      continue;
    }
    final n = s.isBefore(t) ? nightOf(byWake, s) : null;
    if (n == null) {
      days.add(
        s == t
            ? MonthDay(MonthDayKind.tonight, day: d)
            : MonthDay(
                MonthDayKind.none,
                day: d,
                open: 'KirokuNone@${isoDay(s)}',
              ),
      );
      continue;
    }
    final score = sleepScore(n);
    scores.add(score);
    days.add(
      MonthDay(MonthDayKind.score, day: d, score: score, open: nightOpen(s, n)),
    );
  }
  final good = scores.where((s) => s >= 90).length;
  return SleepMonthData(
    title: '${month.year}年${month.month}月',
    month: month.month,
    avgScore: averageOf(scores),
    line: scores.isEmpty
        ? '記録がたまると表示されます'
        : female
        ? '$watcherが見守った ${scores.length} 日のうち、$good 日が 90 点以上だったよ。'
        : '$watcherが見守った ${scores.length} 日のうち、$good 日が 90 点以上でした。',
    days: days,
    watcher: watcher,
  );
}
