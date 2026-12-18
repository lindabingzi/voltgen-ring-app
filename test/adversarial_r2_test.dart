import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voltgen_ring/ring/cycle.dart';
import 'package:voltgen_ring/ring/cycle_store.dart';
import 'package:voltgen_ring/ring/models.dart';
import 'package:voltgen_ring/ring/ring_device.dart';
import 'package:voltgen_ring/screens/cycle_screen.dart';
import 'package:voltgen_ring/sync_policy.dart';

class _Ring implements RingDevice {
  int syncs = 0;

  @override
  Stream<RingStatus> get status => const Stream.empty();

  @override
  Future<DailySummary> summaryFor(DateTime day) async => DailySummary(day: day);

  @override
  Future<void> sync() async => syncs++;
}

DateTime _day(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

/// A realistic history: cycles of 21–40 days, periods of 2–8 days, days
/// left out, spotting between periods, periods recorded only on their
/// last days, a period that is still going on.
List<DateTime> _history(math.Random r, DateTime from, DateTime today) {
  final out = <DateTime>[];
  var start = from;
  while (!start.isAfter(today)) {
    final cycle = 21 + r.nextInt(20);
    final period = 2 + r.nextInt(7);
    final skipFirst = r.nextInt(5) == 0 ? r.nextInt(period) : 0;
    for (var i = skipFirst; i < period; i++) {
      if (r.nextInt(6) == 0) continue; // a day she did not record
      out.add(_day(start, i));
    }
    if (r.nextInt(4) == 0) out.add(_day(start, 8 + r.nextInt(cycle - 8)));
    // Now and then a whole period is not recorded.
    start = _day(start, r.nextInt(8) == 0 ? cycle * 2 : cycle);
  }
  return out.where((d) => !d.isAfter(today)).toList();
}

void _invariants(CycleStore s, DateTime today, String why) {
  final starts = s.starts;
  expect(starts, isNotEmpty, reason: why);
  for (final d in starts) {
    expect(s.isRecorded(d), isTrue, reason: '$why start $d');
  }
  for (var i = 1; i < starts.length; i++) {
    expect(CycleInfo.daysBetween(starts[i - 1], starts[i]),
        greaterThanOrEqualTo(CycleEstimate.minGap),
        reason: why);
  }
  final info = s.info;
  expect(info.lastStart, starts.last, reason: why);
  expect(info.cycleLength, inInclusiveRange(21, 40), reason: why);
  expect(info.periodLength, inInclusiveRange(2, 10), reason: why);
  // The recorded day furthest on.
  var last = starts.last;
  for (var d = starts.last; !d.isAfter(today); d = _day(d, 1)) {
    if (s.isRecorded(d)) last = d;
  }
  for (var d = _day(starts.first, -40); !d.isAfter(last); d = _day(d, 1)) {
    expect(s.isExpected(d), isFalse, reason: '$why expected $d');
  }
  expect(s.isExpected(info.nextStart(today)), isTrue, reason: why);
  final day = info.dayOn(today);
  expect(day, CycleInfo.daysBetween(info.lastStart, today) + 1, reason: why);
  expect(day, greaterThanOrEqualTo(1), reason: why);
  final late = info.lateDays(today);
  expect(late > 0, day > info.cycleLength + 1, reason: why);
  expect(phaseLabel(info, today),
      late > 0 ? '予定日のあと' : info.phaseOn(today).label,
      reason: why);
  if (late > 0) {
    expect(phaseLine(info, today), '予定から $late 日たっています', reason: why);
  }
}

void main() {
  group('sync policy', () {
    test('a clock moved back does not hold the sync off', () async {
      var now = DateTime(2026, 12, 18, 9);
      final ring = _Ring();
      final p = SyncPolicy(ring, clock: Clock(() => now));
      p.saw(RingLink.connected);
      now = now.add(SyncPolicy.staleAfter);
      expect(await p.resumed(), isTrue);
      expect(ring.syncs, 1);
      // The phone's clock is set back a day; real time goes on.
      now = now.subtract(const Duration(days: 1));
      now = now.add(SyncPolicy.staleAfter * 2);
      expect(await p.resumed(), isTrue);
      expect(ring.syncs, 2);
      // From there on, counted from the new clock.
      now = now.add(const Duration(minutes: 1));
      expect(await p.resumed(), isFalse);
      expect(ring.syncs, 2);
    });
  });

  group('cycle store over many histories', () {
    test('starts, records, estimate and hero agree', () {
      final r = math.Random(7);
      for (var n = 0; n < 400; n++) {
        final today = DateTime(2027, 1 + r.nextInt(12), 1 + r.nextInt(28));
        final from = _day(today, -(30 + r.nextInt(300)));
        final days = _history(r, from, today);
        if (days.isEmpty) continue;
        final s = CycleStore(null, today: today);
        for (final d in [...days]..shuffle(r)) {
          s.toggle(d, today: today);
        }
        final why = 'history $n';
        _invariants(s, today, why);

        // Order does not matter.
        final t = CycleStore(null, today: today);
        for (final d in [...days]..sort()) {
          t.toggle(d, today: today);
        }
        expect(t.starts, s.starts, reason: why);

        // Saved and read back: the same page.
        final back = CycleStore(null, today: today)..restore(s.toJson());
        expect(back.starts, s.starts, reason: why);
        expect(back.info.cycleLength, s.info.cycleLength, reason: why);
        expect(back.info.periodLength, s.info.periodLength, reason: why);

        // A day removed and put back leaves nothing changed.
        final d = days[r.nextInt(days.length)];
        final before = s.starts;
        s.toggle(d, today: today);
        if (s.hasData && s.starts.isNotEmpty) _invariants(s, today, '$why -$d');
        s.toggle(d, today: today);
        expect(s.starts, before, reason: '$why ±$d');
      }
    });

    test('the day the period is due is not late; the day after is', () {
      final start = DateTime(2026, 12, 2);
      final s = CycleStore(CycleInfo(lastStart: start), today: start);
      final due = s.info.nextStart(start);
      expect(due, DateTime(2026, 12, 30));
      expect(s.info.lateDays(due), 0);
      expect(phaseLabel(s.info, due), '生理前');
      expect(nextLine(s.info, due, 0), '次の生理は 12月30日ごろ');
      expect(s.info.lateDays(_day(due, 1)), 1);
      expect(phaseLabel(s.info, _day(due, 1)), '予定日のあと');
    });
  });

  group('cycle page at midnight', () {
    testWidgets('the calendar follows today into the next month',
        (t) async {
      await t.binding.setSurfaceSize(const Size(390, 1600));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final opened = DateTime(2026, 12, 31, 23);
      final outer = clock;
      final from = outer.now();
      await withClock(
          Clock(() => opened.add(outer.now().difference(from))), () async {
        final s = CycleStore(CycleInfo(lastStart: DateTime(2026, 12, 20)),
            today: opened);
        await t.pumpWidget(
            MaterialApp(home: CycleScreen(store: s, today: opened)));
        await t.pumpAndSettle();
        expect(find.text('2026年12月'), findsOneWidget);
        await t.pump(const Duration(hours: 2));
        await t.pump();
        expect(find.text('2027年1月'), findsOneWidget);
        // Today is on the page, and recording it marks it there.
        await t.tap(find.text('今日、生理がきた'));
        await t.pump();
        expect(s.isRecorded(DateTime(2027, 1, 1)), isTrue);
        expect(find.byKey(const ValueKey('cycle-day-1-1')), findsOneWidget);
      });
    });

    testWidgets('a month she went to herself stays', (t) async {
      await t.binding.setSurfaceSize(const Size(390, 1600));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final opened = DateTime(2026, 12, 31, 23);
      final outer = clock;
      final from = outer.now();
      await withClock(
          Clock(() => opened.add(outer.now().difference(from))), () async {
        final s = CycleStore(CycleInfo(lastStart: DateTime(2026, 12, 20)),
            today: opened);
        await t.pumpWidget(
            MaterialApp(home: CycleScreen(store: s, today: opened)));
        await t.pumpAndSettle();
        await t.tap(find.byKey(const ValueKey('cycle-prev')));
        await t.pump();
        expect(find.text('2026年11月'), findsOneWidget);
        await t.pump(const Duration(hours: 2));
        await t.pump();
        expect(find.text('2026年11月'), findsOneWidget);
      });
    });
  });
}
