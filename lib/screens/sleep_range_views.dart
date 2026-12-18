import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../ring/models.dart';
import '../ring/ring_device.dart';
import '../theme/look.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import 'sleep_screen.dart' show stageMinutes;

String hoursMinutes(int m) => '${m ~/ 60} 時間 ${m % 60} 分';

/// What a screen reader says for the week of bars: the longest night.
String weekChartLabel(List<DailySummary> days) {
  final rec = [
    for (final d in days)
      if (d.night != null) d,
  ];
  if (rec.isEmpty) return '睡眠時間のグラフ、記録なし';
  final best = rec.reduce(
    (a, b) => b.night!.asleepMinutes > a.night!.asleepMinutes ? b : a,
  );
  return '睡眠時間のグラフ、最長 ${hoursMinutes(best.night!.asleepMinutes)}';
}

/// What a screen reader says for the month: nights of 7 hours or more.
String monthChartLabel(List<DailySummary> days) {
  final good = days
      .where((d) => (d.night?.asleepMinutes ?? 0) >= 420)
      .length;
  return '睡眠のカレンダー、7 時間以上の夜 $good 日';
}

Future<List<DailySummary>> loadDays(
  RingDevice ring,
  DateTime first,
  int count,
) => Future.wait([
  for (var i = 0; i < count; i++)
    _dayOrEmpty(ring, DateTime(first.year, first.month, first.day + i)),
]);

/// A day that cannot be read counts as a day without a record, so one
/// bad read does not blank a whole week.
Future<DailySummary> _dayOrEmpty(RingDevice ring, DateTime day) async {
  try {
    return await ring.summaryFor(day);
  } catch (_) {
    return DailySummary(day: day);
  }
}

/// Counts the syncs that finish while a page is open, so the page reads
/// its days again and does not keep what it read before the sync.
class SyncCount extends StatefulWidget {
  const SyncCount({super.key, required this.ring, required this.builder});
  final RingDevice ring;
  final Widget Function(BuildContext context, int synced) builder;

  @override
  State<SyncCount> createState() => _SyncCountState();
}

class _SyncCountState extends State<SyncCount> {
  StreamSubscription<RingStatus>? _sub;
  RingLink? _last;
  int _synced = 0;

  void _listen() {
    _sub?.cancel();
    _last = null;
    _sub = widget.ring.status.listen((s) {
      final done = s.link == RingLink.connected &&
          _last != null &&
          _last != RingLink.connected;
      _last = s.link;
      if (done && mounted) setState(() => _synced++);
    }, onError: (Object _) {});
  }

  @override
  void initState() {
    super.initState();
    _listen();
  }

