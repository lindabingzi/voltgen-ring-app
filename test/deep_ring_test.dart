import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:voltgen_ring/ring/models.dart';
import 'package:voltgen_ring/ring/qc_ring_device.dart';
import 'package:voltgen_ring/ring/qc_ring_setup.dart';
import 'package:voltgen_ring/ring/ring_store.dart';
import 'package:voltgen_ring/ring/sleep_codec.dart';
import 'package:voltgen_ring/screens/onboarding/setup_services.dart';

int _s(DateTime t) => t.millisecondsSinceEpoch ~/ 1000;

Map<String, int> _seg(DateTime a, int minutes, int code) => {
      'start': _s(a),
      'end': _s(a.add(Duration(minutes: minutes))),
      'type': code,
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const methods = MethodChannel('test/deep');
  const events = EventChannel('test/deep/events');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final bed = DateTime(2026, 12, 17, 23, 40);

  late List<MethodCall> calls;
  late MockStreamHandlerEventSink sink;
  late RingStore store;
  late QcRingDevice ring;

  /// Answers for one method, set per test. Default: one night on day 0.
  late Future<Object?> Function(MethodCall call) answer;

  Future<Object?> normal(MethodCall call) async {
    switch (call.method) {
      case 'battery':
        return 64;
      case 'sleep':
        final i = (call.arguments as Map)['dayIndex'] as int;
        return i == 0 ? [_seg(bed, 120, 2)] : <Object>[];
    }
    return null;
  }

  setUp(() async {
    calls = [];
    answer = normal;
    messenger.setMockMethodCallHandler(methods, (call) {
      calls.add(call);
      return answer(call);
    });
    messenger.setMockStreamHandler(
        events, MockStreamHandler.inline(onListen: (_, s) => sink = s));
    sqfliteFfiInit();
    store = await RingStore.open(
        factory: databaseFactoryFfiNoIsolate, path: inMemoryDatabasePath);
    ring = QcRingDevice(
        store: store,
        platform: RingPlatform.android,
        commandTimeout: const Duration(milliseconds: 60),
        methods: methods,
        events: events);
    await pumpEventQueue();
  });

  tearDown(() async {
    await ring.dispose();
    await store.close();
    messenger.setMockMethodCallHandler(methods, null);
    messenger.setMockStreamHandler(events, null);
  });

  Future<void> link(String link, {String name = 'R1'}) async {
    sink.success({'type': 'link', 'link': link, 'name': name});
    await pumpEventQueue();
  }

  int count(String method) => calls.where((c) => c.method == method).length;

  test('a second sync joins the one running and ends with it', () async {
    await link('connected');
    // The app syncs on connect; setup then asks for its own import.
    final gate = Completer<void>();
    answer = (call) async {
      if (call.method == 'battery') await gate.future;
      return normal(call);
    };
    final auto = ring.sync();
    var importDone = false;
    final import = ring.sync().then((_) => importDone = true);
    await pumpEventQueue();
    expect(importDone, isFalse);
    expect(await store.nightCount(), 0);
    gate.complete();
    await Future.wait([auto, import]);
    expect(await store.nightCount(), 1);
    expect(count('battery'), 1);
    expect(count('sleep'), QcRingDevice.historyDays);

    // The next call is a new sync.
    await ring.sync();
    expect(count('battery'), 2);
  });

  test('a failed sync fails for everyone who joined it', () async {
    await link('connected');
    answer = (call) async {
      if (call.method == 'sleep') {
        throw PlatformException(code: 'sleep', message: 'sleep read failed');
      }
      return normal(call);
    };
    final a = ring.sync();
    final b = ring.sync();
    await expectLater(a, throwsA(isA<PlatformException>()));
    await expectLater(b, throwsA(isA<PlatformException>()));
    expect((await ring.status.first).link, RingLink.connected);
  });

  test('a read that never answers ends the sync, not hangs it', () async {
    await link('connected');
    answer = (call) =>
        call.method == 'battery' ? Completer<Object?>().future : normal(call);
    await expectLater(ring.sync(), throwsA(isA<TimeoutException>()));
    expect((await ring.status.first).link, RingLink.connected);

    answer = normal;
    await ring.sync();
    expect(await store.nightCount(), 1);
  });

  test('setup connect waits for the new ring, not the one linked before',
      () async {
    await link('connected', name: 'OLD');
    final setup = QcRingSetup(
        pairing: ring,
        device: ring,
        connectTimeout: const Duration(seconds: 5));
    var done = false;
    final f = setup
        .connect(const FoundRing(id: 'NEW', serial: 'NEW0', rssi: -50))
        .then((_) => done = true);
    await pumpEventQueue();
    expect(calls.last.method, 'connect');
    expect(done, isFalse);
    expect((await ring.status.first).link, RingLink.connecting);

    await link('connecting', name: 'NEW');
    expect(done, isFalse);
    await link('connected', name: 'NEW');
    await f;
    expect(done, isTrue);
    expect((await ring.status.first).name, 'NEW');
  });

  test('a connect the bridge refuses fails at once and restores the status',
      () async {
    await link('connected');
    answer = (call) async {
      if (call.method == 'connect') {
        throw PlatformException(code: 'error', message: 'no permission');
      }
      return normal(call);
    };
    final setup = QcRingSetup(
        pairing: ring,
        device: ring,
        connectTimeout: const Duration(milliseconds: 30));
    await expectLater(
        setup.connect(const FoundRing(id: 'NEW', serial: 'NEW0', rssi: -50)),
        throwsA(isA<PlatformException>()));
    expect((await ring.status.first).link, RingLink.connected);
    // The abandoned wait must not surface as an unhandled timeout.
    await Future<void>.delayed(const Duration(milliseconds: 60));
  });

  test('forget drops the name and battery of the old ring', () async {
    await link('connected');
    await ring.sync();
    expect((await ring.status.first).batteryPercent, 64);
    await ring.forget();
    final s = await ring.status.first;
    expect(s.link, RingLink.disconnected);
    expect(s.name, isNull);
    expect(s.batteryPercent, isNull);
  });

  test('ending an old scan does not stop the scan started after it',
      () async {
    final first = ring.scan().listen((_) {});
    await pumpEventQueue();
    unawaited(first.cancel());
    final lists = <List<RingCandidate>>[];
    final second = ring.scan().listen(lists.add);
    await pumpEventQueue();
    expect(calls.map((c) => c.method), ['scan', 'scan']);

    sink.success({'type': 'scan', 'id': 'x', 'name': 'R1', 'rssi': -60, 'services': ['FEE7']});
    await pumpEventQueue();
    expect(lists.last.single.id, 'x');
    await second.cancel();
    expect(calls.last.method, 'stopScan');
  });

  test('a scan the bridge refuses reports an error on the stream', () async {
    answer = (call) async {
      if (call.method == 'scan') {
        throw PlatformException(code: 'error', message: 'no permission');
      }
      return normal(call);
    };
    final errors = <Object>[];
    final sub = ring.scan().listen((_) {}, onError: errors.add);
    await pumpEventQueue();
    expect(errors.single, isA<PlatformException>());
    await sub.cancel();
  });
}
