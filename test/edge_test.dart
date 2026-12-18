import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voltgen_ring/main.dart';
import 'package:voltgen_ring/ring/cycle.dart';
import 'package:voltgen_ring/ring/models.dart';
import 'package:voltgen_ring/ring/ring_device.dart';
import 'package:voltgen_ring/ring/sleep_codec.dart';
import 'package:voltgen_ring/widgets/nav.dart';

/// A ring whose answers the test decides.
class EdgeRing implements RingDevice {
  EdgeRing({this.night, this.fail = false, this.status0, this.stats = false});
  final SleepNight? Function(DateTime day)? night;
  final bool fail;
  final bool stats;
  final RingStatus? status0;

  @override
  Stream<RingStatus> get status => Stream.value(status0 ??
      const RingStatus(link: RingLink.connected, batteryPercent: 78, name: 'ルナ'));
  @override
  Future<void> sync() async {
    if (fail) throw StateError('ring not connected');
  }

  @override
  Future<DailySummary> summaryFor(DateTime day) async {
    if (fail) throw StateError('db closed');
    return DailySummary(
        day: day,
        night: night?.call(day),
        restingHeartRate: stats ? 58 : null,
        hrvMs: stats ? 42 : null,
        steps: stats ? 123456 : null);
  }
}

SleepNight nightOf(DateTime day, List<List<int>> segs, {int bedHour = 23}) {
  var at = 0;
  final out = <SleepSegment>[];
  for (final s in segs) {
    out.add(SleepSegment(SleepStage.values[s[0]], at, s[1]));
    at += s[1];
  }
  return SleepNight(
      bedtime: DateTime(day.year, day.month, day.day - 1, bedHour, 40),
      segments: out);
}

Future<void> tour(WidgetTester t, {bool cycle = false}) async {
  for (final tab in ['睡眠', '運動＆休息', 'マイページ', 'ホーム']) {
    await t.tap(find.text(tab).last);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull, reason: 'tab $tab');
    if (tab == '睡眠') {
      for (final k in ['range-week', 'range-month', 'range-day']) {
        await t.tap(find.byKey(ValueKey(k)));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull, reason: k);
      }
    }
  }
}

