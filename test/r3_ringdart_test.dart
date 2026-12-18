import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:voltgen_ring/main.dart';
import 'package:voltgen_ring/profile.dart';
import 'package:voltgen_ring/ring/models.dart';
import 'package:voltgen_ring/ring/qc_ring_device.dart';
import 'package:voltgen_ring/ring/qc_ring_setup.dart';
import 'package:voltgen_ring/ring/ring_device.dart';
import 'package:voltgen_ring/ring/ring_store.dart';
import 'package:voltgen_ring/ring/sleep_codec.dart';
import 'package:voltgen_ring/screens/onboarding/setup_services.dart';
import 'package:voltgen_ring/screens/settings/ring_manage_screen.dart';
import 'package:voltgen_ring/screens/settings/settings_state.dart';
import 'package:voltgen_ring/store/app_state.dart';
import 'package:voltgen_ring/sync_policy.dart';

Future<RingStore> _memStore() {
  sqfliteFfiInit();
  return RingStore.open(
      factory: databaseFactoryFfiNoIsolate, path: inMemoryDatabasePath);
}

/// A ring whose status the test drives.
class _Ring implements RingDevice {
  final _ctl = StreamController<RingStatus>.broadcast();
  int syncs = 0;
  void emit(RingLink l) => _ctl.add(RingStatus(link: l));

  @override
  Stream<RingStatus> get status => _ctl.stream;
  @override
  Future<DailySummary> summaryFor(DateTime day) async =>
      DailySummary(day: day);
  @override
  Future<void> sync() async => syncs++;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('QcRingDevice r3', () {
    const methods = MethodChannel('test/r3ring');
    const events = EventChannel('test/r3ring/events');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    late MockStreamHandlerEventSink sink;
    late Completer<int> battery;
    late bool vitalsFail;

    setUp(() {
      battery = Completer<int>()..complete(64);
      vitalsFail = false;
      messenger.setMockMethodCallHandler(methods, (call) async {
        switch (call.method) {
          case 'battery':
            return battery.future;
          case 'sleep':
            return <Object>[];
          case 'steps' || 'heartRate' || 'hrv':
            if (vitalsFail) throw PlatformException(code: 'timeout');
            return null;
        }
        return null;
      });
      messenger.setMockStreamHandler(
          events, MockStreamHandler.inline(onListen: (_, s) {
        sink = s;
      }));
    });
    tearDown(() {
      messenger.setMockMethodCallHandler(methods, null);
      messenger.setMockStreamHandler(events, null);
    });

    Future<QcRingDevice> open(RingStore store) async {
      final ring = QcRingDevice(
          store: store,
          platform: RingPlatform.android,
          methods: methods,
          events: events);
      await pumpEventQueue();
      return ring;
    }

    test('battery from an earlier link is not shown on the next one',
        () async {
      final store = await _memStore();
      final ring = await open(store);
      sink.success({'type': 'link', 'link': 'connected', 'name': 'R1'});
      sink.success({'type': 'battery', 'value': 80});
      await pumpEventQueue();
      expect((await ring.status.first).batteryPercent, 80);

      sink.success({'type': 'link', 'link': 'disconnected'});
      await pumpEventQueue();
      final seen = <RingStatus>[];
      final sub = ring.status.listen(seen.add);
      await ring.connect('AA:BB');
      sink.success({'type': 'link', 'link': 'connected'});
      await pumpEventQueue();
      expect(seen.map((s) => s.link),
          containsAllInOrder([RingLink.connecting, RingLink.connected]));
      expect(seen.where((s) => s.link != RingLink.disconnected),
          everyElement(predicate<RingStatus>((s) => s.batteryPercent == null)));
      // A fresh read on this link is shown.
      sink.success({'type': 'battery', 'value': 55});
      await pumpEventQueue();
      expect((await ring.status.first).batteryPercent, 55);
      expect((await ring.status.first).name, 'R1');
      await sub.cancel();
      await ring.dispose();
      await store.close();
    });

    test('a battery read or sync end after forget leaves the status empty',
        () async {
      final store = await _memStore();
      final ring = await open(store);
      sink.success({'type': 'link', 'link': 'connected', 'name': 'R1'});
      await pumpEventQueue();
      battery = Completer<int>();
      final run = ring.sync();
      await pumpEventQueue();
      expect((await ring.status.first).link, RingLink.syncing);
      sink.success({'type': 'link', 'link': 'disconnected', 'name': 'R1'});
      await ring.forget();
      await pumpEventQueue();
      battery.complete(64);
      await run;
      sink.success({'type': 'battery', 'value': 70});
      sink.success({'type': 'link', 'link': 'disconnected', 'name': 'R1'});
      await pumpEventQueue();
      final s = await ring.status.first;
      expect(s.link, RingLink.disconnected);
      expect(s.batteryPercent, isNull);
      expect(s.name, isNull);
      expect(hasRing(s, Profile()), isFalse);
      await ring.dispose();
      await store.close();
    });

    test('first import reports failure when no vital could be read',
        () async {
      final store = await _memStore();
      final ring = await open(store);
      sink.success({'type': 'link', 'link': 'connected', 'name': 'R1'});
      await pumpEventQueue();
      final setup = QcRingSetup(pairing: ring, device: ring);
      vitalsFail = true;
      await expectLater(setup.importHistory().toList(), throwsA(anything));
      // One metric read is enough.
      vitalsFail = false;
      expect(await setup.importHistory().toList(), [.1, 1]);
      await ring.dispose();
      await store.close();
    });
  });