  @override
  void didUpdateWidget(SyncCount old) {
    super.didUpdateWidget(old);
    if (old.ring != widget.ring) _listen();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _synced);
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

class _AvgHero extends StatelessWidget {
  const _AvgHero(this.label, this.minutes);
  final String label;
  final int? minutes;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final m = minutes;
    final unit = TextStyle(
      fontSize: 17,
      fontWeight: FontWeight.w500,
      color: look.onHeroSub,
    );
    return Semantics(
      container: true,
      label: '$label ${m == null ? '記録なし' : hoursMinutes(m)}',
      excludeSemantics: true,
      child: Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(22, 22, 22, 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(look.heroRadius),
        gradient: look.hero,
        boxShadow: look.heroShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: look.onHeroSub,
            ),
          ),
          SizedBox(height: 8),
          Text.rich(
            TextSpan(
              style: TextStyle(
                fontSize: 48,
                height: 52 / 48,
                fontWeight: FontWeight.w600,
                color: look.onHero,
              ),
              children: [
                TextSpan(text: m == null ? '—' : '${m ~/ 60}'),
                TextSpan(text: ' 時間 ', style: unit),
                TextSpan(text: m == null ? '—' : '${m % 60}'),
                TextSpan(text: ' 分', style: unit),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }
}

/// Seven nights ending on [today], one stacked bar per night.
class SleepWeekView extends StatefulWidget {
  const SleepWeekView({
    super.key,
    required this.ring,
    required this.today,
    this.synced = 0,
  });
  final RingDevice ring;
  final DateTime today;

  /// Changes when a sync has finished: the days are read again.
  final int synced;

  @override
  State<SleepWeekView> createState() => _SleepWeekViewState();
}

class _SleepWeekViewState extends State<SleepWeekView> {
  RingDevice get ring => widget.ring;
  DateTime get today => widget.today;
  DateTime get first => DateTime(today.year, today.month, today.day - 6);

  // Read once, not on every rebuild.
  late Future<List<DailySummary>> _days = loadDays(ring, first, 7);

  @override
  void didUpdateWidget(SleepWeekView old) {
    super.didUpdateWidget(old);
    if (old.today != today || old.ring != ring || old.synced != widget.synced) {
      _days = loadDays(ring, first, 7);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<DailySummary>>(
      future: _days,
      builder: (context, snap) {
        final days = snap.data;
        if (days == null) return const SizedBox.shrink();
        final maxM = days
            .map((d) => d.night?.asleepMinutes ?? 0)
            .fold(1, (a, b) => a > b ? a : b);
        return Column(
          children: [
            _AvgHero('7日間の平均', averageAsleepOrNull(days)),
            const SizedBox(height: 12),
            Semantics(
              container: true,
              label: weekChartLabel(days),
              child: CardBox(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 18, 14, 14),
                child: SizedBox(
                  // Room for the two labels of a bar at any text size.
                  height: 150 + MediaQuery.textScalerOf(context).scale(40),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [for (final d in days) _NightBar(d, maxM)],
                  ),
                ),
              ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _NightBar extends StatelessWidget {
  const _NightBar(this.day, this.maxMinutes);
  final DailySummary day;
  final int maxMinutes;

  static const _w = ['月', '火', '水', '木', '金', '土', '日'];

  @override
  Widget build(BuildContext context) {
    final night = day.night;
    final by = night == null ? null : stageMinutes(night);
    const stack = [
      (SleepStage.rem, Tk.sleepRem),
      (SleepStage.light, Tk.sleepLight),
      (SleepStage.deep, Tk.sleepDeep),
    ];
    final asleep = night?.asleepMinutes ?? 0;
    return Expanded(
      // One node per night; the hours and weekday on screen are not
      // read again.
      child: Semantics(
        container: true,
        excludeSemantics: true,
        label:
            '${day.day.month}月${day.day.day}日 '
            '${night == null ? '記録なし' : hoursMinutes(asleep)}',
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                // Cut, not rounded: 6:59 is 6.9, under the 7 hours the
                // month counts.
                night == null ? '' : ((asleep ~/ 6) / 10).toStringAsFixed(1),
                style: const TextStyle(fontSize: 11, color: Tk.grey1),
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: 16,
              height: 130 * asleep / maxMinutes,
              child: by == null
                  ? null
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Column(
                        children: [
                          for (final (s, c) in stack)
                            if (by[s]! > 0)
                              Expanded(
                                flex: by[s]!,
                                child: ColoredBox(
                                  color: c,
                                  child: const SizedBox.expand(),
                                ),
                              ),
                        ],
                      ),
                    ),
            ),
            const SizedBox(height: 8),
            Text(
              _w[day.day.weekday - 1],
              style: const TextStyle(fontSize: 11, color: Tk.grey2),
            ),
          ],
        ),
      ),
    );
  }
}

/// Calendar of the month. A filled dot is a night of 7 hours or more.
class SleepMonthView extends StatefulWidget {
  const SleepMonthView({
    super.key,
    required this.ring,
    required this.today,
    this.synced = 0,
  });
  final RingDevice ring;
  final DateTime today;

  /// Changes when a sync has finished: the days are read again.
  final int synced;

  @override
  State<SleepMonthView> createState() => _SleepMonthViewState();
}

class _SleepMonthViewState extends State<SleepMonthView> {
  RingDevice get ring => widget.ring;
  DateTime get today => widget.today;
  DateTime get first => DateTime(today.year, today.month, 1);

  // Read once, not on every rebuild.
  late Future<List<DailySummary>> _days = loadDays(ring, first, today.day);

  @override
  void didUpdateWidget(SleepMonthView old) {
    super.didUpdateWidget(old);
    if (old.today != today || old.ring != ring || old.synced != widget.synced) {
      _days = loadDays(ring, first, today.day);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<DailySummary>>(
      future: _days,
      builder: (context, snap) {
        final days = snap.data;
        if (days == null) return const SizedBox.shrink();
        final lead = first.weekday % 7; // Sunday first
        final total = DateUtils.getDaysInMonth(today.year, today.month);
        final cells = <Widget>[
          for (var i = 0; i < lead; i++) const SizedBox.shrink(),
          for (var d = 1; d <= total; d++)
            _DayCell(
              d,
              d <= days.length ? days[d - 1] : null,
              month: today.month,
              isToday: d == today.day,
            ),
        ];
        return Column(
          children: [
            _AvgHero('今月の平均', averageAsleepOrNull(days)),
            const SizedBox(height: 12),
            Semantics(
              container: true,
              label: monthChartLabel(days),
              child: CardBox(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 14, 10, 10),
                child: Column(
                  children: [
                    // Each day says its own date: the weekday row is
                    // not read.
                    ExcludeSemantics(child: Row(
                      children: [
                        for (final w in const [
                          '日',
                          '月',
                          '火',
                          '水',
                          '木',
                          '金',
                          '土',
                        ])
                          Expanded(
                            child: Center(
                              child: Text(
                                w,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Tk.grey2,
                                ),
                              ),
                            ),
                          ),
                      ],
                    )),
                    const SizedBox(height: 6),
                    GridView.count(
                      crossAxisCount: 7,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      childAspectRatio: .86,
                      children: cells,
                    ),
                  ],
                ),
              ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell(
    this.d,
    this.day, {
    required this.month,
    required this.isToday,
  });
  final int d;
  final DailySummary? day;
  final int month;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final m = day?.night?.asleepMinutes;
    final good = m != null && m >= 420;
    // The circle grows with the text; the cell then shrinks to fit.
    final c = MediaQuery.textScalerOf(context).scale(26);
    // Date first, then the night; days still ahead are not read.
    if (day == null) return ExcludeSemantics(child: _body(m, good, c));
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: '$month月$d日${isToday ? '、今日' : ''}、'
          '${m == null ? '記録なし' : hoursMinutes(m)}',
      child: _body(m, good, c),
    );
  }

  Widget _body(int? m, bool good, double c) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: c,
            height: c,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: m == null
                  ? null
                  : good
                  ? Tk.sleepDeep
                  : Tk.sleepLight.withValues(alpha: .35),
              border: isToday ? Border.all(color: Tk.ink, width: 1.5) : null,
            ),
            child: Text(
              // Whole hours, so the number agrees with the 7-hour mark.
              m == null ? '' : '${m ~/ 60}',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                // Ink on the indigo fill: white reads at 4.2:1.
                color: Tk.ink,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            '$d',
            style: TextStyle(
              fontSize: 10,
              color: day == null ? Tk.grey2 : Tk.grey1,
            ),
          ),
        ],
      ),
    );
  }
}
