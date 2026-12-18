import 'dart:async';
import 'dart:ui' show SemanticsAction, Tristate;

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voltgen_ring/main.dart';
import 'package:voltgen_ring/profile.dart';
import 'package:voltgen_ring/ring/activity.dart';
import 'package:voltgen_ring/ring/cycle.dart';
import 'package:voltgen_ring/ring/cycle_store.dart';
import 'package:voltgen_ring/ring/models.dart';
import 'package:voltgen_ring/ring/ring_device.dart';
import 'package:voltgen_ring/screens/activity/interval_walk.dart';
import 'package:voltgen_ring/screens/activity/record_workout.dart';
import 'package:voltgen_ring/screens/activity/relax.dart';
import 'package:voltgen_ring/screens/activity/workout_detail.dart';
import 'package:voltgen_ring/screens/activity_screen.dart';
import 'package:voltgen_ring/screens/cycle_screen.dart';
import 'package:voltgen_ring/screens/detail/all_data_screen.dart';
import 'package:voltgen_ring/screens/detail/metric_detail_screen.dart';
import 'package:voltgen_ring/screens/detail/metrics.dart';
import 'package:voltgen_ring/screens/home_screen.dart';
import 'package:voltgen_ring/screens/me_screen.dart';
import 'package:voltgen_ring/screens/onboarding/bluetooth_screen.dart';
import 'package:voltgen_ring/screens/onboarding/code_screen.dart';
import 'package:voltgen_ring/screens/onboarding/consent_screen.dart';
import 'package:voltgen_ring/screens/onboarding/contact_screen.dart';
import 'package:voltgen_ring/screens/onboarding/done_screen.dart';
import 'package:voltgen_ring/screens/onboarding/gender_screen.dart';
import 'package:voltgen_ring/screens/onboarding/login_screen.dart';
import 'package:voltgen_ring/screens/onboarding/name_screen.dart';
import 'package:voltgen_ring/screens/onboarding/search_screen.dart';
import 'package:voltgen_ring/screens/onboarding/select_screen.dart';
import 'package:voltgen_ring/screens/onboarding/setup_flow.dart';
import 'package:voltgen_ring/screens/onboarding/setup_services.dart';
import 'package:voltgen_ring/screens/onboarding/welcome_back_screen.dart';
import 'package:voltgen_ring/screens/onboarding/welcome_screen.dart';
import 'package:voltgen_ring/screens/settings/data_ai_screen.dart';
import 'package:voltgen_ring/screens/settings/health_consent_screen.dart';
import 'package:voltgen_ring/screens/settings/help_screen.dart';
import 'package:voltgen_ring/screens/settings/monitoring_screen.dart';
import 'package:voltgen_ring/screens/settings/notify_screen.dart';
import 'package:voltgen_ring/screens/settings/profile_screens.dart';
import 'package:voltgen_ring/screens/settings/ring_manage_screen.dart';
import 'package:voltgen_ring/screens/settings/settings_state.dart';
import 'package:voltgen_ring/screens/sleep_screen.dart';
import 'package:voltgen_ring/screens/weekly_screen.dart';
import 'package:voltgen_ring/store/workout_store.dart';
import 'package:voltgen_ring/theme/look.dart';
import 'package:voltgen_ring/theme/tokens.dart';
import 'package:voltgen_ring/widgets/confirm.dart';
import 'package:voltgen_ring/widgets/sub_page.dart';

// Whole-app audit: every screen and state the app can reach, pumped on
// the smallest and a common phone with normal, large and very large
// text. Any overflow or exception fails the case.

final today = DateTime(2026, 12, 12);
final cycle = CycleInfo(lastStart: DateTime(2026, 12, 2));

/// Stands for a real ring: not a [MockRingDevice]. [data] gives every
/// day a night and the values a real ring reports.
class _RealRing implements RingDevice {
  _RealRing({this.link = RingLink.connected, this.data = false, this.name});
  final RingLink link;
  final bool data;
  final String? name;

  @override
  Stream<RingStatus> get status => Stream.value(RingStatus(
      link: link,
      name: name,
      batteryPercent: link == RingLink.disconnected ? null : 64));

  @override
  Future<void> sync() async {}

