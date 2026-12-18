import 'dart:convert';
import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:voltgen_ring/main.dart';
import 'package:voltgen_ring/profile.dart';
import 'package:voltgen_ring/ring/models.dart';
import 'package:voltgen_ring/ring/qc_ring_device.dart';
import 'package:voltgen_ring/ring/ring_device.dart';
import 'package:voltgen_ring/ring/ring_store.dart';
import 'package:voltgen_ring/ring/sleep_codec.dart';
import 'package:voltgen_ring/screens/me_screen.dart';
import 'package:voltgen_ring/screens/onboarding/setup_services.dart';
import 'package:voltgen_ring/screens/settings/health_consent_screen.dart';
import 'package:voltgen_ring/screens/settings/profile_screens.dart';
import 'package:voltgen_ring/screens/settings/settings_state.dart';
import 'package:voltgen_ring/store/app_state.dart';
import 'package:voltgen_ring/store/erase.dart';
import 'package:voltgen_ring/store/workout_store.dart';

/// A ring that can be paired, without the bridge.
class _PairedRing implements RingDevice, RingPairing {
  int forgotten = 0;
  bool failForget = false;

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
  Stream<List<RingCandidate>> scan({Duration? timeout}) =>
      const Stream.empty();
  @override
  Future<void> connect(String id) async {}
  @override
  Future<void> forget() async {
    if (failForget) throw StateError('bridge');
    forgotten++;
  }

  @override
  Future<String?> boundId() async => forgotten > 0 ? null : 'AA:BB';
}

const _kept =
    '{"gender":"female","signIn":"email","ringName":"ルナ","setupDone":true,'
    '"healthConsent":true}';

