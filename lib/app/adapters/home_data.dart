// Builds the home page, 今週のまとめ, the detail pages and すべてのデータ
// from what the ring recorded (see DayMetrics: values a real ring has no
// source for are null and show —).
import 'dart:math' as math;

import '../../data/day_metrics.dart';
import '../../data/days.dart';
import '../../ring/cycle.dart';
import '../../ring/cycle_store.dart';
import '../../ring/models.dart';
import '../../ring/ring_device.dart';
import '../../theme/design_tokens.g.dart';
import '../../ui/screens/sh/all_data.dart';
import '../../ui/screens/sh/detail.dart';
import '../../ui/screens/sh/today_states.dart';
import '../../ui/screens/sh/weekly.dart';
import '../../ui/screens/today.dart';
import '../../ui/widgets/sh_home.dart';
import 'sleep_data.dart';

String? _n(int? v) => v?.toString();
String? _steps(int? v) => v == null ? null : commas(v);

/// Female copy for each phase of her cycle (FToday, FKiroku …).
String friendlyPhaseLine(CyclePhase p) => switch (p) {
  CyclePhase.period => '無理をせず、\nあたたかく過ごしてね。',
  CyclePhase.afterPeriod => '体が軽く感じやすいころ。\n好きなこと、やってみない？',
  CyclePhase.secondHalf => '少しずつ、\nゆっくりペースにね。',
  CyclePhase.beforePeriod => '眠りが浅くなりやすいころ。\n早めに休もうね。',
};

/// The cycle card on home, or null when there is nothing to show or she
/// asked to hide it (a locked page does not show on home either).
ShCycle? homeCycle(CycleStore? store, DateTime today) {
  if (store == null || !store.hasData || store.hideOnHome || store.lock) {
    return null;
  }
  final c = store.info;
  final next = c.nextStart(today);
  return ShCycle(
    day: c.dayOn(today),
    phase: phaseLabel(c, today),
    next: c.lateDays(today) > 0
        ? nextLine(c, today, 0)
        : '次は ${next.month}月${next.day}日ごろ',
    line: c.lateDays(today) > 0
        ? nextLine(c, today, 0)
        : friendlyPhaseLine(c.phaseOn(today)),
  );
}

/// The phase and a line for the cards that relate a page to her cycle.
({String phase, String line})? cycleNote(CycleStore? store, DateTime today) {
  if (store == null || !store.hasData || store.lock) return null;
  final c = store.info;
  return (
    phase: phaseLabel(c, today),
    line: c.lateDays(today) > 0
        ? nextLine(c, today, 0)
        : friendlyPhaseLine(c.phaseOn(today)),
  );
}

/// What home reads: today and the 13 days before (by the day a night
/// ends), and the 7 before those for the week line.
class HomeDays {
  const HomeDays(this.days, this.earlier);

  /// Oldest first; the last one is today.
  final List<DailySummary> days;
  final List<DailySummary> earlier;

  DailySummary get today => days.last;

  /// No night and no steps on any day: the ring has only just started.
  bool get first => days.every((d) => d.night == null && d.steps == null);

  String weekLine({bool female = false}) {
    final a = averageAsleep(days.sublist(days.length - 7));
    final b = averageAsleep(days.sublist(0, days.length - 7));
    final s = weekSentence(a, b);
    if (!female) return s;
    return s
        .replaceAll('睡眠が', '眠りが')
        .replaceAll('伸びました', 'のびたよ')
        .replaceAll('短くなりました', '短くなったよ')
        .replaceAll('ほぼ変わりません', 'ほぼ変わらないよ');
  }

  /// The latest recorded night before last night, for TodayNone.
  ({String duration, String when})? get lastNight {
    for (var i = days.length - 2; i >= 0; i--) {
      final n = days[i].night;
      if (n == null) continue;
      final start = addDays(days[i].day, -1);
      return (
        duration: hoursMinutesTight(n.asleepMinutes),
        when: '${start.month}/${start.day} の夜',
      );
    }
    return null;
  }

  /// Days since the ring last gave anything, at least 1.
  int get daysAway {
    for (var i = days.length - 1; i >= 0; i--) {
      final d = days[i];
      if (d.night != null || d.steps != null || d.restingHeartRate != null) {
        return math.max(1, days.length - 1 - i);
      }
    }
    return days.length;
  }
}

Future<HomeDays> loadHomeDays(RingDevice ring, DateTime today) async {
  final days = await loadDays(ring, addDays(today, -13), 14);
  return HomeDays(days, const []);
}