  @override
  Future<DailySummary> summaryFor(DateTime day) async {
    final d = DateTime(day.year, day.month, day.day);
    if (!data) return DailySummary(day: d);
    return DailySummary(
      day: d,
      night: SleepNight(
        bedtime: d.subtract(const Duration(minutes: 40)),
        segments: const [
          SleepSegment(SleepStage.light, 0, 200),
          SleepSegment(SleepStage.deep, 200, 90),
          SleepSegment(SleepStage.rem, 290, 60),
          SleepSegment(SleepStage.awake, 350, 10),
        ],
      ),
      restingHeartRate: 61,
      hrvMs: 38,
      steps: 12345,
    );
  }
}

class _NoImport extends FakeRingSetup {
  _NoImport() : super(findAfter: const Duration(milliseconds: 100));
  @override
  Stream<double> importHistory() async* {
    await Future<void>.delayed(const Duration(milliseconds: 50));
    throw StateError('lost');
  }
}

/// Scans and never hears a ring.
class _Silent extends FakeRingSetup {
  final _never = StreamController<List<FoundRing>>();
  @override
  Stream<List<FoundRing>> scan() => _never.stream;
}

class _NoConnect extends FakeRingSetup {
  _NoConnect() : super(findAfter: const Duration(milliseconds: 100));
  @override
  Future<void> connect(FoundRing ring) async {
    await Future<void>.delayed(const Duration(milliseconds: 10));
    throw StateError('no');
  }
}

class _FailAuth extends FakeAuthService {
  _FailAuth() : super(delay: const Duration(milliseconds: 10));
  @override
  Future<Account> signInWithApple() async => throw StateError('no');
  @override
  Future<Account> signInWithGoogle() async => throw StateError('no');
  @override
  Future<void> sendEmailCode(String email) async => throw StateError('no');
}

SetupFlow _flow({
  bool ios = true,
  AuthService? auth,
  RingSetup? rings,
  Account? account,
  FoundRing? ring,
  String? name,
  bool consent = false,
}) =>
    SetupFlow(
      auth: auth ?? FakeAuthService(delay: const Duration(milliseconds: 10)),
      rings: rings ??
          FakeRingSetup(
            findAfter: const Duration(milliseconds: 100),
            step: const Duration(milliseconds: 20),
          ),
      isIOS: ios,
      onDone: (_, _) {},
    )
      ..account = account ??
          const Account(id: 'a', method: SignInMethod.email)
      ..gender = Gender.female
      ..ring = ring
      ..ringName = name
      ..consent = consent;

const _a1f3 = FoundRing(serial: 'A1F3', rssi: -48, battery: 78);
const _longName = 'ルナルナルナルナルナ';

Widget _app(Widget home, {Look look = Look.standard}) => LookScope(
      look: look,
      child: MaterialApp(
        theme: buildTheme(),
        locale: const Locale('ja'),
        debugShowCheckedModeBanner: false,
        home: home,
      ),
    );

typedef Drive = Future<void> Function(WidgetTester t);

class _Case {
  const _Case(this.build, [this.drive]);
  final Widget Function() build;
  final Drive? drive;
}

Future<void> _settle(WidgetTester t, [int seconds = 1]) async {
  for (var i = 0; i < seconds * 4; i++) {
    await t.pump(const Duration(milliseconds: 250));
  }
}

Future<void> _tap(WidgetTester t, Finder f, [int seconds = 1]) async {
  // Rows below the fold of a lazy list are built once scrolled to.
  if (f.evaluate().isEmpty) {
    await t.scrollUntilVisible(f, 200,
        scrollable: find.byType(Scrollable).first);
  }
  await t.ensureVisible(f.first);
  await t.pump();
  await t.tap(f.first, warnIfMissed: false);
  await _settle(t, seconds);
}

Future<void> _tapText(WidgetTester t, String s, [int seconds = 1]) =>
    _tap(t, find.text(s), seconds);

BuildContext _ctx(WidgetTester t) => t.element(find.byType(Scaffold).last);