MemoryKeyValues _phone() => MemoryKeyValues()
  ..values[AppState.profileKey] = _kept
  ..values[AppState.cycleKey] = jsonEncode({
    'days': ['2026-12-01'],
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
  await t.pump(const Duration(seconds: 2));
}

Future<void> _openAccount(WidgetTester t) async {
  await t.tap(find.text('マイページ'));
  await _settle(t);
  await t.tap(find.text('アカウント'));
  await _settle(t);
}

/// The whole setup with the fake services, from ようこそ to the home tab.
Future<void> _runSetup(WidgetTester t, {bool agree = true}) async {
  await t.tap(find.text('はじめる'));
  await t.pumpAndSettle();
  await t.tap(find.text('LINE で続ける'));
  await t.pumpAndSettle();
  await t.tap(find.text('男性'));
  await t.pumpAndSettle();
  await t.tap(find.text('あとで'));
  await t.pumpAndSettle();
  if (agree) {
    await t.tap(find.text('健康データの保存と分析に同意する'));
    await t.pump();
    await t.tap(find.text('同意して保存をはじめる'));
  } else {
    await t.tap(find.text('同意せずに進む'));
  }
  await t.pumpAndSettle();
  await t.tap(find.text('ホームへ'));
  await t.pumpAndSettle();
}

void main() {
  tearDown(() => appSettings.restore(const {}));

  group('profile', () {
    test('consent is kept and comes back', () async {
      final kv = MemoryKeyValues();
      final a = await AppState.load(kv);
      final p = Profile.fromJson(a[AppState.profileKey]);
      expect(p.healthConsent, isFalse);
      a.follow(AppState.profileKey, p, p.toJson);
      p.signedIn(SignInMethod.line, Gender.male, healthConsent: true);
      await pumpEventQueue();
      var q = Profile.fromJson((await AppState.load(kv))[AppState.profileKey]);
      expect(q.healthConsent, isTrue);

      p.setHealthConsent(false);
      await pumpEventQueue();
      q = Profile.fromJson((await AppState.load(kv))[AppState.profileKey]);
      expect(q.healthConsent, isFalse);
      expect(q.setupDone, isTrue);
    });

    test('a profile saved before consent was kept reads as not agreed', () {
      final p = Profile.fromJson(
          {'gender': 'male', 'signIn': 'line', 'setupDone': true});
      expect(p.healthConsent, isFalse);
      expect(p.setupDone, isTrue);
    });

    test('sign-out keeps gender and consent; clear keeps nothing', () {
      final p = Profile.fromJson(jsonDecode(_kept) as Map<String, dynamic>);
      p.signOut();
      expect([p.signIn, p.ringName, p.setupDone], [null, null, false]);
      expect([p.gender, p.healthConsent], [Gender.female, true]);
      p.clear();
      expect(p.toJson(), Profile().toJson());
    });
  });

  group('erase', () {
    test('app state: nothing is found afterwards, later writes are kept',
        () async {
      final kv = _phone();
      final a = await AppState.load(kv);
      final p = Profile.fromJson(a[AppState.profileKey]);
      a.follow(AppState.profileKey, p, p.toJson);
      // A write still waiting when the erase starts must not land after.
      p.setGender(Gender.male);
      await eraseEverything(saved: a, forgetInMemory: p.clear);
      expect(kv.values, isEmpty);
      expect(a[AppState.profileKey], isNull);
      final b = await AppState.load(kv);
      for (final k in [
        AppState.profileKey,
        AppState.cycleKey,
        AppState.settingsKey,
      ]) {
        expect(b[k], isNull, reason: k);
      }
      p.signedIn(SignInMethod.line, Gender.male);
      await pumpEventQueue();
      expect(kv.values.keys, [AppState.profileKey]);
    });

    test('a ring that cannot be forgotten: nothing is removed', () async {
      final kv = _phone();
      final a = await AppState.load(kv);
      var deleted = 0, forgot = 0;
      await expectLater(
        eraseEverything(
          saved: a,
          pairing: _PairedRing()..failForget = true,
          deleteRecords: () async => deleted++,
          forgetInMemory: () => forgot++,
        ),
        throwsStateError,
      );
      expect([deleted, forgot], [0, 0]);
      expect(kv.values.length, 3);
      expect(a[AppState.profileKey], isNotNull);
    });

    test('the files on the phone: rows and files are gone', () async {
      sqfliteFfiInit();
      final f = databaseFactoryFfiNoIsolate;
      final before = databaseFactoryOrNull;
      final dir = await Directory.systemTemp.createTemp('erase');
      databaseFactory = f;
      await f.setDatabasesPath(dir.path);
      addTearDown(() async {
        databaseFactory = before;
        await dir.delete(recursive: true);
      });
      File file(String name) => File(p.join(dir.path, name));

      // As the running app has them: all three open.
      final ring = await RingStore.open();
      final day = DateTime(2026, 12, 17);
      await ring.putNight(
          day,
          SleepNight(
              bedtime: DateTime(2026, 12, 16, 23),
              segments: const [SleepSegment(SleepStage.deep, 0, 90)]));
      await ring.putVitals(DayVitals(day: day, steps: 4321));
      await ring.setMeta('last_sync', 'x');
      final workouts = await SqfliteWorkoutStore.open();
      await workouts.add(
          kind: SessionKind.sport,
          sport: 'ヨガ',
          start: day,
          duration: const Duration(minutes: 5));
      final kv = await SqfliteKeyValues.open();
      final saved = await AppState.load(kv);
      const mark = 'MARK-7f3a-MARK';
      saved.save(AppState.profileKey, {'ringName': mark, 'setupDone': true});
      saved.save(AppState.cycleKey, {'note': mark});
      saved.save(AppState.settingsKey, {'note': mark});
      await pumpEventQueue();
      for (final n in ['ring.db', 'workouts.db', 'app.db']) {
        expect(file(n).existsSync(), isTrue, reason: n);
      }
      expect(latin1.decode(file('app.db').readAsBytesSync()), contains(mark));

      final paired = _PairedRing();
      await eraseEverything(
          saved: saved, pairing: paired, deleteRecords: deleteRecordFiles);

      expect(paired.forgotten, 1);
      for (final n in recordFiles) {
        expect(file(n).existsSync(), isFalse, reason: n);
        for (final tail in ['-journal', '-wal', '-shm']) {
          expect(file('$n$tail').existsSync(), isFalse, reason: '$n$tail');
        }
      }
      // Not only unlisted: the values are no longer in the file.
      expect(latin1.decode(file('app.db').readAsBytesSync()),
          isNot(contains(mark)));
      // The app still holds the stores it had open; closing them is safe.
      await workouts.close();
      await ring.close();

      // A fresh start finds nothing.
      final again = await AppState.load(await SqfliteKeyValues.open());
      for (final k in [
        AppState.profileKey,
        AppState.cycleKey,
        AppState.settingsKey,
      ]) {
        expect(again[k], isNull, reason: k);
      }
      expect(Profile.fromJson(again[AppState.profileKey]).setupDone, isFalse);
      final ring2 = await RingStore.open();
      expect(await ring2.nightCount(), 0);
      expect(await ring2.night(day), isNull);
      expect(await ring2.vitals(day), isNull);
      expect(await ring2.meta('last_sync'), isNull);
      final workouts2 = await SqfliteWorkoutStore.open();
      expect(workouts2.all, isEmpty);
      await ring2.close();
      await workouts2.close();
    });
  });

  group('in the app', () {
    final today = DateTime(2026, 12, 12);

    testWidgets('consent: shown on マイページ, changed on its page, kept',
        (t) async {
      final kv = _phone();
      await t.pumpWidget(await startApp(
          real: false, openSaved: () => AppState.load(kv)));
      await _settle(t);
      await t.tap(find.text('マイページ'));
      await _settle(t);
      expect(find.text('同意済み'), findsOneWidget);
      await t.tap(find.text('健康データの利用'));
      await _settle(t);
      expect(find.byType(HealthConsentScreen), findsOneWidget);
      expect(t.widget<Switch>(find.byType(Switch)).value, isTrue);

      await t.tap(find.byType(Switch));
      await _settle(t);
      expect(t.widget<Switch>(find.byType(Switch)).value, isFalse);
      var p = Profile.fromJson((await AppState.load(kv))[AppState.profileKey]);
      expect(p.healthConsent, isFalse);

      await t.tap(find.byKey(const ValueKey('back')));
      await _settle(t);
      expect(find.text('未同意'), findsOneWidget);
      expect(find.text('同意済み'), findsNothing);

      // The row itself gives it again.
      await t.tap(find.text('健康データの利用'));
      await _settle(t);
      await t.tap(find.text('保存と分析に同意'));
      await _settle(t);
      p = Profile.fromJson((await AppState.load(kv))[AppState.profileKey]);
      expect(p.healthConsent, isTrue);
      await _close(t);
    });

    for (final agree in [true, false]) {
      testWidgets('the consent answer of the setup is kept: $agree',
          (t) async {
        t.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
        final kv = MemoryKeyValues();
        final saved = await AppState.load(kv);
        await t.pumpWidget(VoltgenApp(
          ring: MockRingDevice(),
          now: today,
          showSetup: true,
          profile: Profile.fromJson(saved[AppState.profileKey]),
          saved: saved,
          auth: FakeAuthService(delay: const Duration(milliseconds: 10)),
        ));
        await _runSetup(t, agree: agree);
        final p =
            Profile.fromJson((await AppState.load(kv))[AppState.profileKey]);
        expect(p.setupDone, isTrue);
        expect(p.healthConsent, agree);
        await t.tap(find.text('マイページ'));
        await t.pumpAndSettle();
        expect(find.text(agree ? '同意済み' : '未同意'), findsOneWidget);
        await _close(t);
      });
    }

    testWidgets('cancel in either question changes nothing', (t) async {
      final kv = _phone();
      var deleted = 0;
      await t.pumpWidget(await startApp(
          real: false,
          openSaved: () => AppState.load(kv),
          deleteRecords: () async => deleted++));
      await _settle(t);
      await _openAccount(t);
      await t.tap(find.text('ログアウト'));
      await _settle(t);
      expect(find.text('ログアウトしますか？'), findsOneWidget);
      expect(find.text('リングとの接続を解除します。記録はこのスマホに残ります。'), findsOneWidget);
      await t.tap(find.text('キャンセル'));
      await _settle(t);
      await t.tap(find.text('アカウントを削除'));
      await _settle(t);
      expect(find.text('アカウントを削除しますか？'), findsOneWidget);
      expect(find.text('このスマホの記録と設定をすべて消します。元に戻せません。'), findsOneWidget);
      await t.tap(find.text('キャンセル'));
      await _settle(t);
      expect(find.byType(AccountScreen), findsOneWidget);
      expect(deleted, 0);
      expect(kv.values[AppState.profileKey], _kept);
      await _close(t);
    });

    testWidgets(
        'ログアウト: setup again in the same run, records stay, and a '
        'second setup starts clean and ends in the app', (t) async {
      t.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final kv = MemoryKeyValues();
      final saved = await AppState.load(kv);
      final ring = _PairedRing();
      var deleted = 0;
      await t.pumpWidget(VoltgenApp(
        ring: ring,
        now: today,
        showSetup: true,
        profile: Profile.fromJson(saved[AppState.profileKey]),
        saved: saved,
        auth: FakeAuthService(delay: const Duration(milliseconds: 10)),
        ringSetup: FakeRingSetup(),
        deleteRecords: () async => deleted++,
      ));
      // First run: the setup is left on its last page.
      await _runSetup(t);
      expect(find.text('ホーム'), findsOneWidget);
      kv.values[AppState.cycleKey] = '{"kept":true}';

      await _openAccount(t);
      await t.tap(find.text('ログアウト'));
      await t.pumpAndSettle();
      await t.tap(find.text('ログアウト').last);
      await t.pumpAndSettle();

      expect(find.text('はじめる'), findsOneWidget);
      expect(find.text('ホーム'), findsNothing);
      expect(find.byType(AccountScreen), findsNothing);
      expect(ring.forgotten, 1);
      expect(deleted, 0);
      var p = Profile.fromJson((await AppState.load(kv))[AppState.profileKey]);
      expect([p.setupDone, p.signIn], [false, null]);
      expect(kv.values[AppState.cycleKey], '{"kept":true}');
      // Nothing to go back to.
      expect(Navigator.of(t.element(find.text('はじめる'))).canPop(), isFalse);

      // Second run: every question is asked again, from the first page.
      await _runSetup(t, agree: false);
      expect(find.text('ホーム'), findsOneWidget);
      p = Profile.fromJson((await AppState.load(kv))[AppState.profileKey]);
      expect([p.setupDone, p.signIn, p.gender, p.healthConsent],
          [true, SignInMethod.line, Gender.male, false]);

      // And once more, by deleting this time.
      await _openAccount(t);
      await t.tap(find.text('アカウントを削除'));
      await t.pumpAndSettle();
      await t.tap(find.text('削除する'));
      await t.pumpAndSettle();
      expect(find.text('はじめる'), findsOneWidget);
      await _runSetup(t);
      expect(find.text('ホーム'), findsOneWidget);
      await _close(t);
    });

    testWidgets('アカウントを削除: everything kept is gone, setup shows',
        (t) async {
      final kv = _phone();
      var deleted = 0;
      appSettings.setNotice(Notice.battery, false);
      await t.pumpWidget(await startApp(
          real: false,
          openSaved: () => AppState.load(kv),
          deleteRecords: () async => deleted++));
      await _settle(t);
      expect(appSettings.notice(Notice.weekly), isFalse);
      await _openAccount(t);
      await t.tap(find.text('アカウントを削除'));
      await _settle(t);
      await t.tap(find.text('削除する'));
      await _settle(t);

      expect(find.text('はじめる'), findsOneWidget);
      expect(find.text('ホーム'), findsNothing);
      expect(deleted, 1);
      expect(kv.values, isEmpty);
      expect(appSettings.notice(Notice.weekly), isTrue);
      expect(appSettings.notice(Notice.battery), isTrue);
      await t.pump();
      expect(kv.values, isEmpty);

      // The next launch is a first launch.
      await _close(t);
      await t.pumpWidget(await startApp(
          real: false, openSaved: () => AppState.load(kv)));
      await t.pump();
      expect(find.text('はじめる'), findsOneWidget);
      await _close(t);
    });

    testWidgets('a delete that fails says so and keeps the account',
        (t) async {
      final kv = _phone();
      await t.pumpWidget(await startApp(
          real: false,
          openSaved: () => AppState.load(kv),
          deleteRecords: () async => throw StateError('disk')));
      await _settle(t);
      await _openAccount(t);
      await t.tap(find.text('アカウントを削除'));
      await _settle(t);
      await t.tap(find.text('削除する'));
      await _settle(t);
      expect(find.text('削除できませんでした'), findsOneWidget);
      expect(find.byType(AccountScreen), findsOneWidget);
      expect(kv.values[AppState.profileKey], _kept);
      expect(kv.values.length, 3);
      await t.pump(const Duration(seconds: 3));
      await _close(t);
    });
  });

  group('with a real ring', () {
    const methods = MethodChannel(QcRingDevice.channelName);
    const events = EventChannel('${QcRingDevice.channelName}/events');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    late List<String> calls;
    String? bound;

    setUp(() {
      calls = [];
      bound = null;
      messenger.setMockMethodCallHandler(methods, (call) async {
        calls.add(call.method);
        switch (call.method) {
          case 'boundId':
            return bound;
          case 'forget':
            bound = null;
        }
        return null;
      });
      messenger.setMockStreamHandler(
          events, MockStreamHandler.inline(onListen: (_, _) {}));
    });
    tearDown(() {
      messenger.setMockMethodCallHandler(methods, null);
      messenger.setMockStreamHandler(events, null);
    });

    /// Hands out rings on stores opened beforehand: the app opens them
    /// while the test clock stands still.
    Future<Future<QcRingDevice> Function()> opener(
        WidgetTester t, List<QcRingDevice> made) async {
      sqfliteFfiInit();
      final stores = (await t.runAsync(() async => [
            for (var i = 0; i < 2; i++)
              await RingStore.open(
                  factory: databaseFactoryFfiNoIsolate,
                  path: inMemoryDatabasePath),
          ]))!;
      return () async {
        final ring = QcRingDevice(
            store: stores[made.length], platform: RingPlatform.android);
        made.add(ring);
        return ring;
      };
    }

    testWidgets('setup done and no ring bound: the app, not the setup',
        (t) async {
      final kv = _phone();
      final made = <QcRingDevice>[];
      await t.pumpWidget(await startApp(
          real: true,
          openSaved: () => AppState.load(kv),
          openRing: await opener(t, made)));
      await _settle(t);
      expect(find.text('ホーム'), findsOneWidget);
      expect(find.text('はじめる'), findsNothing);
      expect(made.length, 1);
      await _close(t);
    });

    testWidgets('setup never finished: the setup, ring bound or not',
        (t) async {
      bound = 'AA:BB';
      final made = <QcRingDevice>[];
      await t.pumpWidget(await startApp(
          real: true,
          openSaved: () async => AppState.empty(),
          openRing: await opener(t, made)));
      await t.pump();
      expect(find.text('はじめる'), findsOneWidget);
      await _close(t);
    });

    testWidgets('削除 forgets the ring and opens it again on a new store',
        (t) async {
      bound = 'AA:BB';
      final kv = _phone();
      final made = <QcRingDevice>[];
      var deleted = 0;
      await t.pumpWidget(await startApp(
          real: true,
          openSaved: () => AppState.load(kv),
          openRing: await opener(t, made),
          deleteRecords: () async => deleted++));
      await _settle(t);
      await _openAccount(t);
      await t.tap(find.text('アカウントを削除'));
      await _settle(t);
      await t.tap(find.text('削除する'));
      await _settle(t);
      expect(find.text('はじめる'), findsOneWidget);
      expect(calls, contains('forget'));
      expect(bound, isNull);
      expect(deleted, 1);
      expect(kv.values, isEmpty);
      expect(made.length, 2);
      await _close(t);
    });

    testWidgets('ログアウト forgets the ring and keeps the records',
        (t) async {
      bound = 'AA:BB';
      final kv = _phone();
      final made = <QcRingDevice>[];
      var deleted = 0;
      await t.pumpWidget(await startApp(
          real: true,
          openSaved: () => AppState.load(kv),
          openRing: await opener(t, made),
          deleteRecords: () async => deleted++));
      await _settle(t);
      await _openAccount(t);
      await t.tap(find.text('ログアウト'));
      await _settle(t);
      await t.tap(find.text('ログアウト').last);
      await _settle(t);
      expect(find.text('はじめる'), findsOneWidget);
      expect(bound, isNull);
      expect(deleted, 0);
      expect(made.length, 1);
      expect(kv.values.keys.toSet(),
          {AppState.profileKey, AppState.cycleKey, AppState.settingsKey});
      // The next launch shows the setup, not the app.
      final p =
          Profile.fromJson((await AppState.load(kv))[AppState.profileKey]);
      expect(p.setupDone, isFalse);
      await _close(t);
    });
  });

  group('layout', () {
    Profile email() => Profile(
        gender: Gender.female,
        signIn: SignInMethod.email,
        setupDone: true,
        healthConsent: true);
    final pages = <String, Widget Function()>{
      'me': () => Scaffold(
          body: MeScreen(
              ring: MockRingDevice(),
              profile: email(),
              settings: AppSettings())),
      'account': () => AccountScreen(profile: email()),
      'consent': () => HealthConsentScreen(profile: email()),
    };
    for (final scale in [1.0, 1.3, 2.0]) {
      for (final e in pages.entries) {
        testWidgets('${e.key} fits 320 pt at x$scale', (t) async {
          t.view.physicalSize = const Size(320, 568);
          t.view.devicePixelRatio = 1;
          t.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(t.view.reset);
          addTearDown(t.platformDispatcher.clearAllTestValues);
          await t.pumpWidget(MaterialApp(home: e.value()));
          await t.pump(const Duration(seconds: 1));
          expect(t.takeException(), isNull);
          if (e.key == 'account') {
            for (final row in ['ログアウト', 'アカウントを削除']) {
              await t.tap(find.text(row));
              await t.pump(const Duration(seconds: 1));
              expect(t.takeException(), isNull, reason: row);
              await t.tap(find.text('キャンセル'));
              await t.pump(const Duration(seconds: 1));
            }
          }
          await _close(t);
        });
      }
    }

    testWidgets('マイページ rows at x1.0: one height, values whole', (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(home: pages['me']!()));
      await t.pump(const Duration(seconds: 1));
      double rowHeight(String label) => t
          .getSize(find
              .ancestor(of: find.text(label), matching: find.byType(Row))
              .first)
          .height;
      double pad(String label) => t
          .getSize(find
              .ancestor(of: find.text(label), matching: find.byType(Padding))
              .first)
          .height;
      for (final l in ['健康モニタリング', '健康データの利用', 'アカウント', '性別']) {
        expect(pad(l), 54, reason: l);
        expect(rowHeight(l), 34, reason: l);
      }
      // Nothing is cut at the normal size.
      for (final v in ['メールアドレス', '同意済み', '女性']) {
        final text = t.renderObject<RenderParagraph>(find.text(v));
        expect(text.didExceedMaxLines, isFalse, reason: v);
      }
      await _close(t);
    });

    testWidgets('the confirm buttons keep one line at 320 pt x1.3', (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      t.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearAllTestValues);
      await t.pumpWidget(MaterialApp(home: pages['account']!()));
      await t.tap(find.text('ログアウト'));
      await t.pump(const Duration(seconds: 1));
      final one = t.getSize(find.text('ログアウトしますか？')).height;
      for (final b in [find.text('ログアウト').last, find.text('キャンセル')]) {
        expect(t.getSize(b).height, lessThan(one * 1.2));
      }
      await _close(t);
    });
  });
}