TodayData todayData({
  required DateTime today,
  required int battery,
  required String watcher,
  required HomeDays days,
  required bool female,
  ShCycle? cycle,
}) {
  final s = days.today;
  final n = s.night!;
  final m = n.asleepMinutes;
  return TodayData(
    date: jpDate(today),
    battery: battery,
    watcher: watcher,
    hours: m ~/ 60,
    minutes: m % 60,
    line: female
        ? (m >= 420
              ? 'ぐっすり眠れたね。'
              : m >= 360
              ? 'いつも通りの夜だったね。'
              : '少し短めの夜だったね。')
        : nightSentence(m),
    parts: flowParts(n),
    bedtime: hm(n.bedtime),
    wake: hm(n.wakeTime),
    restingHr: _n(s.restingHeartRate) ?? '—',
    hrv: _n(s.hrvMs) ?? '—',
    steps: _steps(s.steps) ?? '—',
    weekLine: days.weekLine(female: female),
    cycle: cycle,
  );
}

HomeStatusData statusData({
  required DateTime today,
  required int battery,
  required String watcher,
  required HomeDays? days,
  bool female = false,
  String? batterySince,
  ShCycle? cycle,
}) {
  final s = days?.today;
  final last = days?.lastNight;
  return HomeStatusData(
    date: jpDate(today),
    battery: battery,
    watcher: watcher,
    restingHr: _n(s?.restingHeartRate),
    hrv: _n(s?.hrvMs),
    steps: _steps(s?.steps),
    weekLine: days?.weekLine(female: female),
    lastNight: last?.duration,
    lastNightWhen: last?.when,
    daysAway: days?.daysAway,
    batterySince: batterySince,
    cycle: cycle,
  );
}

String _diff(int d, String unit) => d >= 0 ? '+$d$unit' : '−${-d}$unit';

int _bedKey(DateTime t) => (t.hour * 60 + t.minute - 18 * 60) % 1440;

String _clockKey(int k) {
  final t = (k + 18 * 60) % 1440;
  return '${t ~/ 60}:${(t % 60).toString().padLeft(2, '0')}';
}

int? _sd(List<int> xs) {
  if (xs.isEmpty) return null;
  final m = xs.reduce((a, b) => a + b) / xs.length;
  return math
      .sqrt(xs.map((x) => (x - m) * (x - m)).reduce((a, b) => a + b) / xs.length)
      .round();
}

/// 歩いた日と深い睡眠: minutes more deep sleep on days over 8,000 steps
/// (the night after), or null when there are not enough days to say.
int? stepsDeepGain(List<DayMetrics> days) {
  final hi = <int>[], lo = <int>[];
  for (var i = 0; i < days.length - 1; i++) {
    final st = days[i].steps, deep = days[i + 1].deepMin;
    if (st == null || deep == null) continue;
    (st >= 8000 ? hi : lo).add(deep);
  }
  if (hi.length < 2 || lo.length < 2) return null;
  return averageOf(hi)! - averageOf(lo)!;
}

