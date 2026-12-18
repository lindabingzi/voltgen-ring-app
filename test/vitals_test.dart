import 'dart:async';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:voltgen_ring/ring/models.dart';
import 'package:voltgen_ring/ring/qc_ring_device.dart';
import 'package:voltgen_ring/ring/ring_store.dart';
import 'package:voltgen_ring/ring/sleep_codec.dart';
import 'package:voltgen_ring/ring/vitals_codec.dart';

final day = DateTime(2026, 12, 18);
final bed = DateTime(2026, 12, 17, 23, 40);

/// 288 five-minute slots, 0 (no reading) unless set.
List<int> grid(Map<int, int> at, {int length = 288}) {
  final v = List<int>.filled(length, 0);
  at.forEach((i, x) => v[i] = x);
  return v;
}

/// Slot index of a time of day on the 5-minute grid.
int slot(int hour, int minute) => (hour * 60 + minute) ~/ 5;

Map<String, Object?> androidStep(int timeIndex, int steps,
        {int calorie = 0, int distance = 0, int d = 18}) =>
    {
      'year': 2026,
      'month': 12,
      'day': d,
      'timeIndex': timeIndex,
      'steps': steps,
      'calorie': calorie,
      'distance': distance,
    };

Map<String, Object?> iosStep(String date, int steps,
        {double calorie = 0, int distance = 0}) =>
    {'date': date, 'steps': steps, 'calorie': calorie, 'distance': distance};

