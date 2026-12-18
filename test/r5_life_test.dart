import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:voltgen_ring/main.dart';
import 'package:voltgen_ring/profile.dart';
import 'package:voltgen_ring/ring/models.dart';
import 'package:voltgen_ring/ring/qc_ring_device.dart';
import 'package:voltgen_ring/ring/ring_device.dart';
import 'package:voltgen_ring/ring/ring_store.dart';
import 'package:voltgen_ring/ring/sleep_codec.dart';
import 'package:voltgen_ring/screens/home_screen.dart';
import 'package:voltgen_ring/screens/onboarding/setup_services.dart';
import 'package:voltgen_ring/screens/settings/profile_screens.dart';
import 'package:voltgen_ring/screens/settings/settings_state.dart';
import 'package:voltgen_ring/store/app_state.dart';

/// A ring that can be paired; [forget] waits for [release] when set.
class _SlowRing implements RingDevice, RingPairing {
  Completer<void>? release;
  int forgotten = 0;

  @override
  Stream<RingStatus> get status =>
      Stream.value(const RingStatus(link: RingLink.connected));
  @override
  Future<void> sync() async {}
  @override
  Future<DailySummary> summaryFor(DateTime d) async => DailySummary(day: d);
  @override
  Future<bool> requestPermission() async => true;
  @override
  Stream<List<RingCandidate>> scan({Duration? timeout}) => const Stream.empty();
  @override
  Future<void> connect(String id) async {}
  @override
  Future<void> forget() async {
    await release?.future;
    forgotten++;
  }

  @override
  Future<String?> boundId() async => forgotten > 0 ? null : 'AA:BB';
}

/// The phone's store, whose clear can be made to fail.
class _Kv extends MemoryKeyValues {
  bool failClear = false;
  @override
  Future<void> clear() async {
    if (failClear) throw StateError('disk');
    return super.clear();
  }
}

const _kept =
    '{"gender":"female","signIn":"email","ringName":"ルナ","setupDone":true,'
    '"healthConsent":true}';

_Kv _phone() => _Kv()
  ..values[AppState.profileKey] = _kept
  ..values[AppState.cycleKey] = jsonEncode({
    'recorded': ['2026-12-01'],
    'lock': false,
  })
  ..values[AppState.settingsKey] = jsonEncode({
    'notice': {'weekly': false},
  });

Future<void> _settle(WidgetTester t) async {
  await t.pump();
  await t.pump(const Duration(seconds: 1));
  await t.pump(const Duration(seconds: 1));
}

Future<void> _close(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 4));
}

Future<void> _openAccount(WidgetTester t) async {
  await t.tap(find.text('マイページ'));
  await _settle(t);
  await t.tap(find.text('アカウント'));
  await _settle(t);
}