/// 今週のまとめ: the seven days ending [today] against the seven before.
WeeklyData weeklyData({
  required DateTime today,
  required List<DayMetrics> days,
  required String watcher,
  required bool female,
  CycleStore? cycle,
}) {
  final week = days.sublist(days.length - 7);
  final prev = days.sublist(0, days.length - 7);
  final first = week.first.day;
  final range = first.month == today.month
      ? '${first.month}月${first.day}日〜${today.day}日'
      : '${first.month}月${first.day}日〜${today.month}月${today.day}日';
  final avg = averageOf(week.map((d) => d.sleepMin));
  final pAvg = averageOf(prev.map((d) => d.sleepMin));
  final beds = [
    for (final d in week)
      if (d.bedtime != null) _bedKey(d.bedtime!),
  ];
  final pBeds = [
    for (final d in prev)
      if (d.bedtime != null) _bedKey(d.bedtime!),
  ];
  final sd = _sd(beds), pSd = _sd(pBeds);
  final rhr = averageOf(week.map((d) => d.rhr));
  final pRhr = averageOf(prev.map((d) => d.rhr));
  final steps = averageOf(week.map((d) => d.steps));
  final pSteps = averageOf(prev.map((d) => d.steps));
  final kcal = averageOf(week.map((d) => d.kcal));
  final pKcal = averageOf(prev.map((d) => d.kcal));
  final sleepWord = female ? '眠り' : '睡眠';
  String headline;
  if (avg == null || pAvg == null) {
    headline = female ? '記録がたまると\n表示されるよ。' : '記録がたまると\n表示されます。';
  } else {
    final d = avg - pAvg;
    final steady = sd != null && pSd != null && sd + 5 < pSd;
    final lead = steady ? '寝る時刻がそろって、\n' : '';
    headline = d.abs() < 5
        ? '$lead$sleepWordはほぼ${female ? '変わらなかったよ。' : '変わりませんでした。'}'
        : '$lead$sleepWordが ${d.abs()} 分${d > 0 ? (female ? '伸びたよ。' : '伸びました。') : (female ? '短くなったよ。' : '短くなりました。')}';
  }
  // The shortest night, when it stands out.
  var line = '';
  final slept = [
    for (final d in week)
      if (d.sleepMin != null) d,
  ];
  if (slept.length >= 3 && avg != null) {
    final short = slept.reduce((a, b) => a.sleepMin! <= b.sleepMin! ? a : b);
    if (avg - short.sleepMin! >= 45) {
      final w = jpWeekday(addDays(short.day, -1));
      line = female ? '$w曜日だけ短めだったね。' : '$w曜日だけ短めでした。';
    }
  }
  if (line.isEmpty) {
    line = female ? 'いつものリズムで過ごせたね。' : 'いつものリズムで過ごせました。';
  }
  final gain = stepsDeepGain(days);
  final advice = gain != null && gain >= 5
      ? (female
            ? 'よく歩いた日ほど深く眠れたよ。\nひと駅分、歩いて帰ってみない？'
            : 'よく歩いた日ほど深く眠れていました。ひと駅分、歩いて帰ってみませんか。')
      : (female
            ? '寝る時刻をそろえると、\n眠りのリズムが整いやすいよ。'
            : '寝る時刻をそろえると、眠りのリズムが整いやすくなります。');
  final accent = female ? DFColors.cFF9A4F78 : DColors.cFF5B57E8;
  ({String phase, String line})? next;
  if (female && cycle != null && cycle.hasData && !cycle.lock) {
    final c = cycle.info;
    final now = c.phaseOn(today);
    for (var i = 1; i <= 7; i++) {
      final day = addDays(today, i);
      final p = c.phaseOn(day);
      if (p != now) {
        next = (
          phase: '${p.label}へ',
          line:
              '${jpWeekday(day)}曜日ごろから、${p.label}に入るよ。\n'
              '${friendlyPhaseLine(p).replaceAll('\n', '')}',
        );
        break;
      }
    }
  }
  return WeeklyData(
    range: range,
    headline: headline,
    line: line,
    figures: [
      WeekFigure(
        '平均睡眠',
        accent,
        avg == null ? '—' : hColonMm(avg),
        avg == null || pAvg == null ? '先週は —' : '先週より ${_diff(avg - pAvg, '分')}',
      ),
      WeekFigure(
        '就寝時刻',
        accent,
        beds.isEmpty ? '—' : _clockKey(averageOf(beds)!),
        sd == null ? 'ばらつき —' : 'ばらつき ±$sd分',
      ),
      WeekFigure(
        '安静時心拍数',
        DColors.cFFE5484D,
        rhr?.toString() ?? '—',
        rhr == null || pRhr == null ? '先週は —' : '先週より ${_diff(rhr - pRhr, '')}',
        unit: rhr == null ? '' : 'bpm',
      ),
      if (female)
        WeekFigure(
          '歩数',
          DFColors.cFFF2662F,
          steps == null ? '—' : commas(steps),
          steps == null || pSteps == null || pSteps == 0
              ? '先週は —'
              : '先週より ${_diff(((steps - pSteps) * 100 / pSteps).round(), '%')}',
          unit: steps == null ? '' : '歩',
        )
      else
        WeekFigure(
          '消費カロリー',
          DColors.cFFF2662F,
          kcal?.toString() ?? '—',
          kcal == null || pKcal == null || pKcal == 0
              ? '1 日平均'
              : '1 日平均 ・ 先週より ${_diff(((kcal - pKcal) * 100 / pKcal).round(), '%')}',
          unit: kcal == null ? '' : 'kcal',
          noteDark: true,
        ),
    ],
    watcher: watcher,
    advice: advice,
    nextWeek: next,
  );
}

/// Bar heights for a chart 140 high: the largest value is 120.
List<double> barHeights(Iterable<int?> values, {double top = 120}) {
  final v = [for (final x in values) x ?? 0];
  final max = v.fold(0, math.max);
  if (max == 0) return [for (final _ in v) 0];
  return [for (final x in v) x * top / max];
}