SleepNight night({int hours = 7}) => SleepNight(
    bedtime: bed, segments: [SleepSegment(SleepStage.light, 0, hours * 60)]);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('steps', () {
    test('Android slots are summed, with calories and distance', () {
      final s = decodeSteps(RingPlatform.android, [
        androidStep(32, 420, calorie: 15200, distance: 290),
        androidStep(33, 0),
        androidStep(70, 1310, calorie: 51000, distance: 930),
      ], day)!;
      expect(s.day, day);
      expect(s.steps, 1730);
      expect(s.caloriesRaw, 66200);
      expect(s.distanceMeters, 1220);
    });

    test('iOS slots are summed, date read from happenDate', () {
      final s = decodeSteps(RingPlatform.ios, [
        iosStep('2026-12-18 08:00:00', 420, calorie: 15.2, distance: 290),
        iosStep('2026-12-18 17:30:00', 1310, calorie: 51, distance: 930),
      ], day)!;
      expect(s.day, day);
      expect(s.steps, 1730);
      expect(s.caloriesRaw, closeTo(66.2, 1e-9));
      expect(s.distanceMeters, 1220);
    });

    test('no slots is unknown, slots of zero are a real 0', () {
      for (final pf in RingPlatform.values) {
        expect(decodeSteps(pf, const [], day), isNull);
      }
      expect(
          decodeSteps(RingPlatform.android,
                  [androidStep(0, 0), androidStep(1, 0)], day)!
              .steps,
          0);
      expect(
          decodeSteps(
                  RingPlatform.ios, [iosStep('2026-12-18 00:00:00', 0)], day)!
              .steps,
          0);
    });

    test('the ring date wins next to the asked day, not far from it', () {
      // Read crossed midnight: index 0 was asked on the 18th, rows say 19th.
      final next = decodeSteps(
          RingPlatform.android, [androidStep(0, 12, d: 19)], day)!;
      expect(next.day, DateTime(2026, 12, 19));
      // A ring whose clock was never set.
      final unset = decodeSteps(RingPlatform.android, [
        {...androidStep(0, 50), 'year': 2000, 'month': 1, 'day': 1},
      ], day)!;
      expect(unset.day, day);
      expect(unset.steps, 50);
      final far =
          decodeSteps(RingPlatform.ios, [iosStep('2026-11-02 09:00:00', 7)], day)!;
      expect(far.day, day);
    });

    test('rows of another date, bad rows and negatives are left out', () {
      final s = decodeSteps(RingPlatform.android, [
        androidStep(10, 100),
        androidStep(11, 900, d: 17),
        androidStep(12, -5),
        {'year': 2026, 'month': 12, 'day': 18, 'steps': 'x'},
      ], day)!;
      expect(s.steps, 100);
      expect(decodeSteps(RingPlatform.ios, [iosStep('', 30)], day)!.steps, 30);
    });
  });

  group('heart rate', () {
    test('Android: minutes interval, zeros and filler dropped', () {
      final d = decodeHeartRate(
          RingPlatform.android,
          {
            'interval': 5,
            'utc': 1797606000,
            // The SDK buffer is 23 packets of 13 bytes.
            'values': grid({0: 58, 1: 0, 2: 255, 3: 12, 100: 72, 290: 80},
                length: 299),
          },
          day);
      expect(d.day, day);
      expect(d.samples.map((s) => (s.at, s.value)), [
        (DateTime(2026, 12, 18, 0, 0), 58),
        (DateTime(2026, 12, 18, 8, 20), 72),
      ]);
    });

    test('Android: a 30-minute ring and a missing interval', () {
      final d = decodeHeartRate(
          RingPlatform.android, {'interval': 30, 'values': [0, 61, 0, 64]}, day);
      expect(d.samples.map((s) => s.at.hour * 60 + s.at.minute), [30, 90]);
      final f = decodeHeartRate(
          RingPlatform.android, {'interval': 0, 'values': [0, 61]}, day);
      expect(f.samples.single.at, DateTime(2026, 12, 18, 0, 5));
    });

    test('iOS: seconds interval and the model date', () {
      final d = decodeHeartRate(
          RingPlatform.ios,
          {
            'date': '2026-12-17',
            'interval': 300,
            'values': grid({slot(23, 55): 55, slot(12, 0): 0}),
          },
          day);
      expect(d.day, DateTime(2026, 12, 17));
      expect(d.samples.single.at, DateTime(2026, 12, 17, 23, 55));
      expect(d.samples.single.value, 55);
    });

    test('empty answers give no samples', () {
      for (final pf in RingPlatform.values) {
        expect(decodeHeartRate(pf, null, day).samples, isEmpty);
        expect(decodeHeartRate(pf, {'values': <int>[]}, day).samples, isEmpty);
        expect(decodeHeartRate(pf, {'interval': 5, 'values': grid({})}, day).samples,
            isEmpty);
        expect(decodeHeartRate(pf, {'values': 'x'}, day).day, day);
      }
    });
  });

  group('hrv', () {
    test('Android grid is 5 minutes whatever the ring spacing', () {
      final d = decodeHrv(
          RingPlatform.android,
          {
            'interval': 30,
            'values': grid({0: 41, 6: 0, 12: 47, 18: 255}),
          },
          day);
      expect(d.samples.map((s) => (s.at, s.value)), [
        (DateTime(2026, 12, 18, 0, 0), 41),
        (DateTime(2026, 12, 18, 1, 0), 47),
      ]);
    });

    test('iOS day model', () {
      final d = decodeHrv(
          RingPlatform.ios,
          {
            'date': '2026-12-18',
            'start': 1797606000,
            'interval': 5,
            'deviceInterval': 30,
            'values': grid({slot(3, 30): 52}),
          },
          day);
      expect(d.day, day);
      expect(d.samples.single.at, DateTime(2026, 12, 18, 3, 30));
    });

    test('empty and unsupported answers give no samples', () {
      for (final pf in RingPlatform.values) {
        expect(decodeHrv(pf, null, day).samples, isEmpty);
        expect(decodeHrv(pf, {'interval': 0, 'values': <int>[]}, day).samples,
            isEmpty);
      }
    });
  });

  group('resting heart rate and HRV rules', () {
    List<VitalSample> at(Map<DateTime, int> m) =>
        [for (final e in m.entries) VitalSample(e.key, e.value)];

    test('night: lowest average of three readings in a row', () {
      final samples = at({
        // Before bed: not counted though lower.
        DateTime(2026, 12, 17, 22, 0): 40,
        DateTime(2026, 12, 17, 23, 45): 62,
        DateTime(2026, 12, 18, 0, 30): 58,
        DateTime(2026, 12, 18, 1, 0): 44, // one low blip
        DateTime(2026, 12, 18, 1, 30): 57,
        DateTime(2026, 12, 18, 3, 0): 52,
        DateTime(2026, 12, 18, 3, 30): 53,
        DateTime(2026, 12, 18, 4, 0): 54,
        DateTime(2026, 12, 18, 6, 0): 60,
        // After waking (06:40).
        DateTime(2026, 12, 18, 9, 0): 41,
      });
      // 57, 52, 53 -> 54; 44, 57, 52 -> 51; 58, 44, 57 -> 53.
      expect(restingHeartRate(samples, day: day, night: night()), 51);
    });

    test('no night: 10th percentile of the day, once there is an hour', () {
      final few = at({
        for (var i = 0; i < 11; i++) DateTime(2026, 12, 18, 10, i * 5): 70 + i,
      });
      expect(restingHeartRate(few, day: day), isNull);
      final many = at({
        for (var i = 0; i < 20; i++) DateTime(2026, 12, 18, 10, i * 5): 90 - i,
        DateTime(2026, 12, 17, 10): 35, // another day
      });
      // 20 readings 71..90: nearest rank ceil(2.0) = 2nd lowest.
      expect(restingHeartRate(many, day: day), 72);
    });

    test('night with too few readings falls back to the day', () {
      final samples = at({
        DateTime(2026, 12, 18, 2, 0): 50,
        for (var i = 0; i < 12; i++) DateTime(2026, 12, 18, 12, i * 5): 80,
      });
      // 13 readings: nearest rank ceil(1.3) = 2nd lowest.
      expect(restingHeartRate(samples, day: day, night: night()), 80);
      expect(restingHeartRate(const [], day: day, night: night()), isNull);
    });

    test('hrv: night average, else day average, else unknown', () {
      final samples = at({
        DateTime(2026, 12, 18, 1, 0): 40,
        DateTime(2026, 12, 18, 4, 0): 51,
        DateTime(2026, 12, 18, 15, 0): 20,
      });
      expect(hrvFor(samples, day: day, night: night()), 46);
      expect(hrvFor(samples, day: day), 37);
      expect(hrvFor(samples, day: DateTime(2026, 12, 19)), isNull);
      // A night with no reading in it.
      expect(
          hrvFor(at({DateTime(2026, 12, 18, 15, 0): 20}),
              day: day, night: night()),
          20);
    });
  });

  group('store', () {
    setUpAll(sqfliteFfiInit);

    test('day vitals: unknown stays null, null keeps what was stored',
        () async {
      final store = await RingStore.open(
          factory: databaseFactoryFfiNoIsolate, path: inMemoryDatabasePath);
      expect(await store.vitals(day), isNull);
      await store.putVitals(DayVitals(day: day));
      expect(await store.vitals(day), isNull);

      await store.putVitals(DayVitals(
          day: day, steps: 0, restingHeartRate: 55, caloriesRaw: 12.5));
      var v = (await store.vitals(DateTime(2026, 12, 18, 21, 30)))!;
      expect(v.day, day);
      expect(v.steps, 0);
      expect(v.restingHeartRate, 55);
      expect(v.hrvMs, isNull);
      expect(v.caloriesRaw, 12.5);
      expect(v.distanceMeters, isNull);

      // Later sync: more steps, HRV arrives, heart rate read failed.
      await store.putVitals(
          DayVitals(day: day, steps: 4200, hrvMs: 44, distanceMeters: 3000));
      v = (await store.vitals(day))!;
      expect(v.steps, 4200);
      expect(v.restingHeartRate, 55);
      expect(v.hrvMs, 44);
      expect(v.caloriesRaw, 12.5);
      expect(v.distanceMeters, 3000);
      expect(await store.vitals(DateTime(2026, 12, 17)), isNull);
      await store.close();
    });

    test('a v1 database is upgraded and keeps its nights', () async {
      final dir = await Directory.systemTemp.createTemp('ring_v1_');
      addTearDown(() => dir.delete(recursive: true));
      final path = p.join(dir.path, 'ring.db');
      // The schema as shipped in v1.
      final v1 = await databaseFactoryFfiNoIsolate.openDatabase(path,
          options: OpenDatabaseOptions(
              version: 1,
              onCreate: (db, _) async {
                await db.execute(RingStore.createSleepNightV1);
                await db.execute(RingStore.createMetaV1);
              }));
      await v1.insert('sleep_night', {
        'day': '2026-12-18',
        'bedtime': bed.millisecondsSinceEpoch,
        'segments': '[[2,0,40],[3,40,50]]',
        'synced_at': 1,
      });
      await v1.insert('meta', {'key': 'last_sync', 'value': 'x'});
      await v1.close();

      final store = await RingStore.open(
          factory: databaseFactoryFfiNoIsolate, path: path);
      final n = (await store.night(day))!;
      expect(n.bedtime, bed);
      expect(n.spanMinutes, 90);
      expect(await store.meta('last_sync'), 'x');
      expect(await store.vitals(day), isNull);
      await store.putVitals(DayVitals(day: day, steps: 10));
      expect((await store.vitals(day))!.steps, 10);
      await store.close();

      // Opening again does not upgrade twice.
      final again = await RingStore.open(
          factory: databaseFactoryFfiNoIsolate, path: path);
      expect((await again.vitals(day))!.steps, 10);
      expect(await again.nightCount(), 1);
      await again.close();
    });
  });

  group('sync over the channel', () {
    const methods = MethodChannel('test/vitals');
    const events = EventChannel('test/vitals/events');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final now = DateTime(2026, 12, 18, 9, 30);

    late List<MethodCall> calls;
    late MockStreamHandlerEventSink sink;
    late RingStore store;
    late Future<Object?> Function(MethodCall call) answer;

    int s(DateTime t) => t.millisecondsSinceEpoch ~/ 1000;
    int idx(MethodCall c) => (c.arguments as Map)['dayIndex'] as int;

    /// Android answers: two days of data, the rest empty.
    Future<Object?> android(MethodCall call) async {
      switch (call.method) {
        case 'battery':
          return 64;
        case 'sleep':
          return idx(call) == 0
              ? [
                  {'start': s(bed), 'end': s(bed) + 7 * 3600, 'type': 2}
                ]
              : <Object>[];
        case 'steps':
          return switch (idx(call)) {
            0 => [androidStep(30, 640, calorie: 23000, distance: 450)],
            1 => [
                androidStep(40, 3000, d: 17),
                androidStep(60, 2500, d: 17),
              ],
            _ => <Object>[],
          };
        case 'heartRate':
          return switch (idx(call)) {
            0 => {
                'interval': 5,
                'utc': 0,
                'values': grid({
                  slot(2, 0): 54,
                  slot(2, 5): 52,
                  slot(2, 10): 53,
                  slot(8, 0): 75,
                }),
              },
            1 => {
                'interval': 5,
                'utc': 0,
                'values': grid({slot(23, 50): 60}),
              },
            _ => {'interval': 5, 'utc': 0, 'values': <int>[]},
          };
        case 'hrv':
          return idx(call) == 0
              ? {
                  'interval': 30,
                  'values': grid({slot(1, 0): 40, slot(3, 0): 50}),
                }
              : {'interval': 0, 'values': <int>[]};
      }
      return null;
    }

    setUp(() async {
      calls = [];
      answer = android;
      messenger.setMockMethodCallHandler(methods, (call) {
        calls.add(call);
        return answer(call);
      });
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

    int count(String m) => calls.where((c) => c.method == m).length;

    test('steps, resting heart rate and HRV land in the summary', () async {
      final ring = await connected();
      await withClock(Clock.fixed(now), ring.sync);
      expect(ring.lastVitalsErrors, isEmpty);
      for (final m in ['steps', 'heartRate', 'hrv']) {
        expect(count(m), QcRingDevice.historyDays, reason: m);
      }
      // Vitals are asked after every sleep read, one at a time.
      final order = calls.map((c) => c.method).toList();
      expect(order.lastIndexOf('sleep'), lessThan(order.indexOf('steps')));
      expect(order.lastIndexOf('steps'), lessThan(order.indexOf('heartRate')));
      expect(order.lastIndexOf('heartRate'), lessThan(order.indexOf('hrv')));

      final today = await ring.summaryFor(day);
      expect(today.night, isNotNull);
      expect(today.steps, 640);
      // Night 23:40 to 06:40: 60 (the evening before), 54, 52, 53.
      expect(today.restingHeartRate, 53);
      expect(today.hrvMs, 45);
      final stored = (await store.vitals(day))!;
      expect(stored.caloriesRaw, 23000);
      expect(stored.distanceMeters, 450);

      // Yesterday: steps only; one heart-rate reading is not enough.
      final y = await ring.summaryFor(DateTime(2026, 12, 17));
      expect(y.steps, 5500);
      expect(y.restingHeartRate, isNull);
      expect(y.hrvMs, isNull);

      // A day the ring gave nothing for.
      final old = await ring.summaryFor(DateTime(2026, 12, 14));
      expect(old.steps, isNull);
      expect(old.restingHeartRate, isNull);
      expect(old.hrvMs, isNull);
      expect(await store.vitals(DateTime(2026, 12, 14)), isNull);
      expect((await ring.status.first).link, RingLink.connected);
    });

    test('iOS payloads give the same summary', () async {
      answer = (call) async {
        switch (call.method) {
          case 'sleep':
            return idx(call) == 0
                ? [
                    {'start': s(bed), 'end': s(bed) + 7 * 3600, 'type': 2}
                  ]
                : <Object>[];
          case 'steps':
            return idx(call) == 0
                ? [iosStep('2026-12-18 07:30:00', 640, calorie: 23, distance: 450)]
                : <Object>[];
          case 'heartRate':
            return idx(call) == 0
                ? {
                    'date': '2026-12-18',
                    'interval': 300,
                    'values': grid({
                      slot(2, 0): 54,
                      slot(2, 5): 52,
                      slot(2, 10): 53,
                    }),
                  }
                : {'values': <int>[]};
          case 'hrv':
            return idx(call) == 0
                ? {
                    'date': '2026-12-18',
                    'start': 0,
                    'interval': 5,
                    'deviceInterval': 30,
                    'values': grid({slot(1, 0): 40, slot(3, 0): 50}),
                  }
                : {'values': <int>[]};
        }
        return android(call);
      };
      final ring = await connected(platform: RingPlatform.ios);
      await withClock(Clock.fixed(now), ring.sync);
      expect(ring.lastVitalsErrors, isEmpty);
      final today = await ring.summaryFor(day);
      expect(today.steps, 640);
      expect(today.restingHeartRate, 53);
      expect(today.hrvMs, 45);
    });

    test('one metric failing keeps sleep and the other metrics', () async {
      answer = (call) async {
        if (call.method == 'heartRate') {
          throw PlatformException(code: 'heart_rate_-1', message: 'failed');
        }
        return android(call);
      };
      final ring = await connected();
      await withClock(Clock.fixed(now), ring.sync);
      expect(ring.lastVitalsErrors.keys, ['heartRate']);
      // Not asked again for the other days.
      expect(count('heartRate'), 1);
      expect(count('hrv'), QcRingDevice.historyDays);
      final today = await ring.summaryFor(day);
      expect(today.night, isNotNull);
      expect(today.steps, 640);
      expect(today.restingHeartRate, isNull);
      expect(today.hrvMs, 45);
      expect(await store.meta('last_sync'), isNotNull);
    });

    test('a metric that never answers times out once, the rest go on',
        () async {
      answer = (call) => call.method == 'steps' && idx(call) == 1
          ? Completer<Object?>().future
          : android(call);
      final ring = await connected();
      await withClock(Clock.fixed(now), ring.sync);
      expect(ring.lastVitalsErrors['steps'], isA<TimeoutException>());
      expect(count('steps'), 2);
      final today = await ring.summaryFor(day);
      // Day 0 was read before the timeout.
      expect(today.steps, 640);
      expect(today.restingHeartRate, 53);
      expect((await ring.summaryFor(DateTime(2026, 12, 17))).steps, isNull);
      expect((await ring.status.first).link, RingLink.connected);
    });

    test('a failed read later does not erase what an earlier sync stored',
        () async {
      final ring = await connected();
      await withClock(Clock.fixed(now), ring.sync);
      answer = (call) async {
        if (call.method == 'hrv' || call.method == 'steps') {
          throw PlatformException(code: 'x');
        }
        if (call.method == 'heartRate') return {'interval': 5, 'values': <int>[]};
        return android(call);
      };
      await withClock(Clock.fixed(now), ring.sync);
      expect(ring.lastVitalsErrors.keys, containsAll(['steps', 'hrv']));
      final today = await ring.summaryFor(day);
      expect(today.steps, 640);
      expect(today.restingHeartRate, 53);
      expect(today.hrvMs, 45);
    });

    test('a bridge without the new methods still syncs sleep', () async {
      answer = (call) async => switch (call.method) {
            'steps' || 'heartRate' || 'hrv' => null,
            _ => await android(call),
          };
      final ring = await connected();
      await withClock(Clock.fixed(now), ring.sync);
      expect(ring.lastVitalsErrors, isEmpty);
      final today = await ring.summaryFor(day);
      expect(today.night, isNotNull);
      expect(today.steps, isNull);
      expect(today.restingHeartRate, isNull);
    });

    test('a sleep failure still fails the sync before any vitals', () async {
      answer = (call) async {
        if (call.method == 'sleep') throw PlatformException(code: 'sleep');
        return android(call);
      };
      final ring = await connected();
      await expectLater(withClock(Clock.fixed(now), ring.sync),
          throwsA(isA<PlatformException>()));
      expect(count('steps'), 0);
    });
  });
}
