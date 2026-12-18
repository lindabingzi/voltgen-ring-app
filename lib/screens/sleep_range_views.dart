import 'package:material_ui/material_ui.dart';

import '../ring/models.dart';
import '../ring/ring_device.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import 'sleep_screen.dart' show stageMinutes;

String hoursMinutes(int m) => '${m ~/ 60} 時間 ${m % 60} 分';

Future<List<DailySummary>> loadDays(
  RingDevice ring,
  DateTime first,
  int count,
) => Future.wait([
  for (var i = 0; i < count; i++)
    ring.summaryFor(DateTime(first.year, first.month, first.day + i)),
]);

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
  final int minutes;

  @override
  Widget build(BuildContext context) {
    const unit = TextStyle(
      fontSize: 17,
      fontWeight: FontWeight.w500,
      color: Tk.grey3,
    );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Tk.rHero),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Tk.heroTop, Tk.ink],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Tk.grey3,
            ),
          ),
          const SizedBox(height: 8),
          Text.rich(
            TextSpan(
              style: const TextStyle(
                fontSize: 48,
                height: 52 / 48,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
              children: [
                TextSpan(text: '${minutes ~/ 60}'),
                const TextSpan(text: ' 時間 ', style: unit),
                TextSpan(text: (minutes % 60).toString().padLeft(2, '0')),
                const TextSpan(text: ' 分', style: unit),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Seven nights ending on [today], one stacked bar per night.
class SleepWeekView extends StatelessWidget {
  const SleepWeekView({super.key, required this.ring, required this.today});
  final RingDevice ring;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final first = DateTime(today.year, today.month, today.day - 6);
    return FutureBuilder<List<DailySummary>>(
      future: loadDays(ring, first, 7),
      builder: (context, snap) {
        final days = snap.data;
        if (days == null) return const SizedBox.shrink();
        final maxM = days
            .map((d) => d.night?.asleepMinutes ?? 0)
            .fold(1, (a, b) => a > b ? a : b);
        return Column(
          children: [
            _AvgHero('今週の平均', averageAsleep(days)),
            const SizedBox(height: 12),
            CardBox(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 18, 14, 14),
                child: SizedBox(
                  height: 190,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [for (final d in days) _NightBar(d, maxM)],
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
      (SleepStage.deep, Tk.hrv),
    ];
    final asleep = night?.asleepMinutes ?? 0;
    return Expanded(
      child: Semantics(
        label:
            '${day.day.month}月${day.day.day}日 '
            '${night == null ? '記録なし' : hoursMinutes(asleep)}',
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              night == null ? '' : (asleep / 60).toStringAsFixed(1),
              style: const TextStyle(fontSize: 11, color: Tk.grey1),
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
class SleepMonthView extends StatelessWidget {
  const SleepMonthView({super.key, required this.ring, required this.today});
  final RingDevice ring;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final first = DateTime(today.year, today.month, 1);
    return FutureBuilder<List<DailySummary>>(
      future: loadDays(ring, first, today.day),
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
              isToday: d == today.day,
            ),
        ];
        return Column(
          children: [
            _AvgHero('今月の平均', averageAsleep(days)),
            const SizedBox(height: 12),
            CardBox(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 14, 10, 10),
                child: Column(
                  children: [
                    Row(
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
                    ),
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
          ],
        );
      },
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell(this.d, this.day, {required this.isToday});
  final int d;
  final DailySummary? day;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final m = day?.night?.asleepMinutes;
    final good = m != null && m >= 420;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: m == null
                  ? null
                  : good
                  ? Tk.hrv
                  : Tk.sleepLight.withValues(alpha: .35),
              border: isToday ? Border.all(color: Tk.ink, width: 1.5) : null,
            ),
            child: Text(
              m == null ? '' : (m / 60).toStringAsFixed(0),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: good ? Colors.white : Tk.ink,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            '$d',
            style: TextStyle(
              fontSize: 10,
              color: day == null ? Tk.grey3 : Tk.grey1,
            ),
          ),
        ],
      ),
    );
  }
}
