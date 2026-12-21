// The sleep tab's adapters against the mock ring.
import 'package:flutter_test/flutter_test.dart';
import 'package:voltgen_ring/app/adapters/sleep_data.dart';
import 'package:voltgen_ring/data/days.dart';
import 'package:voltgen_ring/ring/ring_device.dart';
import 'package:voltgen_ring/ui/widgets/sh_sleep.dart';

void main() {
  final today = DateTime(2026, 12, 18);

  test('the night shows minutes asleep, as ホーム does', () async {
    final ring = MockRingDevice();
    final start = addDays(today, -1);
    final n = nightOf(await loadDays(ring, today, 1), start)!;
    expect(n.asleepMinutes, lessThan(n.spanMinutes));
    final d = nightData(n, start, before: const []);
    expect(d.asleep, n.asleepMinutes);
    expect(d.total, n.spanMinutes);
  });

  test('tonight is 今夜 even when a store returns a day for it', () async {
    final ring = MockRingDevice();
    final first = addDays(today, -6);
    final days = await loadDays(ring, addDays(first, -6), 14);
    // The mock answers for any day, the morning after tonight too.
    expect(nightOf(days, today), isNotNull);
    final w = weekData(first: first, today: today, byWake: days, earlier: days);
    expect(w.nights.last.label, endsWith('今夜'));
    expect(w.nights.last.score, isNull);
    final m = monthData(
      month: today,
      today: today,
      byWake: await loadDays(ring, DateTime(2026, 12, 2), 18),
      watcher: 'ルナ',
    );
    final cell = m.days.firstWhere((c) => c.day == 18);
    expect(cell.kind, MonthDayKind.tonight);
  });
}
