import 'package:material_ui/material_ui.dart';

import '../ring/ring_device.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import '../widgets/nav.dart';
import 'sleep_range_views.dart';

/// Average sleep of the seven nights ending on [today], and of the seven
/// before them.
Future<(int, int)> weekAverages(RingDevice ring, DateTime today) async {
  DateTime d(int back) => DateTime(today.year, today.month, today.day - back);
  final now = await loadDays(ring, d(6), 7);
  final before = await loadDays(ring, d(13), 7);
  return (averageAsleep(now), averageAsleep(before));
}

/// One short line: how the last seven nights moved against the seven
/// before them. Not calendar weeks, so the line names no 先週.
String weekSentence(int thisWeek, int lastWeek) {
  if (thisWeek == 0 || lastWeek == 0) return '記録がたまると表示されます';
  final diff = thisWeek - lastWeek;
  if (diff.abs() < 5) return '睡眠はほぼ変わりません';
  return diff > 0 ? '睡眠が $diff 分伸びました' : '睡眠が ${-diff} 分短くなりました';
}

/// The single row on home that leads to the week.
class WeeklyRow extends StatefulWidget {
  const WeeklyRow({super.key, required this.ring, required this.today});
  final RingDevice ring;
  final DateTime today;

  @override
  State<WeeklyRow> createState() => _WeeklyRowState();
}

class _WeeklyRowState extends State<WeeklyRow> {
  late Future<(int, int)> _avg = weekAverages(widget.ring, widget.today);

  @override
  void didUpdateWidget(WeeklyRow old) {
    super.didUpdateWidget(old);
    if (old.ring != widget.ring ||
        !DateUtils.isSameDay(old.today, widget.today)) {
      _avg = weekAverages(widget.ring, widget.today);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => Navigator.of(context).push(
          pushRoute<void>(WeeklyScreen(ring: widget.ring, today: widget.today)),
        ),
        child: Container(
          constraints: const BoxConstraints(minHeight: 60),
          padding: const EdgeInsets.fromLTRB(18, 12, 12, 12),
          decoration: BoxDecoration(
            color: Tk.card,
            borderRadius: BorderRadius.circular(Tk.rCard),
          ),
          child: Row(
            children: [
              const Text(
                '今週のまとめ',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FutureBuilder<(int, int)>(
                  future: _avg,
                  builder: (_, snap) => Text(
                    snap.hasData
                        ? weekSentence(snap.data!.$1, snap.data!.$2)
                        : '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14, color: Tk.grey1),
                  ),
                ),
              ),
              const Chevron(),
            ],
          ),
        ),
      ),
    );
  }
}

class WeeklyScreen extends StatelessWidget {
  const WeeklyScreen({super.key, required this.ring, required this.today});
  final RingDevice ring;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            const Row(
              children: [
                BackCircle(),
                Expanded(
                  child: Center(
                    child: Text(
                      '今週のまとめ',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 36),
              ],
            ),
            const SizedBox(height: 16),
            SyncCount(
              ring: ring,
              builder: (_, synced) =>
                  SleepWeekView(ring: ring, today: today, synced: synced),
            ),
          ],
        ),
      ),
    );
  }
}
