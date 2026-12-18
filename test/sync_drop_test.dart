import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:voltgen_ring/ring/models.dart';
import 'package:voltgen_ring/ring/qc_ring_device.dart';
import 'package:voltgen_ring/ring/ring_store.dart';
import 'package:voltgen_ring/ring/sleep_codec.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const methods = MethodChannel('test/drop');
  const events = EventChannel('test/drop/events');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late MockStreamHandlerEventSink sink;
  late RingStore store;
  late Future<Object?> Function(MethodCall) answer;

  setUp(() async {
    sqfliteFfiInit();
    store = await RingStore.open(
        factory: databaseFactoryFfiNoIsolate, path: inMemoryDatabasePath);
    messenger.setMockMethodCallHandler(methods, (c) => answer(c));
    messenger.setMockStreamHandler(
        events, MockStreamHandler.inline(onListen: (_, s) => sink = s));
  });

  tearDown(() async {
    messenger.setMockMethodCallHandler(methods, null);
    messenger.setMockStreamHandler(events, null);
    await store.close();
  });

  // The ring answers the battery read and is gone before the next read.
  test('a ring that drops as a sync starts shows disconnected, '
      'and the next link is synced', () async {
    final hang = Completer<Object?>();
    var battery = 0;
    var linked = true;
    answer = (call) async {
      switch (call.method) {
        case 'battery':
          battery++;
          return battery == 1 ? hang.future : 64;
        case 'sleep':
          if (!linked) throw PlatformException(code: 'not_connected');
          return <Object>[];
        case 'steps':
          return <Object>[];
        case 'heartRate':
        case 'hrv':
          return {'values': <int>[]};
      }
      return null;
    };
    final ring = QcRingDevice(
        store: store,
        platform: RingPlatform.ios,
        commandTimeout: const Duration(seconds: 5),
        methods: methods,
        events: events);
    addTearDown(ring.dispose);
    final sub = ring.syncOnEachLink();
    addTearDown(sub.cancel);
    final seen = <RingLink>[];
    final watch = ring.status.listen((s) => seen.add(s.link));
    addTearDown(watch.cancel);
    await pumpEventQueue();

    sink.success({'type': 'link', 'link': 'connected', 'name': 'R1'});
    await pumpEventQueue();
    expect(battery, 1);

    linked = false;
    sink.success({'type': 'link', 'link': 'disconnected'});
    await pumpEventQueue();
    // The battery answer was already on its way.
    hang.complete(64);
    sink.success({'type': 'battery', 'value': 64});
    await pumpEventQueue();
    await pumpEventQueue();

    expect((await ring.status.first).link, RingLink.disconnected);
    expect(seen.last, RingLink.disconnected);
    expect(seen.sublist(seen.lastIndexOf(RingLink.syncing) + 1),
        everyElement(RingLink.disconnected),
        reason: 'nothing but disconnected once the ring is gone');
    expect(await store.meta('last_sync'), isNull);

    // iOS links again without a "connecting" in between.
    linked = true;
    sink.success({'type': 'link', 'link': 'connected', 'name': 'R1'});
    await pumpEventQueue();
    await pumpEventQueue();
    expect(battery, 2);
    expect(await store.meta('last_sync'), isNotNull);
    expect((await ring.status.first).link, RingLink.connected);
  });
}
