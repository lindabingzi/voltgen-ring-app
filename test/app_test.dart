// The app as it runs: main's root widget on the mock ring, the tab shell,
// every pushed page, the flows that save, the cycle lock, notices and
// leaving the account.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voltgen_ring/app/app_model.dart';
import 'package:voltgen_ring/app/pages/me_pages.dart';
import 'package:voltgen_ring/app/pages/mv_pages.dart';
import 'package:voltgen_ring/app/pages/sh_pages.dart';
import 'package:voltgen_ring/app/routes.dart';
import 'package:voltgen_ring/app/shell.dart';
import 'package:voltgen_ring/device_auth.dart';
import 'package:voltgen_ring/main.dart';
import 'package:voltgen_ring/notify/notifier.dart';
import 'package:voltgen_ring/profile.dart';
import 'package:voltgen_ring/ring/cycle.dart';
import 'package:voltgen_ring/ring/ring_device.dart';
import 'package:voltgen_ring/setup/setup_services.dart';
import 'package:voltgen_ring/store/app_state.dart';
import 'package:voltgen_ring/store/settings.dart';
import 'package:voltgen_ring/store/workout_store.dart';
import 'package:voltgen_ring/ui/screens/me/cycle.dart';
import 'package:voltgen_ring/ui/screens/me/me.dart';
import 'package:voltgen_ring/ui/screens/mv/sport.dart';
import 'package:voltgen_ring/ui/screens/sh/kiroku_states.dart';
import 'package:voltgen_ring/ui/screens/sleep_day.dart';
import 'package:voltgen_ring/ui/screens/today.dart';
import 'package:voltgen_ring/ui/widgets/me_settings.dart';
import 'package:voltgen_ring/ui/widgets/tab_bar.dart';

import 'support/phone.dart';

final today = DateTime(2026, 12, 18, 9);

class _Auth implements DeviceAuth {
  bool allow = true, has = true;
  int asked = 0;

  @override
  Future<bool> available() async => has;

  @override
  Future<bool> authenticate(String reason) async {
    asked++;
    return allow;
  }
}

Future<void> _settle(WidgetTester t) async {
  await t.pump();
  await t.pump(const Duration(seconds: 1));
  await t.pump(const Duration(seconds: 1));
}

Future<void> _close(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 4));
}

Future<(Profile, WorkoutStore)> _app(
  WidgetTester t, {
  Gender gender = Gender.male,
  CycleInfo? cycle,
  AppState? saved,
}) async {
  await usePhone(t);
  final p = Profile(
    gender: gender,
    signIn: SignInMethod.line,
    ringName: 'ルナ',
    setupDone: true,
  );
  final store = MemoryWorkoutStore();
  await t.pumpWidget(
    VoltgenApp(
      ring: MockRingDevice(),
      now: today,
      profile: p,
      cycle: cycle,
      saved: saved,
      workouts: store,
    ),
  );
  await _settle(t);
  return (p, store);
}

BuildContext _shell(WidgetTester t) =>
    t.element(find.byType(AppShell, skipOffstage: false));

AppModel _model(WidgetTester t) => AppScope.read(_shell(t));

