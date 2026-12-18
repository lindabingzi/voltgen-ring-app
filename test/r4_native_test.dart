import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:voltgen_ring/ring/sleep_codec.dart';
import 'package:voltgen_ring/ring/qc_ring_device.dart';
import 'package:voltgen_ring/ring/qc_ring_setup.dart';
import 'package:voltgen_ring/ring/ring_store.dart';

/// Scan filter and Bluetooth state from the native bridge.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const methods = MethodChannel('test/r4');
  const events = EventChannel('test/r4/events');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late List<MethodCall> calls;
  late MockStreamHandlerEventSink sink;
  late RingStore store;
  late QcRingDevice ring;
  late Future<Object?> Function(MethodCall call) answer;

  setUp(() async {
    calls = [];
    answer = (_) async => null;
    messenger.setMockMethodCallHandler(methods, (call) {
      calls.add(call);
      return answer(call);
    });
    messenger.setMockStreamHandler(
      events,
      MockStreamHandler.inline(onListen: (_, s) => sink = s),
    );
    sqfliteFfiInit();
    store = await RingStore.open(
      factory: databaseFactoryFfiNoIsolate,
      path: inMemoryDatabasePath,
    );
    ring = QcRingDevice(
      store: store,
      platform: RingPlatform.android,
      methods: methods,
      events: events,
    );
    await pumpEventQueue();
  });

  tearDown(() async {
    await ring.dispose();
    await store.close();
    messenger.setMockMethodCallHandler(methods, null);
    messenger.setMockStreamHandler(events, null);
  });

  Map<String, Object?> adv(
    String id,
    String name,
    int rssi, [
    List<String> services = const [],
  ]) => {
    'type': 'scan',
    'id': id,
    'name': name,
    'rssi': rssi,
    'services': services,
  };

  group('ring filter', () {
    test('the vendor service UUIDs mark a ring, in any spelling', () {
      for (final s in [
        'FEE7',
        '0000fee7-0000-1000-8000-00805f9b34fb',
        '6E40FFF0-B5A3-F393-E0A9-E50E24DCCA9E',
        'de5bf728-d711-4e47-af26-65e3012a5dc7',
        '7905FFF0-B5CE-4E99-A40F-4B1E122D00D0',
      ]) {
        expect(
          QcRingDevice.isRing(RingCandidate(id: 'a', name: 'X', services: [s])),
          isTrue,
          reason: s,
        );
      }
      expect(
        QcRingDevice.isRing(
          const RingCandidate(
            id: 'a',
            name: 'Headphones',
            services: ['180F', '110B'],
          ),
        ),
        isFalse,
      );
      expect(
        QcRingDevice.isRing(const RingCandidate(id: 'a', name: 'TV')),
        isFalse,
      );
    });

    test('rings show at once; other named devices stay hidden', () async {
      final lists = <List<RingCandidate>>[];
      final sub = ring
          .scan(unknownAfter: const Duration(seconds: 5))
          .listen(lists.add);
      await pumpEventQueue();
      sink.success(adv('tv', 'BRAVIA', -30));
      sink.success(adv('r', 'R1_A1F3', -70, ['FEE7']));
      sink.success(adv('hp', 'Buds', -40, ['180F']));
      await pumpEventQueue();
      expect(lists.last.map((c) => c.id), ['r']);
      await sub.cancel();
    });

    test(
      'with no ring found, other named devices show after a while',
      () async {
        final lists = <List<RingCandidate>>[];
        final sub = ring
            .scan(unknownAfter: const Duration(milliseconds: 40))
            .listen(lists.add);
        await pumpEventQueue();
        sink.success(adv('tv', 'BRAVIA', -60));
        sink.success(adv('hp', 'Buds', -40));
        sink.success(adv('x', '', -20));
        await pumpEventQueue();
        expect(lists, isEmpty);
        await Future<void>.delayed(const Duration(milliseconds: 80));
        expect(lists.last.map((c) => c.id), ['hp', 'tv']);
        // Later ones show at once, rings first.
        sink.success(adv('r', 'R1_A1F3', -90, ['fee7']));
        await pumpEventQueue();
        expect(lists.last.map((c) => c.id), ['r', 'hp', 'tv']);
        await sub.cancel();
      },
    );

    test('a ring found first keeps the others hidden', () async {
      final lists = <List<RingCandidate>>[];
      final sub = ring
          .scan(unknownAfter: const Duration(milliseconds: 40))
          .listen(lists.add);
      await pumpEventQueue();
      sink.success(adv('r', 'R1_A1F3', -70, ['FEE7']));
      sink.success(adv('tv', 'BRAVIA', -30));
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(lists.last.map((c) => c.id), ['r']);
      await sub.cancel();
    });

    test('the setup passes only rings to the search page', () async {
      final setup = QcRingSetup(pairing: ring, device: ring);
      final lists = <List<Object>>[];
      final sub = setup.scan().listen(lists.add);
      await pumpEventQueue();
      sink.success(adv('tv', 'BRAVIA', -30));
      sink.success(adv('r', 'R1_A1F3', -70, ['FEE7']));
      await pumpEventQueue();
      expect(lists.last, hasLength(1));
      await sub.cancel();
    });
  });

  group('Bluetooth state', () {
    test('bluetoothOn follows the bridge', () async {
      final seen = <bool>[];
      final sub = ring.bluetoothOn.listen(seen.add);
      await pumpEventQueue();
      sink.success({'type': 'bluetooth', 'on': false});
      sink.success({'type': 'bluetooth', 'on': true});
      await pumpEventQueue();
      expect(seen, [false, true]);
      // A late listener gets the last known state first.
      expect(await ring.bluetoothOn.first, isTrue);
      await sub.cancel();
    });

    test(
      'Bluetooth turned off during a scan is an error on the scan',
      () async {
        final errors = <Object>[];
        final sub = ring.scan().listen((_) {}, onError: errors.add);
        await pumpEventQueue();
        sink.success({'type': 'bluetooth', 'on': false});
        await pumpEventQueue();
        expect(errors.single, isA<BluetoothOffException>());
        await sub.cancel();
      },
    );

    test('a scan the bridge refuses with bluetooth_off says so', () async {
      answer = (call) async {
        if (call.method == 'scan') {
          throw PlatformException(code: 'bluetooth_off');
        }
        return null;
      };
      final errors = <Object>[];
      final sub = ring.scan().listen((_) {}, onError: errors.add);
      await pumpEventQueue();
      expect(errors.single, isA<BluetoothOffException>());
      await sub.cancel();
    });

    test('the error passes through the setup to the search page', () async {
      final setup = QcRingSetup(pairing: ring, device: ring);
      final errors = <Object>[];
      final sub = setup.scan().listen((_) {}, onError: errors.add);
      await pumpEventQueue();
      sink.success({'type': 'bluetooth', 'on': false});
      await pumpEventQueue();
      expect(errors.single, isA<BluetoothOffException>());
      await sub.cancel();
    });
  });
}
