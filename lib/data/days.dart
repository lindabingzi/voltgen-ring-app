// Reading days from the ring and the small sums the pages show. Pure
// Dart: no widgets.
import '../ring/cycle.dart';
import '../ring/models.dart';
import '../ring/ring_device.dart';

/// 12月12日(土)
String jpDate(DateTime d) {
  const w = ['月', '火', '水', '木', '金', '土', '日'];
  return '${d.month}月${d.day}日(${w[d.weekday - 1]})';
}

/// 土
String jpWeekday(DateTime d) =>
    const ['月', '火', '水', '木', '金', '土', '日'][d.weekday - 1];

/// 6:52
String hm(DateTime t) => '${t.hour}:${t.minute.toString().padLeft(2, '0')}';

/// 6,840
String commas(int n) => n.toString().replaceAllMapped(
  RegExp(r'(\d)(?=(\d{3})+$)'),
  (m) => '${m[1]},',
);

/// 「6 時間 54 分」
String hoursMinutes(int m) => '${m ~/ 60} 時間 ${m % 60} 分';

/// 「7時間12分」 (no spaces, as the design's labels).
String hoursMinutesTight(int m) => '${m ~/ 60}時間${m % 60}分';

/// 7:02
String hColonMm(int m) => '${m ~/ 60}:${(m % 60).toString().padLeft(2, '0')}';

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

DateTime dayOf(DateTime t) => DateTime(t.year, t.month, t.day);

DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

Future<List<DailySummary>> loadDays(
  RingDevice ring,
  DateTime first,
  int count,
) => Future.wait([
  for (var i = 0; i < count; i++) dayOrEmpty(ring, addDays(first, i)),
]);

/// A day that cannot be read counts as a day without a record, so one
/// bad read does not blank a whole week.
Future<DailySummary> dayOrEmpty(RingDevice ring, DateTime day) async {
  try {
    return await ring.summaryFor(day);
  } catch (_) {
    return DailySummary(day: day);
  }
}

/// Null when no night in [days] has a record.
int? averageAsleepOrNull(Iterable<DailySummary> days) =>
    days.any((d) => d.night != null) ? averageAsleep(days) : null;

int averageAsleep(Iterable<DailySummary> days) {
  final n = [
    for (final d in days)
      if (d.night != null) d.night!.asleepMinutes,
  ];
  return n.isEmpty ? 0 : (n.reduce((a, b) => a + b) / n.length).round();
}

/// Average of the known values, or null.
int? averageOf(Iterable<int?> values) {
  final v = values.nonNulls.toList();
  return v.isEmpty ? null : (v.reduce((a, b) => a + b) / v.length).round();
}

/// Average sleep of the seven nights ending on [today], and of the seven
/// before them.
Future<(int, int)> weekAverages(RingDevice ring, DateTime today) async {
  final now = await loadDays(ring, addDays(today, -6), 7);
  final before = await loadDays(ring, addDays(today, -13), 7);
  return (averageAsleep(now), averageAsleep(before));
}

/// One short line: how the last seven nights moved against the seven
/// before them.
String weekSentence(int thisWeek, int lastWeek) {
  if (thisWeek == 0 || lastWeek == 0) return '記録がたまると表示されます';
  final diff = thisWeek - lastWeek;
  if (diff.abs() < 5) return '睡眠はほぼ変わりません';
  return diff > 0 ? '睡眠が $diff 分伸びました' : '睡眠が ${-diff} 分短くなりました';
}

Map<SleepStage, int> stageMinutes(SleepNight n) {
  final m = {for (final s in SleepStage.values) s: 0};
  for (final s in n.segments) {
    m[s.stage] = m[s.stage]! + s.minutes;
  }
  return m;
}

/// One sentence about the night. Compares against a 7-hour guide until
/// the personal baseline is available.
String nightSentence(int asleepMinutes) => asleepMinutes >= 420
    ? 'よく眠れた夜でした。'
    : asleepMinutes >= 360
    ? 'いつも通りの夜でした。'
    : '少し短めの夜でした。';

/// A 0–100 guide (目安) for one night: how long against 7–9 hours, how
/// much of it deep and REM, and how little awake. Not a ring value: the
/// ring has no score, so the app works it out from the stages.
int sleepScore(SleepNight n) {
  final by = stageMinutes(n);
  final asleep = n.asleepMinutes;
  final span = n.spanMinutes == 0 ? 1 : n.spanMinutes;
  final length = asleep >= 420
      ? 50.0
      : 50.0 * (asleep / 420).clamp(0.0, 1.0);
  final deep = 20.0 * (by[SleepStage.deep]! / span / .18).clamp(0.0, 1.0);
  final rem = 15.0 * (by[SleepStage.rem]! / span / .2).clamp(0.0, 1.0);
  final awake = 15.0 * (1 - (by[SleepStage.awake]! / span / .1)).clamp(0.0, 1.0);
  return (length + deep + rem + awake).round().clamp(0, 100);
}

/// A night counts as short below this score (KirokuLow).
const lowScore = 75;

/// Cycle copy shared by the pages that show her phase.
String phaseLabel(CycleInfo cycle, DateTime today) =>
    cycle.lateDays(today) > 0 ? '予定日のあと' : cycle.phaseOn(today).label;

String phaseLine(CycleInfo cycle, DateTime today) => cycle.lateDays(today) > 0
    ? nextLine(cycle, today, 0)
    : cycle.phaseOn(today).note;

String _md(DateTime d) => '${d.month}月${d.day}日';

/// One line about the next period: a day when her cycle is steady, a
/// span when it moves, and a plain count when it is late.
String nextLine(CycleInfo cycle, DateTime today, int spread) {
  final late = cycle.lateDays(today);
  if (late > 0) return '予定から $late 日たっています';
  final next = cycle.nextStart(today);
  if (spread < 2) return '次の生理は ${_md(next)}ごろ';
  final a = addDays(next, -spread);
  final b = addDays(next, spread);
  return '次の生理は ${_md(a)}〜${_md(b)}ごろ';
}