void main() {
  tearDown(() {
    appSettings.restore(const {});
    appNotifier = null;
  });

  testWidgets('startApp: the root widget opens on ホーム with the mock ring', (
    t,
  ) async {
    await usePhone(t);
    final kv = MemoryKeyValues()
      ..values[AppState.profileKey] =
          '{"gender":"female","signIn":"line","setupDone":true}';
    await t.pumpWidget(
      await startApp(real: false, openSaved: () => AppState.load(kv)),
    );
    await _settle(t);
    expect(find.byType(TodayView), findsOneWidget);
    expect(t.widget<VTabBar>(find.byType(VTabBar)).female, isTrue);
    expect(t.takeException(), isNull);
    await _close(t);
  });

  for (final g in Gender.values) {
    testWidgets('${g.name}: the four tabs switch and keep their bar', (
      t,
    ) async {
      await _app(t, gender: g);
      final views = {
        '睡眠': SleepDayView,
        '運動＆休憩': SportView,
        'マイページ': MeView,
        'ホーム': TodayView,
      };
      for (final e in views.entries) {
        await t.tap(find.text(e.key).last);
        await _settle(t);
        expect(find.byType(e.value), findsOneWidget, reason: e.key);
        expect(
          t.widget<VTabBar>(find.byType(VTabBar)).female,
          g == Gender.female,
        );
        expect(t.takeException(), isNull, reason: e.key);
      }
      await _close(t);
    });

    testWidgets('${g.name}: every page opens and goes back', (t) async {
      await _app(
        t,
        gender: g,
        cycle: CycleInfo(lastStart: DateTime(2026, 12, 3)),
      );
      const pages = [
        'Weekly',
        'Detail',
        'DetailSteps',
        'AllData',
        'Ring',
        'Monitoring',
        'HeartRate',
        'NotifySettings',
        'DataAI',
        'Login',
        'Gender',
        'Help',
        'OnbName',
        'SportList',
        'IwIntro',
        'RelaxStart',
        'Cycle',
      ];
      for (final name in pages) {
        final nav = t.state<NavigatorState>(find.byType(Navigator));
        openScreen(_shell(t), g == Gender.female ? 'F$name' : name);
        await _settle(t);
        expect(t.takeException(), isNull, reason: name);
        expect(nav.canPop(), isTrue, reason: '$name was not pushed');
        nav.pop();
        await _settle(t);
        expect(nav.canPop(), isFalse, reason: name);
      }
      await _close(t);
    });
  }

  testWidgets('睡眠: 週 and 月 from the tab, and a night from the week', (t) async {
    await _app(t);
    _model(t).shell!.showSleep(1);
    await _settle(t);
    expect(find.byType(SleepWeekView), findsOneWidget);
    _model(t).shell!.showSleep(2);
    await _settle(t);
    expect(find.byType(SleepMonthView), findsOneWidget);
    openScreen(_shell(t), 'Kiroku@2026-12-15');
    await _settle(t);
    expect(find.byType(SleepDayView), findsOneWidget);
    await _close(t);
  });

  testWidgets('a recorded sport is saved, listed and opens again', (t) async {
    final (_, store) = await _app(t);
    await t.tap(find.text('運動＆休憩'));
    await _settle(t);
    openScreen(_shell(t), 'SportList');
    await _settle(t);
    await t.tap(find.text('ヨガ').first);
    await _settle(t);
    await t.pump(const Duration(seconds: 63));
    await t.longPress(find.text('長押しで終了'));
    await _settle(t);
    expect(store.all, hasLength(1));
    expect(store.all.single.sport, 'ヨガ');
    expect(store.all.single.kind, SessionKind.sport);
    expect(store.all.single.seconds, greaterThanOrEqualTo(65));
    expect(find.byType(SportDonePage), findsOneWidget);
    await t.tap(find.text('運動＆休憩に戻る'));
    await _settle(t);
    expect(find.byType(SportView), findsOneWidget);
    expect(find.text('ヨガ'), findsOneWidget);
    await t.tap(find.text('ヨガ'));
    await _settle(t);
    expect(find.byType(SavedSportPage), findsOneWidget);
    await _close(t);
  });

  testWidgets('under a minute is not saved, and the result says so', (t) async {
    final (_, store) = await _app(t);
    openScreen(_shell(t), 'SportList');
    await _settle(t);
    await t.tap(find.text('ヨガ').first);
    await _settle(t);
    await t.pump(const Duration(seconds: 20));
    await t.longPress(find.text('長押しで終了'));
    await _settle(t);
    expect(store.all, isEmpty);
    expect(find.text('1 分未満は保存されません。'), findsOneWidget);
    await _close(t);
  });

  testWidgets('back while recording asks; 続ける stays, 破棄する saves nothing', (
    t,
  ) async {
    final (_, store) = await _app(t);
    openScreen(_shell(t), 'SportList');
    await _settle(t);
    await t.tap(find.text('ヨガ').first);
    await _settle(t);
    await t.pump(const Duration(minutes: 2));
    final nav = t.state<NavigatorState>(find.byType(Navigator));
    nav.maybePop();
    await _settle(t);
    expect(find.text('記録を破棄しますか？'), findsOneWidget);
    await t.tap(find.text('続ける'));
    await _settle(t);
    expect(find.text('長押しで終了'), findsOneWidget);
    nav.maybePop();
    await _settle(t);
    await t.tap(find.text('破棄する'));
    await _settle(t);
    expect(find.text('長押しで終了'), findsNothing);
    expect(store.all, isEmpty);
    await _close(t);
  });

  testWidgets('an interval walk is saved with the time walked', (t) async {
    final (_, store) = await _app(t);
    openScreen(_shell(t), 'IwIntro');
    await _settle(t);
    await t.tap(find.text('はじめる'));
    await t.pump();
    await t.pump(const Duration(seconds: 3));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(minutes: 1));
    }
    await t.tap(find.text('一時停止'));
    await t.pump();
    await t.tap(find.text('終了する'));
    await _settle(t);
    expect(store.all, hasLength(1));
    expect(store.all.single.kind, SessionKind.intervalWalk);
    expect(store.all.single.seconds, closeTo(360, 2));
    await _close(t);
  });

  group('cycle lock', () {
    late DeviceAuth real;
    late _Auth auth;
    setUp(() {
      real = deviceAuth;
      deviceAuth = auth = _Auth();
    });
    tearDown(() => deviceAuth = real);

    testWidgets('locked: the device is asked; a refusal keeps it closed', (
      t,
    ) async {
      await _app(
        t,
        gender: Gender.female,
        cycle: CycleInfo(lastStart: DateTime(2026, 12, 3)),
      );
      _model(t).cycle!.lock = true;
      auth.allow = false;
      openScreen(_shell(t), 'Cycle');
      await _settle(t);
      expect(auth.asked, 1);
      expect(find.byType(CycleView), findsNothing);

      auth.allow = true;
      openScreen(_shell(t), 'Cycle');
      await _settle(t);
      expect(find.byType(CycleView), findsOneWidget);

      // Leaving the app closes it again.
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await _settle(t);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await _settle(t);
      expect(find.byType(CycleView), findsNothing);
      await _close(t);
    });

    testWidgets('no passcode on the device: stays closed and says why', (
      t,
    ) async {
      await _app(
        t,
        gender: Gender.female,
        cycle: CycleInfo(lastStart: DateTime(2026, 12, 3)),
      );
      _model(t).cycle!.lock = true;
      auth
        ..allow = false
        ..has = false;
      openScreen(_shell(t), 'Cycle');
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      expect(find.text('端末のパスコードを設定してください。'), findsOneWidget);
      expect(find.byType(CycleView), findsNothing);
      await _close(t);
    });

    testWidgets('today\'s period is recorded and kept', (t) async {
      final kv = MemoryKeyValues();
      final saved = await AppState.load(kv);
      await _app(t, gender: Gender.female, saved: saved);
      openScreen(_shell(t), 'Cycle');
      await _settle(t);
      await t.tap(find.text('今日、生理がきた'));
      await _settle(t);
      expect(_model(t).cycle!.hasData, isTrue);
      final again = await AppState.load(kv);
      expect(again[AppState.cycleKey]?['recorded'], isNotEmpty);
      await _close(t);
    });
  });

  testWidgets('a past day: light bleeding, then a period, then nothing', (
    t,
  ) async {
    final kv = MemoryKeyValues();
    final saved = await AppState.load(kv);
    await _app(
      t,
      gender: Gender.female,
      cycle: CycleInfo(lastStart: DateTime(2026, 12, 3)),
      saved: saved,
    );
    final sem = t.ensureSemantics();
    openScreen(_shell(t), 'Cycle');
    await _settle(t);
    final store = _model(t).cycle!;
    final day = DateTime(2026, 12, 14);
    Future<void> mark(String label) async {
      await t.tap(find.bySemanticsLabel('12月14日'));
      await _settle(t);
      await t.tap(find.text(label).last); // the sheet's row
      await _settle(t);
    }

    await mark('少量の出血');
    expect([store.isSpotted(day), store.isRecorded(day)], [true, false]);
    await mark('生理');
    expect([store.isSpotted(day), store.isRecorded(day)], [false, true]);
    final again = await AppState.load(kv);
    expect(again[AppState.cycleKey]?['recorded'], contains('2026-12-14'));
    await mark('記録しない');
    expect([store.isSpotted(day), store.isRecorded(day)], [false, false]);
    // Days ahead cannot be tapped.
    expect(find.bySemanticsLabel('12月20日'), findsNothing);
    expect(t.takeException(), isNull);
    sem.dispose();
    await _close(t);
  });

  testWidgets('a weekly notice opens 今週のまとめ', (t) async {
    final n = FakeNotifier(allowed: true);
    appNotifier = n;
    await _app(t);
    n.tap(NoticeKind.weekly);
    await _settle(t);
    expect(find.byType(WeeklyPage), findsOneWidget);
    await _close(t);
  });

  testWidgets('通知 switches change the settings', (t) async {
    appNotifier = FakeNotifier(allowed: true);
    await _app(t);
    final before = appSettings.notice(Notice.weekly);
    openScreen(_shell(t), 'NotifySettings');
    await _settle(t);
    expect(find.byType(NotifyPage), findsOneWidget);
    // The first switch is 今週のまとめ.
    await t.tap(find.byType(MeSwitch).first);
    await _settle(t);
    expect(appSettings.notice(Notice.weekly), !before);
    await _close(t);
  });

  testWidgets('ログアウト: confirmed, the setup starts again', (t) async {
    final (p, _) = await _app(t);
    await t.tap(find.text('マイページ'));
    await _settle(t);
    await t.tap(find.text('アカウント'));
    await _settle(t);
    expect(find.byType(AccountEntryPage), findsOneWidget);
    await t.tap(find.text('ログアウト'));
    await _settle(t);
    expect(find.text('ログアウトしますか？'), findsOneWidget);
    await t.tap(find.text('ログアウト').last);
    await _settle(t);
    expect(find.text('はじめる'), findsOneWidget);
    expect(p.signIn, isNull);
    expect(p.setupDone, isFalse);
    await _close(t);
  });

  testWidgets('setup with a ring: named, agreed, home in her look', (t) async {
    await usePhone(t);
    final kv = MemoryKeyValues();
    final saved = await AppState.load(kv);
    final p = Profile.fromJson(saved[AppState.profileKey]);
    await t.pumpWidget(
      VoltgenApp(
        ring: MockRingDevice(),
        now: today,
        showSetup: true,
        profile: p,
        saved: saved,
        workouts: MemoryWorkoutStore(),
        auth: FakeAuthService(delay: const Duration(milliseconds: 10)),
        ringSetup: FakeRingSetup(
          findAfter: const Duration(milliseconds: 100),
          step: const Duration(milliseconds: 10),
        ),
      ),
    );
    Future<void> step(String text) async {
      await t.tap(find.text(text).first);
      await t.pump(const Duration(seconds: 1));
      await t.pump(const Duration(seconds: 1));
    }

    await step('はじめる');
    await step('LINE で続ける');
    await step('女性');
    await step('許可する');
    await t.pump(const Duration(seconds: 1));
    await step('A1F3');
    await t.enterText(find.byType(TextField), 'ミント');
    await t.pump();
    await step('この名前にする');
    await step('健康データの保存と分析に同意する');
    await step('同意して保存をはじめる');
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    await step('次へ');
    await step('ホームへ');
    expect(find.byType(TodayView), findsOneWidget);
    expect(t.widget<VTabBar>(find.byType(VTabBar)).female, isTrue);
    expect(
      [
        p.gender,
        p.signIn,
        p.ringName,
        p.ringSerial,
        p.healthConsent,
        p.setupDone,
      ],
      [Gender.female, SignInMethod.line, 'ミント', 'A1F3', true, true],
    );
    await _close(t);
  });

  testWidgets('fitness check: 3 minutes, then the walk can start', (t) async {
    await _app(t);
    openScreen(_shell(t), 'IwIntro');
    await _settle(t);
    await t.tap(find.text('あなたの心拍数の目安'));
    await _settle(t);
    await t.tap(find.text('はじめる'));
    await _settle(t);
    for (var i = 0; i < 4; i++) {
      await t.pump(const Duration(minutes: 1));
    }
    await _settle(t);
    expect(find.text('メリハリウォークをはじめる'), findsOneWidget);
    await t.tap(find.text('あとで'));
    await _settle(t);
    expect(find.text('メリハリウォークをはじめる'), findsNothing);
    expect(t.takeException(), isNull);
    await _close(t);
  });

  testWidgets('relax: start, end early, the result closes to the tab', (
    t,
  ) async {
    final (_, store) = await _app(t);
    openScreen(_shell(t), 'RelaxStart');
    await _settle(t);
    await t.tap(find.text('はじめる'));
    await _settle(t);
    await t.pump(const Duration(seconds: 30));
    await t.tap(find.text('おわる'));
    await _settle(t);
    expect(find.byType(RelaxResultPage), findsOneWidget);
    // Not a workout: nothing is saved, as before.
    expect(store.all, isEmpty);
    await t.tap(find.text('とじる'));
    await _settle(t);
    expect(find.byType(RelaxResultPage), findsNothing);
    await _close(t);
  });

  testWidgets('pages pushed on the shell see the app model', (t) async {
    await _app(t);
    final ctx = _shell(t);
    Navigator.of(ctx).push(pushRoute<void>(const RelaxStartPage()));
    await _settle(t);
    expect(AppScope.read(t.element(find.byType(RelaxStartPage))).watcher, 'ルナ');
    await _close(t);
  });
}