void main() {
  final nights = <String, SleepNight? Function(DateTime)>{
    'none': (_) => null,
    'one minute': (d) => nightOf(d, [
          [2, 1]
        ]),
    'awake only': (d) => nightOf(d, [
          [0, 40]
        ]),
    'single deep block': (d) => nightOf(d, [
          [3, 300]
        ]),
    'fourteen hours': (d) => nightOf(d, [
          [2, 300],
          [3, 200],
          [1, 200],
          [2, 140]
        ]),
    'nap in the afternoon': (d) => nightOf(d, [
          [2, 20],
          [3, 15]
        ], bedHour: 38),
    'many tiny pieces': (d) => nightOf(d, [
          for (var i = 0; i < 240; i++) [i % 4, 2]
        ]),
    'some days missing': (d) => d.day.isEven
        ? null
        : nightOf(d, [
            [2, 200],
            [3, 100]
          ]),
  };
  final days = [
    DateTime(2026, 12, 31),
    DateTime(2027, 1, 1),
    DateTime(2028, 2, 29),
    DateTime(2027, 3, 1),
    DateTime(2026, 12, 6),
  ];

  for (final n in nights.entries) {
    for (final stats in [false, true]) {
      testWidgets('night: ${n.key}, stats $stats', (t) async {
        await t.pumpWidget(VoltgenApp(
            ring: EdgeRing(night: n.value, stats: stats),
            now: DateTime(2026, 12, 12)));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        await tour(t);
      });
    }
  }

  for (final d in days) {
    testWidgets('date: $d', (t) async {
      await t.pumpWidget(VoltgenApp(
          ring: MockRingDevice(),
          now: d,
          cycle: CycleInfo(
              lastStart: DateTime(d.year, d.month, d.day - 27),
              cycleLength: 28)));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await tour(t);
      await t.ensureVisible(find.byKey(const ValueKey('cycle-card')));
      await t.tap(find.byKey(const ValueKey('cycle-card')));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      for (final k in ['cycle-next', 'cycle-next', 'cycle-prev', 'cycle-prev', 'cycle-prev']) {
        await t.ensureVisible(find.byKey(ValueKey(k)));
        await t.tap(find.byKey(ValueKey(k)));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      }
    });
  }

  testWidgets('the store failing does not leave a blank or red screen',
      (t) async {
    await t.pumpWidget(
        VoltgenApp(ring: EdgeRing(fail: true), now: DateTime(2026, 12, 12)));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.text('12月12日(土)'), findsOneWidget);
    await tour(t);
  });

  for (final s in const [
    RingStatus(link: RingLink.connected),
    RingStatus(link: RingLink.connected, batteryPercent: 0, name: ''),
    RingStatus(
        link: RingLink.connected,
        batteryPercent: 100,
        name: 'とてもながいなまえのリングですよ'),
    RingStatus(link: RingLink.connecting, name: 'ルナ'),
    RingStatus(link: RingLink.disconnected),
  ]) {
    testWidgets('status: ${s.link.name} ${s.batteryPercent} "${s.name}"',
        (t) async {
      for (final w in [320.0, 390.0]) {
        await t.binding.setSurfaceSize(Size(w, 700));
        await t.pumpWidget(VoltgenApp(
            key: UniqueKey(),
            ring: EdgeRing(status0: s, stats: true, night: nights['single deep block']),
            now: DateTime(2026, 12, 12)));
        if (s.link == RingLink.connecting) {
          // The waiting mark never settles.
          await t.pump(const Duration(seconds: 1));
          expect(t.takeException(), isNull, reason: 'home $w');
          continue;
        }
        await t.pumpAndSettle();
        expect(t.takeException(), isNull, reason: 'home $w');
        await tour(t);
      }
      await t.binding.setSurfaceSize(null);
    });
  }

  testWidgets('a week with no record says so instead of 0 時間', (t) async {
    for (final ring in [EdgeRing(), EdgeRing(fail: true)]) {
      await t.pumpWidget(VoltgenApp(
          key: UniqueKey(), ring: ring, now: DateTime(2026, 12, 12)));
      await t.pumpAndSettle();
      await t.tap(find.text('睡眠').last);
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('range-week')));
      await t.pumpAndSettle();
      expect(find.textContaining('7日間の平均'), findsOneWidget);
      expect(find.textContaining('— 時間 — 分', findRichText: true),
          findsOneWidget);
    }
  });

  testWidgets('a quick second tap does not open a page twice', (t) async {
    await t.pumpWidget(
        VoltgenApp(ring: MockRingDevice(), now: DateTime(2026, 12, 12)));
    await t.pumpAndSettle();
    final row = find.text('今週のまとめ');
    await t.ensureVisible(row);
    await t.pumpAndSettle();
    await t.tap(row);
    await t.pump(const Duration(milliseconds: 60));
    await t.tap(row, warnIfMissed: false);
    await t.pumpAndSettle();
    await t.tap(find.byType(BackCircle).last);
    await t.pumpAndSettle();
    // One back is enough to be home again.
    expect(find.byType(BackCircle), findsNothing);
    expect(row, findsOneWidget);
  });

  test('codec: the night wins over a nap, and a few minutes is no night', () {
    int at(int h, int m) =>
        DateTime(2026, 12, 12, h, m).millisecondsSinceEpoch ~/ 1000;
    // Android codes: 1 deep, 2 light, 3 awake.
    final night = decodeNight(RingPlatform.android, [
      RawSleepSegment(at(14, 0), at(14, 40), 2), // nap
      RawSleepSegment(at(0, 10), at(3, 0), 2),
      RawSleepSegment(at(3, 0), at(4, 0), 1),
      RawSleepSegment(at(4, 0), at(4, 20), 3),
      RawSleepSegment(at(4, 20), at(6, 50), 2),
    ])!;
    expect(night.bedtime, DateTime(2026, 12, 12, 0, 10));
    expect(night.wakeTime, DateTime(2026, 12, 12, 6, 50));
    expect(night.asleepMinutes, 380);

    expect(
        decodeNight(RingPlatform.android,
            [RawSleepSegment(at(1, 0), at(1, 12), 2)]),
        isNull);
    expect(
        decodeNight(RingPlatform.android,
            [RawSleepSegment(at(1, 0), at(3, 0), 3)]),
        isNull);
  });
}