Map<String, _Case> _cases() {
  CycleStore store(CycleInfo? c) => CycleStore(c, today: today);
  Widget home(RingDevice ring, {CycleStore? cyc, String? name}) => Scaffold(
      body: HomeScreen(ring: ring, today: today, cycle: cyc, ringName: name));
  Widget me(RingDevice ring, Profile p, {RingSetup? setup}) => Scaffold(
      body: MeScreen(
          ring: ring,
          today: today,
          profile: p,
          settings: AppSettings(),
          ringSetup: setup,
          onForget: () async {},
          onSignOut: () async {},
          onDelete: () async {}));
  final fixtures = MemoryWorkoutStore();
  final c = <String, _Case>{
    // The whole app, every tab.
    for (final female in [true, false])
      'app-${female ? 'f' : 'm'}': _Case(
          () => VoltgenApp(
              ring: MockRingDevice(),
              now: today,
              cycle: female ? cycle : null), (t) async {
        for (final tab in ['睡眠', '運動＆休息', 'マイページ', 'ホーム']) {
          await t.tap(find.text(tab).last);
          await _settle(t);
        }
      }),
    'app-real': _Case(() => VoltgenApp(
        ring: _RealRing(link: RingLink.disconnected, name: _longName),
        now: today), (t) async {
      for (final tab in ['睡眠', '運動＆休息', 'マイページ']) {
        await t.tap(find.text(tab).last);
        await _settle(t);
      }
    }),
    'app-setup': _Case(() => VoltgenApp(
        ring: MockRingDevice(), now: today, showSetup: true)),
    'startFailed': _Case(() => StartFailed(
        retry: () async => StartFailed(retry: () async => const SizedBox()))),
    // ホーム states.
    'home-off': _Case(() => _app(home(
        MockRingDevice(
            initial: const RingStatus(link: RingLink.disconnected)),
        name: _longName))),
    'home-sync': _Case(() => _app(home(MockRingDevice(
        initial: const RingStatus(link: RingLink.syncing, name: 'ルナ'))))),
    'home-connecting': _Case(() => _app(home(MockRingDevice(
        initial: const RingStatus(link: RingLink.connecting))))),
    'home-noNight': _Case(() => _app(home(MockRingDevice(hasNight: false)))),
    'home-real': _Case(() => _app(home(_RealRing()))),
    'home-realData': _Case(() => _app(home(_RealRing(data: true)))),
    'home-cycle': _Case(() =>
        _app(home(MockRingDevice(), cyc: store(cycle)), look: Look.soft)),
    'home-cycleEmpty': _Case(() =>
        _app(home(MockRingDevice(), cyc: store(null)), look: Look.soft)),
    'home-cycleHidden': _Case(() => _app(
        home(MockRingDevice(), cyc: store(cycle)..hideOnHome = true),
        look: Look.soft)),
    'home-cycleLate': _Case(() => _app(
        home(MockRingDevice(),
            cyc: store(CycleInfo(lastStart: DateTime(2026, 10, 20)))),
        look: Look.soft)),
    'weekly': _Case(() => _app(WeeklyScreen(ring: MockRingDevice(), today: today))),
    'weekly-real': _Case(() => _app(WeeklyScreen(ring: _RealRing(), today: today))),
    // 睡眠.
    for (final r in ['day', 'week', 'month'])
      for (final (n, ring) in [
        ('mock', () => MockRingDevice()),
        ('noNight', () => MockRingDevice(hasNight: false)),
        ('real', () => _RealRing()),
        ('realData', () => _RealRing(data: true)),
      ])
        'sleep-$r-$n': _Case(
            () => _app(Scaffold(body: SleepScreen(ring: ring(), day: today))),
            (t) async {
          if (r != 'day') await _tap(t, find.byKey(ValueKey('range-$r')));
        }),
    'sleep-flowHeld': _Case(
        () => _app(Scaffold(body: SleepScreen(ring: MockRingDevice(), day: today))),
        (t) async {
      final g = await t.startGesture(t.getCenter(find.text('ひと晩の流れ')) +
          const Offset(0, 80));
      await t.pump(const Duration(milliseconds: 300));
      await g.up();
      await _settle(t);
    }),
    // すべてのデータ and every metric.
    'allData': _Case(() => _app(AllDataScreen(ring: MockRingDevice(), today: today))),
    'allData-real': _Case(() => _app(AllDataScreen(ring: _RealRing(), today: today))),
    'allData-realData':
        _Case(() => _app(AllDataScreen(ring: _RealRing(data: true), today: today))),
    for (final m in Metric.values)
      for (final r in DetailRange.values)
        if (r != DetailRange.day || m.intraday) ...{
          'detail-${m.name}-${r.name}': _Case(() => _app(MetricDetailScreen(
              ring: MockRingDevice(), today: today, metric: m, initial: r))),
          'detail-${m.name}-${r.name}-real': _Case(() => _app(MetricDetailScreen(
              ring: _RealRing(data: true), today: today, metric: m, initial: r))),
        },
    for (final m in Metric.values)
      'detail-${m.name}-empty': _Case(() => _app(
          MetricDetailScreen(ring: _RealRing(), today: today, metric: m))),
    // 運動＆休息.
    'activity-empty': _Case(() => _app(Scaffold(
        body: ActivityScreen(today: today, store: MemoryWorkoutStore())))),
    'activity-fixtures': _Case(() => _app(Scaffold(
        body: ActivityScreen(
            today: today, recent: fixtureWorkouts(), store: fixtures)))),
    'activity-mixed': _Case(() {
      final s = MemoryWorkoutStore();
      unawaited(s.add(
          kind: SessionKind.sport,
          sport: 'オープンウォータースイミング',
          start: DateTime(2026, 12, 12, 7),
          duration: const Duration(minutes: 42)));
      return _app(Scaffold(
          body: ActivityScreen(
              today: today, recent: fixtureWorkouts(), store: s)));
    }),
    'activity-soft': _Case(() => _app(
        Scaffold(body: ActivityScreen(today: today, store: MemoryWorkoutStore())),
        look: Look.soft)),
    'workoutDetail-fixture': _Case(() => _app(WorkoutDetailScreen(
        workout: WorkoutRecord.fixture(fixtureWorkouts().first)))),
    'workoutDetail-saved': _Case(() => _app(WorkoutDetailScreen(
        workout: WorkoutRecord(
            id: 1,
            kind: SessionKind.sport,
            sport: 'オーストラリアンフットボール',
            start: DateTime(2026, 12, 12, 7),
            seconds: 3600)))),
    'picker': _Case(() => _app(const SportPickerScreen())),
    'picker-none': _Case(() => _app(const SportPickerScreen()), (t) async {
      await t.enterText(find.byType(TextField), 'zzz');
      await _settle(t);
    }),
    'recording': _Case(
        () => _app(const WorkoutRecordingScreen(sport: 'オープンウォータースイミング'))),
    'recording-paused': _Case(
        () => _app(const WorkoutRecordingScreen(sport: '筋力トレーニング')),
        (t) => _tapText(t, '一時停止')),
    'recording-discard': _Case(
        () => _app(const WorkoutRecordingScreen(sport: '筋力トレーニング')),
        (t) async {
      unawaited(confirmDiscard(_ctx(t)));
      await _settle(t);
    }),
    'workoutDone': _Case(() => _app(const WorkoutDoneScreen(
        sport: 'オープンウォータースイミング', elapsed: Duration(minutes: 75)))),
    'workoutDone-short': _Case(() => _app(WorkoutDoneScreen(
        sport: 'ヨガ',
        elapsed: const Duration(seconds: 20),
        saved: Future.value(false)))),
    'iwIntro': _Case(() => _app(const IntervalIntroScreen())),
    'iwCountdown': _Case(
        () => _app(const IntervalSessionScreen(plan: IntervalPlan()))),
    'iwBrisk': _Case(
        () => _app(const IntervalSessionScreen(plan: IntervalPlan())),
        (t) => _settle(t, 5)),
    'iwEasy': _Case(
        () => _app(const IntervalSessionScreen(
            plan: IntervalPlan(phase: Duration(seconds: 5)))),
        (t) => _settle(t, 10)),
    'iwPaused': _Case(
        () => _app(const IntervalSessionScreen(plan: IntervalPlan())),
        (t) async {
      await _settle(t, 5);
      await _tapText(t, '一時停止');
    }),
    'iwSummary': _Case(() => _app(const IntervalSummaryScreen(
        plan: IntervalPlan(), walked: Duration(minutes: 30)))),
    'iwSummary-short': _Case(() => _app(IntervalSummaryScreen(
        plan: const IntervalPlan(),
        walked: const Duration(seconds: 30),
        saved: Future.value(false)))),
    'relaxStart': _Case(() => _app(const RelaxStartScreen())),
    'relaxRun': _Case(
        () => _app(const RelaxSessionScreen(total: Duration(minutes: 1))),
        (t) => _settle(t, 5)),
    'relaxDone':
        _Case(() => _app(const RelaxResultScreen(done: Duration(minutes: 5)))),
    // 生理周期.
    'cycle': _Case(() => _app(CycleScreen(store: store(cycle), today: today))),
    'cycle-empty': _Case(() => _app(CycleScreen(store: store(null), today: today))),
    'cycle-period': _Case(() => _app(CycleScreen(
        store: store(CycleInfo(lastStart: DateTime(2026, 12, 11))),
        today: today))),
    'cycle-late': _Case(() => _app(CycleScreen(
        store: store(CycleInfo(lastStart: DateTime(2026, 10, 20))),
        today: today))),
    'cycle-spread': _Case(() {
      final s = CycleStore(null, today: today);
      for (final d in [
        DateTime(2026, 8, 1),
        DateTime(2026, 8, 24),
        DateTime(2026, 9, 30),
        DateTime(2026, 10, 25),
        DateTime(2026, 11, 30),
      ]) {
        s.toggle(d, today: today);
      }
      return _app(CycleScreen(store: s, today: today));
    }),
    'cycle-locked': _Case(
        () => _app(CycleScreen(store: store(cycle)..lock = true, today: today))),
    'cycle-noPasscode': _Case(
        () => _app(CycleScreen(store: store(cycle)..lock = true, today: today)),
        (t) => _tap(t, find.byKey(const ValueKey('cycle-unlock')))),
    'cycle-lockNoPasscode': _Case(
        () => _app(CycleScreen(store: store(cycle), today: today)),
        (t) => _tap(t, find.byKey(const ValueKey('cycle-lock')))),
    'cycle-prevMonth': _Case(
        () => _app(CycleScreen(store: store(cycle), today: today)),
        (t) => _tap(t, find.byKey(const ValueKey('cycle-prev')))),
    // マイページ and its pages.
    'me': _Case(() => _app(me(MockRingDevice(),
        Profile(signIn: SignInMethod.email, gender: Gender.female,
            ringName: _longName, healthConsent: true)))),
    'me-guest': _Case(() => _app(me(
        _RealRing(link: RingLink.disconnected), Profile()))),
    'monitoring': _Case(() => _app(MonitoringScreen(settings: AppSettings()))),
    // Saved by an older version: intervals for on/off-only monitors.
    'monitoring-legacy': _Case(() => _app(MonitoringScreen(
        settings: AppSettings()
          ..restore({
            'monitor': {'spo2': '睡眠中', 'hrv': '30 分ごと', 'stress': 'オフ'},
          })))),
    for (final m in Monitor.values)
      'interval-${m.name}': _Case(
          () => _app(IntervalScreen(monitor: m, settings: AppSettings()))),
    'notify': _Case(() => _app(NotifyScreen(settings: AppSettings()))),
    'help': _Case(() => _app(const HelpScreen())),
    'dataAi': _Case(() => _app(DataAiScreen(ring: MockRingDevice(), today: today))),
    'dataAi-empty':
        _Case(() => _app(DataAiScreen(ring: _RealRing(), today: today)),
            (t) async {
      await _settle(t);
      await _tapText(t, 'コピー');
    }),
    'consentSetting': _Case(() => _app(HealthConsentScreen(profile: Profile()))),
    'genderSetting': _Case(() =>
        _app(GenderSettingScreen(profile: Profile(gender: Gender.female)))),
    for (final s in SignInMethod.values)
      'account-${s.name}': _Case(() => _app(AccountScreen(profile: Profile(signIn: s)))),
    'account-guest': _Case(() => _app(AccountScreen(profile: Profile()))),
    'account-signOut': _Case(
        () => _app(AccountScreen(
            profile: Profile(signIn: SignInMethod.line),
            onSignOut: () async {})),
        (t) => _tap(t, find.byKey(const ValueKey('sign-out')))),
    'account-delete': _Case(
        () => _app(AccountScreen(
            profile: Profile(signIn: SignInMethod.line),
            onDelete: () async => throw StateError('no'))),
        (t) async {
      await _tap(t, find.byKey(const ValueKey('delete-account')));
      await _tapText(t, '削除する');
    }),
    'ring-known': _Case(() => _app(RingManageScreen(
        ring: MockRingDevice(),
        profile: Profile(ringName: _longName),
        onForget: () async {}))),
    'ring-off': _Case(() => _app(RingManageScreen(
        ring: MockRingDevice(
            initial: const RingStatus(link: RingLink.disconnected, name: 'ルナ')),
        profile: Profile(),
        onForget: () async {}))),
    'ring-forgetAsk': _Case(
        () => _app(RingManageScreen(
            ring: MockRingDevice(),
            profile: Profile(ringName: 'ルナ'),
            onForget: () async => throw StateError('no'))),
        (t) async {
      await _tap(t, find.byKey(const ValueKey('ring-forget')));
    }),
    'ring-forgetFail': _Case(
        () => _app(RingManageScreen(
            ring: MockRingDevice(),
            profile: Profile(ringName: 'ルナ'),
            onForget: () async => throw StateError('no'))),
        (t) async {
      await _tap(t, find.byKey(const ValueKey('ring-forget')));
      await _tapText(t, '外す');
    }),
    'ring-syncing': _Case(
        () => _app(RingManageScreen(
            ring: MockRingDevice(), profile: Profile(ringName: 'ルナ'))),
        (t) async {
      await t.tap(find.byKey(const ValueKey('ring-sync')));
      await t.pump(const Duration(milliseconds: 100));
      await t.pump(const Duration(milliseconds: 100));
      await _settle(t);
    }),
    'ring-rename': _Case(
        () => _app(RingManageScreen(
            ring: MockRingDevice(), profile: Profile(ringName: _longName))),
        (t) => _tap(t, find.byKey(const ValueKey('ring-rename')))),
    'ring-none': _Case(() => _app(RingManageScreen(
        ring: _RealRing(link: RingLink.disconnected),
        profile: Profile(),
        setup: FakeRingSetup()))),
    'ring-pair': _Case(
        () => _app(RingManageScreen(
            ring: _RealRing(link: RingLink.disconnected),
            profile: Profile(),
            setup: FakeRingSetup(
                findAfter: const Duration(milliseconds: 100),
                step: const Duration(milliseconds: 20)))),
        (t) async {
      await _tap(t, find.byKey(const ValueKey('ring-pair')));
      await _tapText(t, '許可する');
      await _settle(t, 1); // 探す
      await _settle(t, 3); // 選ぶ
      await _tapText(t, 'A1F3', 2); // 名前
      await t.enterText(find.byType(TextField), _longName);
      await _settle(t);
      await _tapText(t, 'この名前にする', 2);
      await _settle(t, 2);
    }),
    'ring-pairSearchMissing': _Case(
        () => _app(RingManageScreen(
            ring: _RealRing(link: RingLink.disconnected),
            profile: Profile(),
            setup: FakeRingSetup(
                findAfter: const Duration(milliseconds: 100), rings: const []))),
        (t) async {
      await _tap(t, find.byKey(const ValueKey('ring-pair')));
      await _tapText(t, '許可する');
      await _settle(t, 22);
    }),
    // Dialogs and toasts on their own.
    'dialog-forget': _Case(() => _app(const Scaffold()), (t) async {
      unawaited(confirmForget(_ctx(t)));
      await _settle(t);
    }),
    'toast': _Case(() => _app(const Scaffold()), (t) async {
      showToast(_ctx(t), '同期できませんでした');
      await t.pump(const Duration(milliseconds: 500));
    }),
    // First-run setup.
    'welcome': _Case(() => _app(WelcomeScreen(flow: _flow()))),
    for (final ios in [true, false]) ...{
      'login-${ios ? 'ios' : 'android'}':
          _Case(() => _app(LoginScreen(flow: _flow(ios: ios)))),
      'login-${ios ? 'ios' : 'android'}-error': _Case(
          () => _app(LoginScreen(flow: _flow(ios: ios, auth: _FailAuth()))),
          (t) => _tapText(t, ios ? 'Apple で続ける' : 'Google で続ける')),
      'done-paired-${ios ? 'ios' : 'android'}': _Case(() => _app(
          DoneScreen(flow: _flow(ios: ios, ring: _a1f3, name: _longName)))),
    },
    for (final k in ContactKind.values) ...{
      'contact-${k.name}':
          _Case(() => _app(ContactScreen(flow: _flow(), kind: k))),
      'contact-${k.name}-invalid': _Case(
          () => _app(ContactScreen(flow: _flow(), kind: k)), (t) async {
        await t.enterText(find.byType(TextField), '12ab');
        FocusManager.instance.primaryFocus?.unfocus();
        await _settle(t);
      }),
      'code-${k.name}': _Case(() => _app(CodeScreen(
          flow: _flow(),
          kind: k,
          target: k == ContactKind.email
              ? 'a.very.long.address.for.testing@example.co.jp'
              : '09012345678'))),
      'code-${k.name}-wrong': _Case(
          () => _app(CodeScreen(
              flow: _flow(),
              kind: k,
              target: k == ContactKind.email ? 'a@example.com' : '09012345678')),
          (t) async {
        await t.enterText(find.byType(TextField), '000000');
        await _settle(t);
        await _tapText(t, '確認して続ける');
      }),
      'code-${k.name}-resend': _Case(
          () => _app(CodeScreen(
              flow: _flow(), kind: k, target: '09012345678')),
          (t) => _settle(t, 46)),
    },
    'contact-email-sendFail': _Case(
        () => _app(ContactScreen(
            flow: _flow(auth: _FailAuth()), kind: ContactKind.email)),
        (t) async {
      await t.enterText(find.byType(TextField), 'a@example.com');
      await _settle(t);
      await _tapText(t, '確認コードを送る');
    }),
    'welcomeBack': _Case(() => _app(WelcomeBackScreen(
        flow: _flow(
            account: const Account(
                id: 'b',
                method: SignInMethod.phone,
                returning: true,
                gender: Gender.male,
                ringName: _longName,
                ringSerial: 'A1F3',
                recordDays: 289,
                healthConsent: true))))),
    'gender': _Case(() => _app(GenderScreen(flow: _flow()))),
    'bluetooth': _Case(() => _app(BluetoothScreen(flow: _flow()))),
    'bluetooth-denied': _Case(
        () => _app(BluetoothScreen(
            flow: _flow(rings: FakeRingSetup(bluetoothGranted: false)))),
        (t) => _tapText(t, '許可する')),
    'search': _Case(() => _app(SearchScreen(
        flow: _flow(rings: _Silent()),
        timeout: const Duration(seconds: 2)))),
    'search-missing': _Case(
        () => _app(SearchScreen(
            flow: _flow(rings: FakeRingSetup(rings: const [])),
            timeout: const Duration(seconds: 2))),
        (t) => _settle(t, 4)),
    'select': _Case(() => _app(SelectScreen(flow: _flow(), rings: const [
          _a1f3,
          FoundRing(serial: '7C02', rssi: -78),
          FoundRing(serial: '9B11', rssi: -66, battery: 100),
        ]))),
    'select-failed': _Case(
        () => _app(SelectScreen(
            flow: _flow(rings: _NoConnect()), rings: const [_a1f3])),
        (t) => _tapText(t, 'A1F3')),
    'name': _Case(() => _app(NameScreen(flow: _flow(ring: _a1f3))), (t) async {
      await t.enterText(find.byType(TextField), _longName);
      await _settle(t);
    }),
    'nameConfirm': _Case(() => _app(
        NameConfirmScreen(flow: _flow(ring: _a1f3), name: _longName))),
    'consent': _Case(() => _app(ConsentScreen(flow: _flow(ring: _a1f3)))),
    'consent-noRing': _Case(() => _app(ConsentScreen(flow: _flow()))),
    'consent-importing': _Case(
        () => _app(ConsentScreen(
            flow: _flow(ring: _a1f3, name: _longName, consent: true))),
        (t) => t.pump(const Duration(milliseconds: 50))),
    'consent-imported': _Case(() => _app(ConsentScreen(
        flow: _flow(ring: _a1f3, name: _longName, consent: true)))),
    'consent-importFailed': _Case(() => _app(ConsentScreen(
        flow: _flow(
            ring: _a1f3, name: _longName, consent: true, rings: _NoImport())))),
    'done-unpaired': _Case(() => _app(DoneScreen(flow: _flow()))),
  };
  return c;
}