  test('sync policy follows the ring itself, not the last rebuild',
      () async {
    var now = DateTime(2026, 12, 18, 9);
    final ring = _Ring();
    final p = SyncPolicy(ring, clock: Clock(() => now));
    ring.emit(RingLink.connected);
    ring.emit(RingLink.syncing);
    // The app went to the background here: nothing rebuilt.
    ring.emit(RingLink.connected);
    await pumpEventQueue();
    now = now.add(SyncPolicy.staleAfter);
    expect(await p.resumed(), isTrue);
    expect(ring.syncs, 1);
    p.dispose();
  });

  testWidgets('リング page asks the binding when it can', (t) async {
    String? bound = 'AA:BB';
    // The device still reports the old ring's name.
    final ring = MockRingDevice(
        initial: const RingStatus(link: RingLink.disconnected, name: 'R1'));
    Future<void> show() async {
      await t.pumpWidget(MaterialApp(
          home: RingManageScreen(
        ring: ring,
        profile: Profile(),
        setup: FakeRingSetup(),
        onForget: () async => bound = null,
        boundId: () async => bound,
      )));
      await t.pump();
      await t.pump();
    }

    await show();
    expect(find.text('リングをつなぐ'), findsNothing);
    expect(find.text('リングを外す'), findsOneWidget);
    bound = null;
    await t.pumpWidget(const SizedBox());
    await show();
    expect(find.text('リングをつなぐ'), findsOneWidget);
  });

  group('削除 with a ring that does not reopen', () {
    const methods = MethodChannel(QcRingDevice.channelName);
    const events = EventChannel('${QcRingDevice.channelName}/events');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    late List<String> calls;
    MockStreamHandlerEventSink? sink;

    setUp(() {
      calls = [];
      messenger.setMockMethodCallHandler(methods, (call) async {
        calls.add(call.method);
        return null;
      });
      messenger.setMockStreamHandler(
          events, MockStreamHandler.inline(onListen: (_, s) {
        sink = s;
      }));
    });
    tearDown(() {
      messenger.setMockMethodCallHandler(methods, null);
      messenger.setMockStreamHandler(events, null);
    });

    testWidgets('shows the retry page, stops the old monitors', (t) async {
      sqfliteFfiInit();
      final stores = (await t.runAsync(() async => [
            for (var i = 0; i < 2; i++)
              await RingStore.open(
                  factory: databaseFactoryFfiNoIsolate,
                  path: inMemoryDatabasePath),
          ]))!;
      final made = <QcRingDevice>[];
      var failNext = false;
      Future<QcRingDevice> openRing() async {
        if (failNext) {
          failNext = false;
          throw StateError('store');
        }
        final ring = QcRingDevice(
            store: stores[made.length], platform: RingPlatform.android);
        made.add(ring);
        return ring;
      }

      final kv = MemoryKeyValues()
        ..values[AppState.profileKey] =
            '{"gender":"male","signIn":"email","setupDone":true}';
      await t.pumpWidget(await startApp(
          real: true,
          openSaved: () => AppState.load(kv),
          openRing: openRing,
          deleteRecords: () async {}));
      Future<void> settle() async {
        await t.pump();
        await t.pump(const Duration(seconds: 1));
        await t.pump(const Duration(seconds: 1));
      }

      await settle();
      sink!.success({'type': 'link', 'link': 'connected'});
      await settle();
      await t.tap(find.text('マイページ'));
      await settle();
      await t.tap(find.text('アカウント'));
      await settle();
      await t.tap(find.text('アカウントを削除'));
      await settle();
      failNext = true;
      calls.clear();
      await t.tap(find.text('削除する'));
      await settle();
      expect(find.text('アプリを開始できませんでした'), findsOneWidget);
      // The old ring's monitors no longer push.
      calls.clear();
      final m = Monitor.heartRate;
      appSettings.setMonitor(
          m, m.options.firstWhere((o) => o != appSettings.monitor(m)));
      await settle();
      expect(calls, isNot(contains('setMonitor')));

      await t.tap(find.text('もう一度試す'));
      await settle();
      expect(made.length, 2);
      expect(find.text('はじめる'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 2));
    });
  });
}