/// 安静時心拍数 detail. [period]: 0 日 (hour by hour, demo ring only),
/// 1 週, 2 月, 3 6か月 (day by day / week by week).
HeartDetailData heartData({
  required List<DayMetrics> days,
  required int period,
  required bool demo,
  required bool female,
  ({String phase, String line})? cycle,
}) {
  final today = days.last;
  final rhr = today.rhr;
  final List<int?> series = switch (period) {
    0 => demo && rhr != null ? hourlyHeartRate(rhr) : const [],
    1 => [for (final d in days.sublist(days.length - 7)) d.rhr],
    2 => [for (final d in days.sublist(days.length - 30)) d.rhr],
    _ => [
      for (var w = 25; w >= 0; w--)
        averageOf([
          for (var i = 0; i < 7; i++)
            if (days.length - 1 - w * 7 - i >= 0) days[days.length - 1 - w * 7 - i].rhr,
        ]),
    ],
  };
  final month = [
    for (final d in days.sublist(days.length - 30))
      if (d.rhr != null) d.rhr!,
  ];
  final lo = month.isEmpty ? null : month.reduce(math.min);
  final hi = month.isEmpty ? null : month.reduce(math.max);
  final inRange = rhr != null && lo != null && rhr >= lo && rhr <= hi!;
  return HeartDetailData(
    value: rhr?.toString() ?? '—',
    hourly: barHeights(series),
    status: rhr == null
        ? (female ? 'まだ記録がないよ' : 'まだ記録がありません')
        : inRange
        ? (female ? 'いつもの範囲だよ' : 'いつもの範囲です')
        : (female ? 'いつもと少し違うよ' : 'いつもと少し違います'),
    line: lo == null
        ? (female ? '記録がたまると表示されるよ。' : '記録がたまると表示されます。')
        : female
        ? '過去 30 日は $lo〜$hi bpm。低めで安定しているほど、体が休めているサインだよ。'
        : '過去 30 日は $lo〜$hi bpm。低めで安定しているほど、体が休めているサインです。',
    cycle: cycle,
  );
}

/// 歩数 detail: the seven days ending today ([period] 1 週 by default;
/// 0 日 shows hour by hour for the demo ring, 2 月 30 days).
StepsDetailData stepsData({
  required List<DayMetrics> days,
  required int period,
  required bool demo,
  required bool female,
}) {
  final shown = switch (period) {
    0 => days.sublist(days.length - 1),
    2 || 3 => days.sublist(days.length - 30),
    _ => days.sublist(days.length - 7),
  };
  final avg = averageOf(shown.map((d) => d.steps));
  final first = shown.first.day, last = shown.last.day;
  final List<int?> series = period == 0
      ? (demo && shown.last.steps != null
            ? hourlySteps(shown.last.steps!)
            : const [])
      : [for (final d in shown) d.steps];
  final gain = stepsDeepGain(days);
  final kcal = averageOf(shown.map((d) => d.kcal));
  final km = average(shown.map((d) => d.distanceKm));
  return StepsDetailData(
    caption: period == 0
        ? '${jpDate(last)} の歩数'
        : '1日の平均 ・ ${first.month}月${first.day}日〜${last.month == first.month ? '' : '${last.month}月'}${last.day}日',
    average: avg == null ? '—' : commas(avg),
    bars: barHeights(series, top: 138),
    days: period == 1 ? [for (final d in shown) jpWeekday(d.day)] : const [],
    insight: gain != null && gain >= 5
        ? (female
              ? '8,000 歩を超えた日は、\n深い眠りが平均 $gain 分長くなっていたよ。'
              : '8,000 歩を超えた日は、深い睡眠が平均 $gain 分長くなっています。')
        : (female ? '記録がたまると、歩いた日の眠りを比べられるよ。' : '記録がたまると、歩いた日の眠りを比べられます。'),
    insightNote: '過去 30 日のあなたの記録から',
    calories: kcal == null ? '—' : '$kcal kcal',
    distance: km == null ? '—' : '${km.toStringAsFixed(1)} km',
  );
}

/// すべてのデータ for one day. Values without a source show —.
AllDataValues allData(DayMetrics m, {CycleStore? cycle, DateTime? today}) {
  String v(Object? x) => x?.toString() ?? '—';
  final temp = m.tempDelta;
  final stress = m.stress;
  final c = cycle != null && cycle.hasData && !cycle.lock && today != null
      ? cycle.info
      : null;
  return AllDataValues(
    sleep: m.sleepMin == null ? '—' : hColonMm(m.sleepMin!),
    restingHr: v(m.rhr),
    hrv: v(m.hrv),
    spo2: v(m.spo2),
    skinTemp: temp == null
        ? '—'
        : '${temp >= 0 ? '+' : '−'}${temp.abs().toStringAsFixed(1)}',
    stress: stress == null
        ? '—'
        : stress < 40
        ? '低め'
        : stress < 60
        ? 'ふつう'
        : '高め',
    steps: m.steps == null ? '—' : commas(m.steps!),
    calories: v(m.kcal),
    distance: m.distanceKm?.toStringAsFixed(1) ?? '—',
    workouts: v(m.workouts),
    bloodPressure: m.bpSys == null ? '—' : '${m.bpSys}/${m.bpDia}',
    cycleDay: c == null ? null : '${c.dayOn(today!)}',
    cyclePhase: c == null ? null : phaseLabel(c, today!),
  );
}
