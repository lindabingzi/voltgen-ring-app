import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voltgen_ring/main.dart';
import 'package:voltgen_ring/profile.dart';
import 'package:voltgen_ring/ring/cycle.dart';
import 'package:voltgen_ring/ring/cycle_store.dart';
import 'package:voltgen_ring/ring/models.dart';
import 'package:voltgen_ring/ring/ring_device.dart';
import 'package:voltgen_ring/screens/me_screen.dart';
import 'package:voltgen_ring/screens/onboarding/setup_services.dart';
import 'package:voltgen_ring/screens/settings/settings_state.dart';
import 'package:voltgen_ring/store/app_state.dart';

/// Writes land after a delay that differs per call, like a slow disk.
class _SlowKv implements KeyValues {
  _SlowKv(this.delays);
  final List<Duration> delays;
  final values = <String, String>{};
  var _n = 0;

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    await Future<void>.delayed(delays[_n++ % delays.length]);
    values[key] = value;
  }

  @override
  Future<void> clear() async => values.clear();
}

class _CountingKv extends MemoryKeyValues {
  final writes = <String>[];
  @override
  Future<void> write(String key, String value) {
    writes.add(key);
    return super.write(key, value);
  }
}

void main() {
  final today = DateTime(2026, 12, 18);

  group('profile', () {
    test('a second setup without a name drops the old ring name', () {
      final p = Profile()
        ..signedIn(SignInMethod.line, Gender.female, ringName: 'Mochi');
      p.signedIn(SignInMethod.line, Gender.female);
      expect(p.ringName, isNull);
    });

    test('a saved name of only spaces reads as no name', () {
      expect(Profile.fromJson({'ringName': '   '}).ringName, isNull);
      expect(Profile.fromJson({'ringName': ''}).ringName, isNull);
      expect(Profile.fromJson({'ringName': ' Mochi '}).ringName, 'Mochi');
    });

    test('odd saved values do not throw', () {
      final p = Profile.fromJson({
        'gender': 3,
        'signIn': ['x'],
        'ringName': 5,
        'setupDone': 'true',
        'later': {'a': 1},
      });
      expect(p.gender, isNull);
      expect(p.signIn, isNull);
      expect(p.ringName, isNull);
      expect(p.setupDone, isFalse);
    });
  });

  group('writes', () {
    test('two quick changes: the later one is what stays', () async {
      final kv = _SlowKv(const [
        Duration(milliseconds: 30),
        Duration(milliseconds: 5),
      ]);
      final a = await AppState.load(kv);
      final p = Profile();
      a.follow(AppState.profileKey, p, p.toJson);
      p.setGender(Gender.female);
      p.setGender(Gender.male);
      await Future<void>.delayed(const Duration(milliseconds: 80));
      final b = await AppState.load(kv);
      expect(Profile.fromJson(b[AppState.profileKey]).gender, Gender.male);
    });

    test('gender back and forth writes once per change', () async {
      final kv = _CountingKv();
      final a = await AppState.load(kv);
      final p = Profile();
      a.follow(AppState.profileKey, p, p.toJson);
      p.setGender(Gender.female);
      p.setGender(Gender.male);
      p.setGender(Gender.male);
      p.setGender(Gender.female);
      await Future<void>.delayed(Duration.zero);
      expect(kv.writes.length, 3);
    });
  });

  group('cycle', () {
    test('odd saved values do not throw', () {
      final c = CycleStore(null, today: today)
        ..restore({
          'seed': 5,
          'cycleLength': 28.5,
          'periodLength': '5',
          'manual': 'yes',
          'recorded': {'a': 1},
          'hideOnHome': 1,
          'lock': null,
        });
      expect(c.hasData, isFalse);
      expect(c.cycleLength, 28);
      expect(c.periodLength, 5);
      expect(c.lock, isFalse);
    });

    test('days keep their calendar date whatever form they were saved in',
        () {
      final c = CycleStore(null, today: today)
        ..restore({
          'recorded': [
            '2026-11-01',
            '2026-11-02T23:30:00',
            '2026-11-03T00:00:00Z',
            '2026-11-03',
          ],
        });
      expect(c.isRecorded(DateTime(2026, 11, 1)), isTrue);
      expect(c.isRecorded(DateTime(2026, 11, 2)), isTrue);
      expect(c.isRecorded(DateTime(2026, 11, 3)), isTrue);
      expect(c.starts, [DateTime(2026, 11, 1)]);
      expect((c.toJson()['recorded'] as List).length, 3);
    });

    testWidgets('what she recorded wins over the seed on a later launch',
        (t) async {
      final kv = MemoryKeyValues();
      final first = await AppState.load(kv);
      final seed = CycleInfo(lastStart: DateTime(2026, 12, 2));
      await t.pumpWidget(VoltgenApp(
          ring: MockRingDevice(), now: today, cycle: seed, saved: first));
      await t.pump(const Duration(seconds: 1));
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 2));
      // Nothing changed, nothing written: the seed is not her record.
      expect(kv.values[AppState.cycleKey], isNull);

      final s = CycleStore(null, today: today);
      first.follow(AppState.cycleKey, s, s.toJson);
      s.toggle(DateTime(2026, 12, 10), today: today);
      final second = await AppState.load(kv);
      final r = CycleStore(seed, today: today)
        ..restore(second[AppState.cycleKey]);
      expect(r.starts, [DateTime(2026, 12, 10)]);
    });

    testWidgets('a new day keeps the same cycle store and writes once',
        (t) async {
      final kv = _CountingKv();
      final saved = await AppState.load(kv);
      final p = Profile(gender: Gender.female, setupDone: true);
      Widget shell(DateTime day) => MaterialApp(
          home: Shell(
              ring: MockRingDevice(), today: day, profile: p, saved: saved));
      await t.pumpWidget(shell(today));
      await t.pump(const Duration(seconds: 1));
      await t.pumpWidget(shell(today.add(const Duration(days: 1))));
      await t.pump(const Duration(seconds: 1));
      p.setGender(Gender.male);
      await t.pump(const Duration(seconds: 1));
      p.setGender(Gender.female);
      await t.pump(const Duration(seconds: 1));
      expect(kv.writes.where((k) => k == AppState.cycleKey), isEmpty);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 2));
    });
  });

  group('settings', () {
    test('odd saved values do not throw', () {
      final s = AppSettings()
        ..restore({
          'monitor': {'heartRate': 5, 'later': 'x'},
          'notice': ['weekly'],
        });
      expect(s.monitor(Monitor.heartRate), Monitor.heartRate.initial);
      expect(s.notice(Notice.weekly), Notice.weekly.initial);
    });
  });

  group('ring name on a small phone with large text', () {
    for (final name in [
      'あ' * 10,
      'W' * 10,
      '👨‍👩‍👧‍👦' * 10,
      'Supercalifragilisticexpialidocious ring of mine',
    ]) {
      for (final scale in [1.0, 1.3, 2.0]) {
        testWidgets('マイページ: "$name" x$scale', (t) async {
          t.view.physicalSize = const Size(320, 568);
          t.view.devicePixelRatio = 1;
          t.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(t.view.reset);
          addTearDown(t.platformDispatcher.clearAllTestValues);
          final p = Profile(
              gender: Gender.female,
              signIn: SignInMethod.apple,
              ringName: name,
              setupDone: true);
          await t.pumpWidget(MaterialApp(
              home: Scaffold(
                  body: MeScreen(
                      ring: MockRingDevice(),
                      profile: p,
                      settings: AppSettings()))));
          await t.pump(const Duration(seconds: 1));
          expect(t.takeException(), isNull);
        });

        testWidgets('home offline card: "$name" x$scale', (t) async {
          t.view.physicalSize = const Size(320, 568);
          t.view.devicePixelRatio = 1;
          t.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(t.view.reset);
          addTearDown(t.platformDispatcher.clearAllTestValues);
          final p = Profile(
              gender: Gender.female,
              signIn: SignInMethod.apple,
              ringName: name,
              setupDone: true);
          await t.pumpWidget(VoltgenApp(
              ring: MockRingDevice(
                  initial: const RingStatus(link: RingLink.disconnected)),
              now: today,
              profile: p));
          await t.pump(const Duration(seconds: 1));
          expect(find.textContaining('とつながっていません'), findsOneWidget);
          expect(t.takeException(), isNull);
          await t.pumpWidget(const SizedBox());
          await t.pump(const Duration(seconds: 2));
        });
      }
    }
  });

  testWidgets('a returning account: gender, sign-in and ring name are kept',
      (t) async {
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final kv = MemoryKeyValues();
    final saved = await AppState.load(kv);
    final p = Profile.fromJson(saved[AppState.profileKey]);
    await t.pumpWidget(VoltgenApp(
      ring: MockRingDevice(),
      now: today,
      showSetup: true,
      profile: p,
      saved: saved,
      auth: FakeAuthService(delay: const Duration(milliseconds: 10)),
      ringSetup: FakeRingSetup(
        findAfter: const Duration(milliseconds: 100),
        step: const Duration(milliseconds: 10),
      ),
    ));
    await t.tap(find.text('はじめる'));
    await t.pumpAndSettle();
    await t.tap(find.text('メールアドレスで続ける'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'back@example.com');
    await t.pump();
    await t.tap(find.text('確認コードを送る'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('code-field')), '123456');
    await t.pump();
    await t.tap(find.text('確認して続ける'));
    await t.pumpAndSettle();
    expect(find.text('おかえりなさい'), findsOneWidget);
    await t.tap(find.text('リングとつなぐ'));
    await t.pumpAndSettle();
    await t.tap(find.text('許可する'));
    await t.pumpAndSettle();
    await t.pump(const Duration(milliseconds: 200));
    await t.pumpAndSettle();
    await t.tap(find.text('A1F3'));
    await t.pumpAndSettle();
    await t.tap(find.text('このまま使う'));
    await t.pumpAndSettle();
    await t.tap(find.text('次へ'));
    await t.pumpAndSettle();
    await t.tap(find.text('ホームへ'));
    await t.pumpAndSettle();

    final again = Profile.fromJson(
        (await AppState.load(kv))[AppState.profileKey]);
    expect(again.setupDone, isTrue);
    expect(again.gender, Gender.male);
    expect(again.signIn, SignInMethod.email);
    expect(again.ringName, 'ルナ');
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 2));
  });
}