/// Text cut off at the bottom by a box too short for it does not
/// report an overflow of its own: every paragraph on screen must be as
/// tall as its lines.
void _expectNoClippedText(WidgetTester t) {
  final cut = <String>[];
  void visit(RenderObject o) {
    if (o is RenderParagraph && o.hasSize && o.attached) {
      final need = o.getMaxIntrinsicHeight(o.size.width);
      if (need > o.size.height + 1) {
        cut.add('"${o.text.toPlainText()}" '
            '${o.size.height.toStringAsFixed(0)} < ${need.toStringAsFixed(0)}'
            '${const bool.fromEnvironment('DUMP') ? ' ${o.debugCreator}' : ''}');
      }
    }
    o.visitChildren(visit);
  }

  for (final v in t.binding.renderViews) {
    visit(v);
  }
  expect(cut, isEmpty, reason: 'text cut off');
}

/// Walks the semantics tree as a screen reader reads it and fails on
/// what reads badly: a button or switch without a name, a switch with
/// no state, a scroll or tap action on a node with nothing to say, and
/// one text read twice on the same screen.
void _expectCleanSemantics(WidgetTester t) {
  final bad = <String>[];
  final seen = <String, int>{};
  void visit(SemanticsNode n) {
    final d = n.getSemanticsData();
    final label = d.label.trim();
    final named = label.isNotEmpty || d.value.isNotEmpty;
    final hidden = d.flagsCollection.isHidden;
    final tap = d.hasAction(SemanticsAction.tap);
    if (!hidden) {
      if ((d.flagsCollection.isButton || tap) && !named &&
          !d.flagsCollection.isTextField) {
        bad.add('unnamed button ${n.rect}');
      }
      if (d.flagsCollection.isToggled != Tristate.none && !named) {
        bad.add('unnamed switch ${n.rect}');
      }
      if ((d.hasAction(SemanticsAction.scrollLeft) ||
              d.hasAction(SemanticsAction.scrollRight)) &&
          !named &&
          !d.flagsCollection.hasImplicitScrolling) {
        bad.add('unnamed swipe area ${n.rect}');
      }
      if (label.isNotEmpty) seen[label] = (seen[label] ?? 0) + 1;
    }
    n.visitChildren((c) {
      if (!c.isMergedIntoParent) visit(c);
      return true;
    });
  }

  for (final v in t.binding.renderViews) {
    final r = v.owner?.semanticsOwner?.rootSemanticsNode;
    if (r != null) visit(r);
  }
  // A text that is a whole other label read again ("2 / 6" under
  // "ステップ 2 / 6") or the same label on two nodes.
  final labels = seen.keys.toList();
  for (final e in seen.entries) {
    if (e.value > 1) bad.add('read twice: "${e.key}"');
  }
  for (final a in labels) {
    for (final b in labels) {
      if (a != b && a.length >= 3 && b.endsWith(' $a')) {
        bad.add('read twice: "$a" in "$b"');
      }
    }
  }
  expect(bad, isEmpty, reason: 'semantics');
}

