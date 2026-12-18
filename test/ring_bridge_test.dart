import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:voltgen_ring/ring/models.dart';
import 'package:voltgen_ring/ring/qc_ring_device.dart';
import 'package:voltgen_ring/ring/ring_store.dart';
import 'package:voltgen_ring/ring/sleep_codec.dart';

int _s(DateTime t) => t.millisecondsSinceEpoch ~/ 1000;

Map<String, int> _seg(DateTime a, int minutes, int code) => {
      'start': _s(a),
      'end': _s(a.add(Duration(minutes: minutes))),
      'type': code,
    };

Future<RingStore> _memStore() {
  sqfliteFfiInit();
  return RingStore.open(
      factory: databaseFactoryFfiNoIsolate, path: inMemoryDatabasePath);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final bed = DateTime(2026, 12, 17, 23, 40);

  group('sleep codec', () {
    test('Android and iOS stage codes map to the same stages', () {
      expect(stageFor(RingPlatform.android, 1), SleepStage.deep);
      expect(stageFor(RingPlatform.android, 3), SleepStage.awake);
      expect(stageFor(RingPlatform.android, 5), isNull);
      expect(stageFor(RingPlatform.ios, 1), SleepStage.awake);
      expect(stageFor(RingPlatform.ios, 3), SleepStage.deep);
      expect(stageFor(RingPlatform.ios, 5), isNull);
      for (final p in RingPlatform.values) {
        expect(stageFor(p, 2), SleepStage.light);
        expect(stageFor(p, 4), SleepStage.rem);
      }
    });

    test('night is relative to bedtime, merges and drops not-worn', () {
      final raw = [
        _seg(bed.add(const Duration(minutes: 30)), 20, 1), // deep
        _seg(bed, 30, 2), // light, out of order
        _seg(bed.add(const Duration(minutes: 50)), 10, 1), // deep again
        _seg(bed.add(const Duration(minutes: 60)), 15, 5), // none
        _seg(bed.add(const Duration(minutes: 75)), 5, 3), // awake
      ].map(RawSleepSegment.fromWire).toList();
      final n = decodeNight(RingPlatform.android, raw)!;
      expect(n.bedtime, bed);
      expect(n.segments.map((s) => (s.stage, s.startMin, s.minutes)), [
        (SleepStage.light, 0, 30),
        (SleepStage.deep, 30, 30),
        (SleepStage.awake, 75, 5),
      ]);
      expect(n.asleepMinutes, 60);
      expect(nightDay(n), DateTime(2026, 12, 18));
    });

    test('nothing usable gives no night', () {
      expect(decodeNight(RingPlatform.ios, const []), isNull);
      expect(
          decodeNight(RingPlatform.ios,
              [RawSleepSegment.fromWire(_seg(bed, 60, 5))]),
          isNull);
    });
  });

  test('store keeps a night across reads and replaces on re-sync', () async {
    final store = await _memStore();
    final day = DateTime(2026, 12, 18);
    expect(await store.night(day), isNull);
    final a = SleepNight(bedtime: bed, segments: const [
      SleepSegment(SleepStage.light, 0, 40),
    ]);
    await store.putNight(day, a);
    final b = SleepNight(bedtime: bed, segments: const [
      SleepSegment(SleepStage.light, 0, 40),
      SleepSegment(SleepStage.deep, 40, 50),
    ]);
    await store.putNight(day, b);
    final got = (await store.night(day))!;
    expect(got.bedtime, bed);
    expect(got.spanMinutes, 90);
    expect(got.segments.last.stage, SleepStage.deep);
    expect(await store.nightCount(), 1);
    await store.close();
  });

  group('QcRingDevice over the channel', () {
    const methods = MethodChannel('test/ring');
    const events = EventChannel('test/ring/events');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    late List<MethodCall> calls;
    late MockStreamHandlerEventSink sink;

    setUp(() {
      calls = [];
      messenger.setMockMethodCallHandler(methods, (call) async {
        calls.add(call);
        switch (call.method) {
          case 'battery':
            return 64;
          case 'sleep':
            final i = (call.arguments as Map)['dayIndex'] as int;
            if (i > 1) return <Object>[];
            final b = bed.subtract(Duration(days: i));
            return [_seg(b, 120, 2), _seg(b.add(const Duration(hours: 2)), 90, 1)];
          case 'boundId':
            return 'AA:BB';
        }
        return null;
      });
      messenger.setMockStreamHandler(
          events,
          MockStreamHandler.inline(onListen: (_, s) => sink = s));
    });

    tearDown(() {
      messenger.setMockMethodCallHandler(methods, null);
      messenger.setMockStreamHandler(events, null);
    });

    test('sync stores every night the ring returns', () async {
      final store = await _memStore();
      final ring = QcRingDevice(
          store: store,
          platform: RingPlatform.android,
          methods: methods,
          events: events);
      await pumpEventQueue();
      expect(() => ring.sync(), throwsStateError);

      final seen = <RingLink>[];
      final sub = ring.status.listen((s) => seen.add(s.link));
      sink.success({'type': 'link', 'link': 'connected', 'name': 'R1'});
      await pumpEventQueue();
      await ring.sync();
      await pumpEventQueue();

      expect(calls.where((c) => c.method == 'sleep').length,
          QcRingDevice.historyDays);
      expect(await store.nightCount(), 2);
      final today = await ring.summaryFor(DateTime(2026, 12, 18));
      expect(today.night!.asleepMinutes, 210);
      expect(today.night!.segments.last.stage, SleepStage.deep);
      expect(seen, containsAllInOrder(
          [RingLink.connected, RingLink.syncing, RingLink.connected]));
      final last = await ring.status.first;
      expect(last.batteryPercent, 64);
      expect(last.name, 'R1');

      await sub.cancel();
      await ring.dispose();
      await store.close();
    });

    test('scan lists named rings strongest first, resume reconnects',
        () async {
      final store = await _memStore();
      final ring = QcRingDevice(
          store: store,
          platform: RingPlatform.ios,
          methods: methods,
          events: events);
      await pumpEventQueue();
      final lists = <List<RingCandidate>>[];
      final sub = ring.scan().listen(lists.add);
      await pumpEventQueue();
      sink.success({'type': 'scan', 'id': 'x', 'name': 'R1', 'rssi': -70, 'services': ['FEE7']});
      sink.success({'type': 'scan', 'id': 'y', 'name': '', 'rssi': -40, 'services': ['FEE7']});
      sink.success({'type': 'scan', 'id': 'z', 'name': 'R1', 'rssi': -50, 'services': ['FEE7']});
      await pumpEventQueue();
      expect(lists.last.map((c) => c.id), ['z', 'x']);
      await sub.cancel();
      expect(calls.map((c) => c.method), containsAll(['scan', 'stopScan']));

      await ring.resume();
      expect(calls.last.method, 'connect');
      expect(calls.last.arguments, {'id': 'AA:BB'});
      await ring.dispose();
      await store.close();
    });
  });
}