void main() {
  tearDown(() => appSettings.restore(const {}));

  testWidgets('a delete asked while a ログアウト still runs is done, not dropped', (
    t,
  ) async {
    final kv = _phone();
    final saved = await AppState.load(kv);
    final ring = _SlowRing()..release = Completer<void>();
    var deleted = 0;
    await t.pumpWidget(
      VoltgenApp(
        ring: ring,
        now: DateTime(2026, 12, 18, 9),
        saved: saved,
        profile: Profile.fromJson(saved[AppState.profileKey]),
        deleteRecords: () async => deleted++,
      ),
    );
    await _settle(t);
    await _openAccount(t);
    await t.tap(find.text('ログアウト'));
    await _settle(t);
    await t.tap(find.text('ログアウト').last);
    await _settle(t);
    // The ring has not let go yet: she goes back and opens the page again.
    expect(find.byType(AccountScreen), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('back')));
    await _settle(t);
    await t.tap(find.text('アカウント'));
    await _settle(t);
    await t.tap(find.text('アカウントを削除'));
    await _settle(t);
    await t.tap(find.text('削除する'));
    await _settle(t);
    ring.release!.complete();
    await _settle(t);
    await _settle(t);

    expect(find.text('はじめる'), findsOneWidget);
    expect(deleted, 1);
    expect(kv.values, isEmpty);
    await _close(t);
  });

  testWidgets('the store fails at the last step: the account stays as it was', (
    t,
  ) async {
    final kv = _phone()..failClear = true;
    final saved = await AppState.load(kv);
    appSettings.restore(saved[AppState.settingsKey]);
    saved.follow(AppState.settingsKey, appSettings, appSettings.toJson);
    final profile = Profile.fromJson(saved[AppState.profileKey]);
    await t.pumpWidget(
      VoltgenApp(
        ring: MockRingDevice(),
        now: DateTime(2026, 12, 18, 9),
        saved: saved,
        profile: profile,
        deleteRecords: () async {},
      ),
    );
    await _settle(t);
    await _openAccount(t);
    await t.tap(find.text('アカウントを削除'));
    await _settle(t);
    await t.tap(find.text('削除する'));
    await _settle(t);
    expect(find.text('削除できませんでした'), findsOneWidget);
    expect(find.byType(AccountScreen), findsOneWidget);
    expect(profile.toJson(), Profile.fromJson(jsonDecode(_kept)).toJson());
    expect(appSettings.notice(Notice.weekly), isFalse);

    // A later launch finds the account, not a first run.
    await t.pump(const Duration(seconds: 3));
    final next = await AppState.load(kv);
    expect(Profile.fromJson(next[AppState.profileKey]).setupDone, isTrue);
    expect(next[AppState.settingsKey]?['notice']?['weekly'], isFalse);

    // Tried again once the store works: everything goes.
    kv.failClear = false;
    await t.tap(find.text('アカウントを削除'));
    await _settle(t);
    await t.tap(find.text('削除する'));
    await _settle(t);
    expect(find.text('はじめる'), findsOneWidget);
    expect(kv.values, isEmpty);
    await _close(t);
  });

  group('app.db that cannot be opened', () {
    test('the app runs on memory and writes nothing to the phone', () async {
      final a = await AppState.open(
        store: () async => throw StateError('locked'),
        removeStore: () async {},
      );
      expect(a[AppState.profileKey], isNull);
      a.save(AppState.profileKey, {'setupDone': true});
      expect(a[AppState.profileKey], {'setupDone': true});
    });

    test('削除 removes the file it could not open', () async {
      var removed = 0;
      final a = await AppState.open(
        store: () async => throw StateError('locked'),
        removeStore: () async => removed++,
      );
      await a.erase();
      expect(removed, 1);
    });

    test('削除 fails when that file cannot be removed either', () async {
      final a = await AppState.open(
        store: () async => throw StateError('locked'),
        removeStore: () async => throw StateError('disk'),
      );
      await expectLater(a.erase(), throwsStateError);
    });
  });

  group('with a real ring', () {
    const methods = MethodChannel(QcRingDevice.channelName);
    const events = EventChannel('${QcRingDevice.channelName}/events');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    String? bound;

    setUp(() {
      bound = 'AA:BB';
      messenger.setMockMethodCallHandler(methods, (call) async {
        switch (call.method) {
          case 'boundId':
            return bound;
          case 'forget':
            bound = null;
        }
        return null;
      });
      messenger.setMockStreamHandler(
        events,
        MockStreamHandler.inline(onListen: (_, _) {}),
      );
    });
    tearDown(() {
      messenger.setMockMethodCallHandler(methods, null);
      messenger.setMockStreamHandler(events, null);
    });

    testWidgets(
      'records half removed: the ring gets a new store, then 削除 again',
      (t) async {
        sqfliteFfiInit();
        final stores = (await t.runAsync(
          () async => [
            for (var i = 0; i < 3; i++)
              await RingStore.open(
                factory: databaseFactoryFfiNoIsolate,
                path: inMemoryDatabasePath,
              ),
          ],
        ))!;
        final made = <QcRingDevice>[];
        Future<QcRingDevice> open() async {
          final ring = QcRingDevice(
            store: stores[made.length],
            platform: RingPlatform.android,
          );
          made.add(ring);
          return ring;
        }

        final kv = _phone();
        var fail = true;
        await t.pumpWidget(
          await startApp(
            real: true,
            openSaved: () => AppState.load(kv),
            openRing: open,
            // ring.db goes (and closes the ring's store), workouts.db does not.
            deleteRecords: () async {
              if (fail) throw StateError('workouts.db');
            },
          ),
        );
        await _settle(t);
        await _openAccount(t);
        await t.tap(find.text('アカウントを削除'));
        await _settle(t);
        await t.tap(find.text('削除する'));
        await _settle(t);
        expect(find.text('削除できませんでした'), findsOneWidget);
        // The closed store is not used again.
        expect(made.length, 2);

        fail = false;
        await t.pump(const Duration(seconds: 3));
        await t.tap(find.text('アカウントを削除'));
        await _settle(t);
        await t.tap(find.text('削除する'));
        await _settle(t);
        expect(find.text('はじめる'), findsOneWidget);
        expect(kv.values, isEmpty);
        expect(made.length, 3);
        await _close(t);
      },
    );
  });

  group('with a real ring, setup in this session', () {
    const methods = MethodChannel(QcRingDevice.channelName);
    const events = EventChannel('${QcRingDevice.channelName}/events');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    setUp(() {
      messenger.setMockMethodCallHandler(methods, (call) async => null);
      messenger.setMockStreamHandler(
        events,
        MockStreamHandler.inline(onListen: (_, _) {}),
      );
    });
    tearDown(() {
      messenger.setMockMethodCallHandler(methods, null);
      messenger.setMockStreamHandler(events, null);
    });

    testWidgets('a failed 削除 hands the new ring to the pages already up', (
      t,
    ) async {
      sqfliteFfiInit();
      final stores = (await t.runAsync(
        () async => [
          for (var i = 0; i < 2; i++)
            await RingStore.open(
              factory: databaseFactoryFfiNoIsolate,
              path: inMemoryDatabasePath,
            ),
        ],
      ))!;
      final made = <QcRingDevice>[];
      final kv = MemoryKeyValues();
      await t.pumpWidget(
        await startApp(
          real: true,
          openSaved: () => AppState.load(kv),
          openRing: () async {
            final ring = QcRingDevice(
              store: stores[made.length],
              platform: RingPlatform.android,
            );
            made.add(ring);
            return ring;
          },
          deleteRecords: () async => throw StateError('workouts.db'),
        ),
      );
      await t.pump();
      for (final label in ['はじめる', 'LINE で続ける', '男性', 'あとで']) {
        await t.tap(find.text(label));
        await t.pumpAndSettle();
      }
      await t.tap(find.text('同意せずに進む'));
      await t.pumpAndSettle();
      await t.tap(find.text('ホームへ'));
      await t.pumpAndSettle();
      await _openAccount(t);
      await t.tap(find.text('アカウントを削除'));
      await _settle(t);
      await t.tap(find.text('削除する'));
      await _settle(t);
      expect(made.length, 2);
      final home = t.widget<HomeScreen>(
        find.byType(HomeScreen, skipOffstage: false),
      );
      expect(home.ring, same(made.last));
      await _close(t);
    });
  });

  group('relaunch', () {
    // Each tap of the setup, up to and including ホームへ.
    final steps = <Future<void> Function(WidgetTester)>[
      (t) => t.tap(find.text('はじめる')),
      (t) => t.tap(find.text('LINE で続ける')),
      (t) => t.tap(find.text('女性')),
      (t) => t.tap(find.text('あとで')),
      (t) => t.tap(find.text('健康データの保存と分析に同意する')),
      (t) => t.tap(find.text('同意して保存をはじめる')),
      (t) => t.tap(find.text('ホームへ')),
    ];
    for (var stop = 1; stop <= steps.length; stop++) {
      testWidgets('killed after setup step $stop: starts sensibly', (t) async {
        final kv = MemoryKeyValues();
        await t.pumpWidget(
          await startApp(real: false, openSaved: () => AppState.load(kv)),
        );
        await t.pump();
        for (final step in steps.take(stop)) {
          await step(t);
          await t.pumpAndSettle();
        }
        await t.pump(const Duration(seconds: 1));
        await _close(t);

        await t.pumpWidget(
          await startApp(real: false, openSaved: () => AppState.load(kv)),
        );
        await t.pump();
        await t.pump(const Duration(seconds: 1));
        final done = stop == steps.length;
        expect(find.text('はじめる'), done ? findsNothing : findsOneWidget);
        expect(find.text('ホーム'), done ? findsOneWidget : findsNothing);
        final p = Profile.fromJson(
          (await AppState.load(kv))[AppState.profileKey],
        );
        if (done) {
          expect(
            [p.gender, p.signIn, p.healthConsent, p.setupDone],
            [Gender.female, SignInMethod.line, true, true],
          );
        } else {
          // Nothing half-done is kept.
          expect(kv.values, isEmpty);
        }
        await _close(t);
      });
    }

    testWidgets('settings, cycle records and consent come back', (t) async {
      final kv = _phone();
      await t.pumpWidget(
        await startApp(real: false, openSaved: () => AppState.load(kv)),
      );
      await _settle(t);
      appSettings.setMonitor(Monitor.heartRate, '10 分ごと');
      appSettings.setNotice(Notice.battery, false);
      await t.pump();
      await _close(t);

      final again = await AppState.load(kv);
      expect(again[AppState.cycleKey]?['recorded'], ['2026-12-01']);
      await t.pumpWidget(
        await startApp(real: false, openSaved: () => AppState.load(kv)),
      );
      await _settle(t);
      expect(appSettings.monitor(Monitor.heartRate), '10 分ごと');
      expect(appSettings.notice(Notice.battery), isFalse);
      expect(appSettings.notice(Notice.weekly), isFalse);
      final p = Profile.fromJson(
        (await AppState.load(kv))[AppState.profileKey],
      );
      expect([p.healthConsent, p.ringName], [true, 'ルナ']);
      await _close(t);
    });
  });

  test('profile restore puts every value back and tells once', () {
    final p = Profile(gender: Gender.male, setupDone: true);
    var told = 0;
    p.addListener(() => told++);
    p.restore(Profile.fromJson(jsonDecode(_kept)));
    expect(p.toJson(), Profile.fromJson(jsonDecode(_kept)).toJson());
    expect(told, 1);
  });
}