void main() {
  final cases = _cases();
  for (final size in const [Size(320, 568), Size(390, 844)]) {
    for (final scale in const [1.0, 1.3, 2.0]) {
      for (final e in cases.entries) {
        testWidgets('${e.key} ${size.width.toInt()} x$scale', (t) async {
          t.view.physicalSize = size;
          t.view.devicePixelRatio = 1;
          t.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(t.view.reset);
          addTearDown(t.platformDispatcher.clearAllTestValues);
          final old = FlutterError.onError;
          FlutterError.onError = (d) {
            if (const bool.fromEnvironment('DUMP')) {
              FlutterError.dumpErrorToConsole(d, forceReport: true);
            }
            old?.call(d);
          };
          addTearDown(() => FlutterError.onError = old);
          await t.pumpWidget(e.value.build());
          await _settle(t, 2);
          await e.value.drive?.call(t);
          _expectNoClippedText(t);
          if (scale == 1.0 || (scale == 2.0 && size.width == 320)) {
            final h = t.ensureSemantics();
            await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
            await expectLater(t, meetsGuideline(iOSTapTargetGuideline));
            if (size.width == 390) _expectCleanSemantics(t);
            h.dispose();
          }
          await t.pumpWidget(const SizedBox());
          await t.pump(const Duration(minutes: 1));
        });
      }
    }
  }
}
