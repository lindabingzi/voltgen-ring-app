import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:voltgen_ring/ring/qc_ring_device.dart';
import 'package:voltgen_ring/ring/ring_store.dart';
import 'package:voltgen_ring/ring/sleep_codec.dart';
import 'package:voltgen_ring/ring/vitals_codec.dart';

final day = DateTime(2026, 12, 18);
final bed = DateTime(2026, 12, 17, 23, 40);

/// 288 five-minute slots, 0 (no reading) unless set.
List<int> grid(Map<int, int> at) {
  final v = List<int>.filled(288, 0);
  at.forEach((i, x) => v[i] = x);
  return v;
}

int slot(int hour, int minute) => (hour * 60 + minute) ~/ 5;

Map<String, Object?> androidStep(int timeIndex, int steps, {int d = 18}) => {
      'year': 2026,
      'month': 12,
      'day': d,
      'timeIndex': timeIndex,
      'steps': steps,
      'calorie': 0,
      'distance': 0,
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('steps: slots of the asked day win over a leftover slot before them',
      () {
    // The first row is a leftover of the 17th; the day asked for is the 18th.
    final s = decodeSteps(
        RingPlatform.android,
        [
          androidStep(95, 900, d: 17),
          androidStep(30, 400),
          androidStep(31, 240),
        ],
        day)!;
    expect(s.day, day);
    expect(s.steps, 640);
  });

  group('sync over the channel', () {
    const methods = MethodChannel('test/vitals_bugs');
    const events = EventChannel('test/vitals_bugs/events');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    late MockStreamHandlerEventSink sink;
    late RingStore store;
    late Future<Object?> Function(MethodCall call) answer;

    int s(DateTime t) => t.millisecondsSinceEpoch ~/ 1000;
    int idx(MethodCall c) =>
        c.arguments is Map ? (c.arguments as Map)['dayIndex'] as int : -1;
    const noHr = {'interval': 5, 'utc': 0, 'values': <int>[]};
    const noHrv = {'interval': 0, 'values': <int>[]};

    setUp(() async {
      messenger.setMockMethodCallHandler(methods, (call) => answer(call));
      messenger.setMockStreamHandler(
          events, MockStreamHandler.inline(onListen: (_, x) => sink = x));
      sqfliteFfiInit();
      store = await RingStore.open(
          factory: databaseFactoryFfiNoIsolate, path: inMemoryDatabasePath);
    });

    tearDown(() async {
      await store.close();
      messenger.setMockMethodCallHandler(methods, null);
      messenger.setMockStreamHandler(events, null);
    });

    Future<QcRingDevice> connected(
        {RingPlatform platform = RingPlatform.android}) async {
      final ring = QcRingDevice(
          store: store,
          platform: platform,
          commandTimeout: const Duration(milliseconds: 60),
          methods: methods,
          events: events);
      addTearDown(ring.dispose);
      await pumpEventQueue();
      sink.success({'type': 'link', 'link': 'connected', 'name': 'R1'});
      await pumpEventQueue();
      return ring;
    }

    test('slots of today later than now are not readings', () async {
      // 09:30. The ring's buffer still holds another day's values in the
      // slots that have not happened yet.
      answer = (call) async {
        switch (call.method) {
          case 'battery':
            return 64;
          case 'sleep':
          case 'steps':
            return <Object>[];
          case 'heartRate':
            return idx(call) == 0
                ? {
                    'interval': 5,
                    'utc': 0,
                    'values': grid({
                      for (var i = 0; i < 12; i++) slot(8, 0) + i: 60,
                      for (var i = 0; i < 12; i++) slot(20, 0) + i: 40,
                    }),
                  }
                : noHr;
          case 'hrv':
            return idx(call) == 0
                ? {
                    'interval': 30,
                    'values': grid({slot(1, 0): 40, slot(22, 0): 100}),
                  }
                : noHrv;
        }
        return null;
      };
      final ring = await connected();
      await withClock(Clock.fixed(DateTime(2026, 12, 18, 9, 30)), ring.sync);
      expect(ring.lastVitalsErrors, isEmpty);
      final today = await ring.summaryFor(day);
      expect(today.restingHeartRate, 60);
      expect(today.hrvMs, 40);
    });

    /// The night 23:40 to 06:40 has its lowest readings before midnight.
    Future<Object?> twoDays(MethodCall call, {required int todayIndex}) async {
      final i = idx(call);
      switch (call.method) {
        case 'battery':
          return 64;
        case 'sleep':
          return i == todayIndex
              ? [
                  {'start': s(bed), 'end': s(bed) + 7 * 3600, 'type': 2}
                ]
              : <Object>[];
        case 'steps':
          return <Object>[];
        case 'heartRate':
          if (i == todayIndex) {
            return {
              'interval': 5,
              'utc': 0,
              'values': grid(
                  {slot(2, 0): 54, slot(2, 5): 52, slot(2, 10): 53}),
            };
          }
          if (i == todayIndex + 1) {
            return {
              'interval': 5,
              'utc': 0,
              'values': grid(
                  {slot(23, 45): 48, slot(23, 50): 48, slot(23, 55): 48}),
            };
          }
          return noHr;
        case 'hrv':
          if (i == todayIndex) {
            return {
              'interval': 30,
              'values': grid({slot(1, 0): 40, slot(3, 0): 50}),
            };
          }
          if (i == todayIndex + 1) {
            return {
              'interval': 30,
              'values': grid({slot(23, 45): 30, slot(23, 50): 30}),
            };
          }
          return noHrv;
      }
      return null;
    }

    test('the oldest day on the ring keeps the value of its whole night',
        () async {
      final ring = await connected();
      answer = (c) => twoDays(c, todayIndex: 0);
      await withClock(Clock.fixed(DateTime(2026, 12, 18, 9, 30)), ring.sync);
      var d = await ring.summaryFor(day);
      expect(d.restingHeartRate, 48);
      expect(d.hrvMs, 38);

      // Six days on, the 18th is the last day asked for. The evening of
      // the 17th, where the night began, is not read any more.
      answer = (c) => twoDays(c, todayIndex: 6);
      await withClock(Clock.fixed(DateTime(2026, 12, 24, 9, 30)), ring.sync);
      expect(ring.lastVitalsErrors, isEmpty);
      d = await ring.summaryFor(day);
      expect(d.restingHeartRate, 48);
      expect(d.hrvMs, 38);
    });

    test('a failed read of the evening before keeps the stored night value',
        () async {
      final ring = await connected();
      answer = (c) => twoDays(c, todayIndex: 0);
      final now = Clock.fixed(DateTime(2026, 12, 18, 9, 30));
      await withClock(now, ring.sync);
      expect((await ring.summaryFor(day)).restingHeartRate, 48);

      answer = (c) {
        if ((c.method == 'heartRate' || c.method == 'hrv') && idx(c) == 1) {
          throw PlatformException(code: 'timeout');
        }
        return twoDays(c, todayIndex: 0);
      };
      await withClock(now, ring.sync);
      expect(ring.lastVitalsErrors.keys, containsAll(['heartRate', 'hrv']));
      final d = await ring.summaryFor(day);
      expect(d.restingHeartRate, 48);
      expect(d.hrvMs, 38);
    });

    test('a night cut off at the start is still used when nothing is stored',
        () async {
      final ring = await connected();
      answer = (c) => twoDays(c, todayIndex: 6);
      await withClock(Clock.fixed(DateTime(2026, 12, 24, 9, 30)), ring.sync);
      final d = await ring.summaryFor(day);
      expect(d.restingHeartRate, 53);
      expect(d.hrvMs, 45);
    });

    test('a link that comes back during a sync is synced again', () async {
      final hang = Completer<Object?>();
      var battery = 0;
      answer = (call) async {
        switch (call.method) {
          case 'battery':
            battery++;
            return 64;
          case 'sleep':
            return battery == 1 && idx(call) == 0 ? hang.future : <Object>[];
          case 'steps':
            return <Object>[];
          case 'heartRate':
            return noHr;
          case 'hrv':
            return noHrv;
        }
        return null;
      };
      final ring = QcRingDevice(
          store: store,
          platform: RingPlatform.android,
          commandTimeout: const Duration(seconds: 5),
          methods: methods,
          events: events);
      addTearDown(ring.dispose);
      final sub = ring.syncOnEachLink();
      addTearDown(sub.cancel);
      await pumpEventQueue();
      sink.success({'type': 'link', 'link': 'connected', 'name': 'R1'});
      await pumpEventQueue();
      expect(battery, 1);
      // The ring drops out and is back while the first read still waits.
      sink.success({'type': 'link', 'link': 'disconnected'});
      await pumpEventQueue();
      sink.success({'type': 'link', 'link': 'connected', 'name': 'R1'});
      await pumpEventQueue();
      hang.completeError(PlatformException(code: 'timeout'));
      await pumpEventQueue();
      await pumpEventQueue();
      expect(battery, 2);
      expect(await store.meta('last_sync'), isNotNull);
    });

    test('a day answered twice is counted once', () async {
      // iOS: two indexes come back with the same model date.
      final values = grid({for (var i = 0; i < 6; i++) slot(8, 0) + i: 60});
      answer = (call) async {
        switch (call.method) {
          case 'battery':
            return 64;
          case 'sleep':
          case 'steps':
            return <Object>[];
          case 'heartRate':
            return idx(call) <= 1
                ? {'date': '2026-12-18', 'interval': 300, 'values': values}
                : {'values': <int>[]};
          case 'hrv':
            return {'values': <int>[]};
        }
        return null;
      };
      final ring = await connected(platform: RingPlatform.ios);
      await withClock(Clock.fixed(DateTime(2026, 12, 18, 9, 30)), ring.sync);
      // Six readings are not the hour a day value needs.
      expect((await ring.summaryFor(day)).restingHeartRate, isNull);
    });
  });
}
