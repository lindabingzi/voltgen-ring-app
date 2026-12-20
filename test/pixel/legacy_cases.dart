// Cases that pump the screens of the app as it was before the rebuild
// (taken from the 2026-12-20 audit). The pixel test uses them for a
// before-the-rebuild score. Delete a case when its screen is rebuilt.
// ignore_for_file: unused_element
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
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
  Stream<RingStatus> get status => Stream.value(
    RingStatus(
      link: link,
      name: name,
      batteryPercent: link == RingLink.disconnected ? null : 64,
    ),
  );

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
        rings:
            rings ??
            FakeRingSetup(
              findAfter: const Duration(milliseconds: 100),
              step: const Duration(milliseconds: 20),
            ),
        isIOS: ios,
        onDone: (_, _) {},
      )
      ..account = account ?? const Account(id: 'a', method: SignInMethod.email)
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

class LegacyCase {
  const LegacyCase(this.build, [this.drive]);
  final Widget Function() build;
  final Drive? drive;
}

Future<void> settle(WidgetTester t, [int seconds = 1]) async {
  for (var i = 0; i < seconds * 4; i++) {
    await t.pump(const Duration(milliseconds: 250));
  }
}

Future<void> _tap(WidgetTester t, Finder f, [int seconds = 1]) async {
  // Rows below the fold of a lazy list are built once scrolled to.
  if (f.evaluate().isEmpty) {
    await t.scrollUntilVisible(
      f,
      200,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await t.ensureVisible(f.first);
  await t.pump();
  await t.tap(f.first, warnIfMissed: false);
  await settle(t, seconds);
}

Future<void> _tapText(WidgetTester t, String s, [int seconds = 1]) =>
    _tap(t, find.text(s), seconds);

BuildContext _ctx(WidgetTester t) => t.element(find.byType(Scaffold).last);

Map<String, LegacyCase> legacyCases() {
  CycleStore store(CycleInfo? c) => CycleStore(c, today: today);
  Widget home(RingDevice ring, {CycleStore? cyc, String? name}) => Scaffold(
    body: HomeScreen(ring: ring, today: today, cycle: cyc, ringName: name),
  );
  Widget me(RingDevice ring, Profile p, {RingSetup? setup}) => Scaffold(
    body: MeScreen(
      ring: ring,
      today: today,
      profile: p,
      settings: AppSettings(),
      ringSetup: setup,
      onForget: () async {},
      onSignOut: () async {},
      onDelete: () async {},
    ),
  );
  final fixtures = MemoryWorkoutStore();
  final c = <String, LegacyCase>{
    // The whole app, every tab.
    for (final female in [true, false])
      'app-${female ? 'f' : 'm'}': LegacyCase(
        () => VoltgenApp(
          ring: MockRingDevice(),
          now: today,
          cycle: female ? cycle : null,
        ),
        (t) async {
          for (final tab in ['睡眠', '運動＆休息', 'マイページ', 'ホーム']) {
            await t.tap(find.text(tab).last);
            await settle(t);
          }
        },
      ),
    'app-real': LegacyCase(
      () => VoltgenApp(
        ring: _RealRing(link: RingLink.disconnected, name: _longName),
        now: today,
      ),
      (t) async {
        for (final tab in ['睡眠', '運動＆休息', 'マイページ']) {
          await t.tap(find.text(tab).last);
          await settle(t);
        }
      },
    ),
    'app-setup': LegacyCase(
      () => VoltgenApp(ring: MockRingDevice(), now: today, showSetup: true),
    ),
    'startFailed': LegacyCase(
      () => StartFailed(
        retry: () async => StartFailed(retry: () async => const SizedBox()),
      ),
    ),
    // ホーム states.
    'home-off': LegacyCase(
      () => _app(
        home(
          MockRingDevice(
            initial: const RingStatus(link: RingLink.disconnected),
          ),
          name: _longName,
        ),
      ),
    ),
    'home-sync': LegacyCase(
      () => _app(
        home(
          MockRingDevice(
            initial: const RingStatus(link: RingLink.syncing, name: 'ルナ'),
          ),
        ),
      ),
    ),
    'home-connecting': LegacyCase(
      () => _app(
        home(
          MockRingDevice(initial: const RingStatus(link: RingLink.connecting)),
        ),
      ),
    ),
    'home-noNight': LegacyCase(
      () => _app(home(MockRingDevice(hasNight: false))),
    ),
    'home-real': LegacyCase(() => _app(home(_RealRing()))),
    'home-realData': LegacyCase(() => _app(home(_RealRing(data: true)))),
    'home-cycle': LegacyCase(
      () => _app(home(MockRingDevice(), cyc: store(cycle)), look: Look.soft),
    ),
    'home-cycleEmpty': LegacyCase(
      () => _app(home(MockRingDevice(), cyc: store(null)), look: Look.soft),
    ),
    'home-cycleHidden': LegacyCase(
      () => _app(
        home(MockRingDevice(), cyc: store(cycle)..hideOnHome = true),
        look: Look.soft,
      ),
    ),
    'home-cycleLate': LegacyCase(
      () => _app(
        home(
          MockRingDevice(),
          cyc: store(CycleInfo(lastStart: DateTime(2026, 10, 20))),
        ),
        look: Look.soft,
      ),
    ),
    'weekly': LegacyCase(
      () => _app(WeeklyScreen(ring: MockRingDevice(), today: today)),
    ),
    'weekly-real': LegacyCase(
      () => _app(WeeklyScreen(ring: _RealRing(), today: today)),
    ),
    // 睡眠.
    for (final r in ['day', 'week', 'month'])
      for (final (n, ring) in [
        ('mock', () => MockRingDevice()),
        ('noNight', () => MockRingDevice(hasNight: false)),
        ('real', () => _RealRing()),
        ('realData', () => _RealRing(data: true)),
      ])
        'sleep-$r-$n': LegacyCase(
          () => _app(
            Scaffold(
              body: SleepScreen(ring: ring(), day: today),
            ),
          ),
          (t) async {
            if (r != 'day') await _tap(t, find.byKey(ValueKey('range-$r')));
          },
        ),
    'sleep-flowHeld': LegacyCase(
      () => _app(
        Scaffold(
          body: SleepScreen(ring: MockRingDevice(), day: today),
        ),
      ),
      (t) async {
        final g = await t.startGesture(
          t.getCenter(find.text('ひと晩の流れ')) + const Offset(0, 80),
        );
        await t.pump(const Duration(milliseconds: 300));
        await g.up();
        await settle(t);
      },
    ),
    // すべてのデータ and every metric.
    'allData': LegacyCase(
      () => _app(AllDataScreen(ring: MockRingDevice(), today: today)),
    ),
    'allData-real': LegacyCase(
      () => _app(AllDataScreen(ring: _RealRing(), today: today)),
    ),
    'allData-realData': LegacyCase(
      () => _app(AllDataScreen(ring: _RealRing(data: true), today: today)),
    ),
    for (final m in Metric.values)
      for (final r in DetailRange.values)
        if (r != DetailRange.day || m.intraday) ...{
          'detail-${m.name}-${r.name}': LegacyCase(
            () => _app(
              MetricDetailScreen(
                ring: MockRingDevice(),
                today: today,
                metric: m,
                initial: r,
              ),
            ),
          ),
          'detail-${m.name}-${r.name}-real': LegacyCase(
            () => _app(
              MetricDetailScreen(
                ring: _RealRing(data: true),
                today: today,
                metric: m,
                initial: r,
              ),
            ),
          ),
        },
    for (final m in Metric.values)
      'detail-${m.name}-empty': LegacyCase(
        () => _app(
          MetricDetailScreen(ring: _RealRing(), today: today, metric: m),
        ),
      ),
    // 運動＆休息.
    'activity-empty': LegacyCase(
      () => _app(
        Scaffold(
          body: ActivityScreen(today: today, store: MemoryWorkoutStore()),
        ),
      ),
    ),
    'activity-fixtures': LegacyCase(
      () => _app(
        Scaffold(
          body: ActivityScreen(
            today: today,
            recent: fixtureWorkouts(),
            store: fixtures,
          ),
        ),
      ),
    ),
    'activity-mixed': LegacyCase(() {
      final s = MemoryWorkoutStore();
      unawaited(
        s.add(
          kind: SessionKind.sport,
          sport: 'オープンウォータースイミング',
          start: DateTime(2026, 12, 12, 7),
          duration: const Duration(minutes: 42),
        ),
      );
      return _app(
        Scaffold(
          body: ActivityScreen(
            today: today,
            recent: fixtureWorkouts(),
            store: s,
          ),
        ),
      );
    }),
    'activity-soft': LegacyCase(
      () => _app(
        Scaffold(
          body: ActivityScreen(today: today, store: MemoryWorkoutStore()),
        ),
        look: Look.soft,
      ),
    ),
    'workoutDetail-fixture': LegacyCase(
      () => _app(
        WorkoutDetailScreen(
          workout: WorkoutRecord.fixture(fixtureWorkouts().first),
        ),
      ),
    ),
    'workoutDetail-saved': LegacyCase(
      () => _app(
        WorkoutDetailScreen(
          workout: WorkoutRecord(
            id: 1,
            kind: SessionKind.sport,
            sport: 'オーストラリアンフットボール',
            start: DateTime(2026, 12, 12, 7),
            seconds: 3600,
          ),
        ),
      ),
    ),
    'picker': LegacyCase(() => _app(const SportPickerScreen())),
    'picker-none': LegacyCase(() => _app(const SportPickerScreen()), (t) async {
      await t.enterText(find.byType(TextField), 'zzz');
      await settle(t);
    }),
    'recording': LegacyCase(
      () => _app(const WorkoutRecordingScreen(sport: 'オープンウォータースイミング')),
    ),
    'recording-paused': LegacyCase(
      () => _app(const WorkoutRecordingScreen(sport: '筋力トレーニング')),
      (t) => _tapText(t, '一時停止'),
    ),
    'recording-discard': LegacyCase(
      () => _app(const WorkoutRecordingScreen(sport: '筋力トレーニング')),
      (t) async {
        unawaited(confirmDiscard(_ctx(t)));
        await settle(t);
      },
    ),
    'workoutDone': LegacyCase(
      () => _app(
        const WorkoutDoneScreen(
          sport: 'オープンウォータースイミング',
          elapsed: Duration(minutes: 75),
        ),
      ),
    ),
    'workoutDone-short': LegacyCase(
      () => _app(
        WorkoutDoneScreen(
          sport: 'ヨガ',
          elapsed: const Duration(seconds: 20),
          saved: Future.value(false),
        ),
      ),
    ),
    'iwIntro': LegacyCase(() => _app(const IntervalIntroScreen())),
    'iwCountdown': LegacyCase(
      () => _app(const IntervalSessionScreen(plan: IntervalPlan())),
    ),
    'iwBrisk': LegacyCase(
      () => _app(const IntervalSessionScreen(plan: IntervalPlan())),
      (t) => settle(t, 5),
    ),
    'iwEasy': LegacyCase(
      () => _app(
        const IntervalSessionScreen(
          plan: IntervalPlan(phase: Duration(seconds: 5)),
        ),
      ),
      (t) => settle(t, 10),
    ),
    'iwPaused': LegacyCase(
      () => _app(const IntervalSessionScreen(plan: IntervalPlan())),
      (t) async {
        await settle(t, 5);
        await _tapText(t, '一時停止');
      },
    ),
    'iwSummary': LegacyCase(
      () => _app(
        const IntervalSummaryScreen(
          plan: IntervalPlan(),
          walked: Duration(minutes: 30),
        ),
      ),
    ),
    'iwSummary-short': LegacyCase(
      () => _app(
        IntervalSummaryScreen(
          plan: const IntervalPlan(),
          walked: const Duration(seconds: 30),
          saved: Future.value(false),
        ),
      ),
    ),
    'relaxStart': LegacyCase(() => _app(const RelaxStartScreen())),
    'relaxRun': LegacyCase(
      () => _app(const RelaxSessionScreen(total: Duration(minutes: 1))),
      (t) => settle(t, 5),
    ),
    'relaxDone': LegacyCase(
      () => _app(const RelaxResultScreen(done: Duration(minutes: 5))),
    ),
    // 生理周期.
    'cycle': LegacyCase(
      () => _app(CycleScreen(store: store(cycle), today: today)),
    ),
    'cycle-empty': LegacyCase(
      () => _app(CycleScreen(store: store(null), today: today)),
    ),
    'cycle-period': LegacyCase(
      () => _app(
        CycleScreen(
          store: store(CycleInfo(lastStart: DateTime(2026, 12, 11))),
          today: today,
        ),
      ),
    ),
    'cycle-late': LegacyCase(
      () => _app(
        CycleScreen(
          store: store(CycleInfo(lastStart: DateTime(2026, 10, 20))),
          today: today,
        ),
      ),
    ),
    'cycle-spread': LegacyCase(() {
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
    'cycle-locked': LegacyCase(
      () => _app(CycleScreen(store: store(cycle)..lock = true, today: today)),
    ),
    'cycle-noPasscode': LegacyCase(
      () => _app(CycleScreen(store: store(cycle)..lock = true, today: today)),
      (t) => _tap(t, find.byKey(const ValueKey('cycle-unlock'))),
    ),
    'cycle-lockNoPasscode': LegacyCase(
      () => _app(CycleScreen(store: store(cycle), today: today)),
      (t) => _tap(t, find.byKey(const ValueKey('cycle-lock'))),
    ),
    'cycle-prevMonth': LegacyCase(
      () => _app(CycleScreen(store: store(cycle), today: today)),
      (t) => _tap(t, find.byKey(const ValueKey('cycle-prev'))),
    ),
    // マイページ and its pages.
    'me': LegacyCase(
      () => _app(
        me(
          MockRingDevice(),
          Profile(
            signIn: SignInMethod.email,
            gender: Gender.female,
            ringName: _longName,
            healthConsent: true,
          ),
        ),
      ),
    ),
    'me-guest': LegacyCase(
      () => _app(me(_RealRing(link: RingLink.disconnected), Profile())),
    ),
    'monitoring': LegacyCase(
      () => _app(MonitoringScreen(settings: AppSettings())),
    ),
    // Saved by an older version: intervals for on/off-only monitors.
    'monitoring-legacy': LegacyCase(
      () => _app(
        MonitoringScreen(
          settings: AppSettings()
            ..restore({
              'monitor': {'spo2': '睡眠中', 'hrv': '30 分ごと', 'stress': 'オフ'},
            }),
        ),
      ),
    ),
    for (final m in Monitor.values)
      'interval-${m.name}': LegacyCase(
        () => _app(IntervalScreen(monitor: m, settings: AppSettings())),
      ),
    'notify': LegacyCase(() => _app(NotifyScreen(settings: AppSettings()))),
    'help': LegacyCase(() => _app(const HelpScreen())),
    'dataAi': LegacyCase(
      () => _app(DataAiScreen(ring: MockRingDevice(), today: today)),
    ),
    'dataAi-empty': LegacyCase(
      () => _app(DataAiScreen(ring: _RealRing(), today: today)),
      (t) async {
        await settle(t);
        await _tapText(t, 'コピー');
      },
    ),
    'consentSetting': LegacyCase(
      () => _app(HealthConsentScreen(profile: Profile())),
    ),
    'genderSetting': LegacyCase(
      () => _app(GenderSettingScreen(profile: Profile(gender: Gender.female))),
    ),
    for (final s in SignInMethod.values)
      'account-${s.name}': LegacyCase(
        () => _app(AccountScreen(profile: Profile(signIn: s))),
      ),
    'account-guest': LegacyCase(() => _app(AccountScreen(profile: Profile()))),
    'account-signOut': LegacyCase(
      () => _app(
        AccountScreen(
          profile: Profile(signIn: SignInMethod.line),
          onSignOut: () async {},
        ),
      ),
      (t) => _tap(t, find.byKey(const ValueKey('sign-out'))),
    ),
    'account-delete': LegacyCase(
      () => _app(
        AccountScreen(
          profile: Profile(signIn: SignInMethod.line),
          onDelete: () async => throw StateError('no'),
        ),
      ),
      (t) async {
        await _tap(t, find.byKey(const ValueKey('delete-account')));
        await _tapText(t, '削除する');
      },
    ),
    'ring-known': LegacyCase(
      () => _app(
        RingManageScreen(
          ring: MockRingDevice(),
          profile: Profile(ringName: _longName),
          onForget: () async {},
        ),
      ),
    ),
    'ring-off': LegacyCase(
      () => _app(
        RingManageScreen(
          ring: MockRingDevice(
            initial: const RingStatus(link: RingLink.disconnected, name: 'ルナ'),
          ),
          profile: Profile(),
          onForget: () async {},
        ),
      ),
    ),
    'ring-forgetAsk': LegacyCase(
      () => _app(
        RingManageScreen(
          ring: MockRingDevice(),
          profile: Profile(ringName: 'ルナ'),
          onForget: () async => throw StateError('no'),
        ),
      ),
      (t) async {
        await _tap(t, find.byKey(const ValueKey('ring-forget')));
      },
    ),
    'ring-forgetFail': LegacyCase(
      () => _app(
        RingManageScreen(
          ring: MockRingDevice(),
          profile: Profile(ringName: 'ルナ'),
          onForget: () async => throw StateError('no'),
        ),
      ),
      (t) async {
        await _tap(t, find.byKey(const ValueKey('ring-forget')));
        await _tapText(t, '外す');
      },
    ),
    'ring-syncing': LegacyCase(
      () => _app(
        RingManageScreen(
          ring: MockRingDevice(),
          profile: Profile(ringName: 'ルナ'),
        ),
      ),
      (t) async {
        await t.tap(find.byKey(const ValueKey('ring-sync')));
        await t.pump(const Duration(milliseconds: 100));
        await t.pump(const Duration(milliseconds: 100));
        await settle(t);
      },
    ),
    'ring-rename': LegacyCase(
      () => _app(
        RingManageScreen(
          ring: MockRingDevice(),
          profile: Profile(ringName: _longName),
        ),
      ),
      (t) => _tap(t, find.byKey(const ValueKey('ring-rename'))),
    ),
    'ring-none': LegacyCase(
      () => _app(
        RingManageScreen(
          ring: _RealRing(link: RingLink.disconnected),
          profile: Profile(),
          setup: FakeRingSetup(),
        ),
      ),
    ),
    'ring-pair': LegacyCase(
      () => _app(
        RingManageScreen(
          ring: _RealRing(link: RingLink.disconnected),
          profile: Profile(),
          setup: FakeRingSetup(
            findAfter: const Duration(milliseconds: 100),
            step: const Duration(milliseconds: 20),
          ),
        ),
      ),
      (t) async {
        await _tap(t, find.byKey(const ValueKey('ring-pair')));
        await _tapText(t, '許可する');
        await settle(t, 1); // 探す
        await settle(t, 3); // 選ぶ
        await _tapText(t, 'A1F3', 2); // 名前
        await t.enterText(find.byType(TextField), _longName);
        await settle(t);
        await _tapText(t, 'この名前にする', 2);
        await settle(t, 2);
      },
    ),
    'ring-pairSearchMissing': LegacyCase(
      () => _app(
        RingManageScreen(
          ring: _RealRing(link: RingLink.disconnected),
          profile: Profile(),
          setup: FakeRingSetup(
            findAfter: const Duration(milliseconds: 100),
            rings: const [],
          ),
        ),
      ),
      (t) async {
        await _tap(t, find.byKey(const ValueKey('ring-pair')));
        await _tapText(t, '許可する');
        await settle(t, 22);
      },
    ),
    // Dialogs and toasts on their own.
    'dialog-forget': LegacyCase(() => _app(const Scaffold()), (t) async {
      unawaited(confirmForget(_ctx(t)));
      await settle(t);
    }),
    'toast': LegacyCase(() => _app(const Scaffold()), (t) async {
      showToast(_ctx(t), '同期できませんでした');
      await t.pump(const Duration(milliseconds: 500));
    }),
    // First-run setup.
    'welcome': LegacyCase(() => _app(WelcomeScreen(flow: _flow()))),
    for (final ios in [true, false]) ...{
      'login-${ios ? 'ios' : 'android'}': LegacyCase(
        () => _app(LoginScreen(flow: _flow(ios: ios))),
      ),
      'login-${ios ? 'ios' : 'android'}-error': LegacyCase(
        () => _app(
          LoginScreen(
            flow: _flow(ios: ios, auth: _FailAuth()),
          ),
        ),
        (t) => _tapText(t, ios ? 'Apple で続ける' : 'Google で続ける'),
      ),
      'done-paired-${ios ? 'ios' : 'android'}': LegacyCase(
        () => _app(
          DoneScreen(
            flow: _flow(ios: ios, ring: _a1f3, name: _longName),
          ),
        ),
      ),
    },
    for (final k in ContactKind.values) ...{
      'contact-${k.name}': LegacyCase(
        () => _app(ContactScreen(flow: _flow(), kind: k)),
      ),
      'contact-${k.name}-invalid': LegacyCase(
        () => _app(ContactScreen(flow: _flow(), kind: k)),
        (t) async {
          await t.enterText(find.byType(TextField), '12ab');
          FocusManager.instance.primaryFocus?.unfocus();
          await settle(t);
        },
      ),
      'code-${k.name}': LegacyCase(
        () => _app(
          CodeScreen(
            flow: _flow(),
            kind: k,
            target: k == ContactKind.email
                ? 'a.very.long.address.for.testing@example.co.jp'
                : '09012345678',
          ),
        ),
      ),
      'code-${k.name}-wrong': LegacyCase(
        () => _app(
          CodeScreen(
            flow: _flow(),
            kind: k,
            target: k == ContactKind.email ? 'a@example.com' : '09012345678',
          ),
        ),
        (t) async {
          await t.enterText(find.byType(TextField), '000000');
          await settle(t);
          await _tapText(t, '確認して続ける');
        },
      ),
      'code-${k.name}-resend': LegacyCase(
        () => _app(CodeScreen(flow: _flow(), kind: k, target: '09012345678')),
        (t) => settle(t, 46),
      ),
    },
    'contact-email-sendFail': LegacyCase(
      () => _app(
        ContactScreen(
          flow: _flow(auth: _FailAuth()),
          kind: ContactKind.email,
        ),
      ),
      (t) async {
        await t.enterText(find.byType(TextField), 'a@example.com');
        await settle(t);
        await _tapText(t, '確認コードを送る');
      },
    ),
    'welcomeBack': LegacyCase(
      () => _app(
        WelcomeBackScreen(
          flow: _flow(
            account: const Account(
              id: 'b',
              method: SignInMethod.phone,
              returning: true,
              gender: Gender.male,
              ringName: _longName,
              ringSerial: 'A1F3',
              recordDays: 289,
              healthConsent: true,
            ),
          ),
        ),
      ),
    ),
    'gender': LegacyCase(() => _app(GenderScreen(flow: _flow()))),
    'bluetooth': LegacyCase(() => _app(BluetoothScreen(flow: _flow()))),
    'bluetooth-denied': LegacyCase(
      () => _app(
        BluetoothScreen(
          flow: _flow(rings: FakeRingSetup(bluetoothGranted: false)),
        ),
      ),
      (t) => _tapText(t, '許可する'),
    ),
    'search': LegacyCase(
      () => _app(
        SearchScreen(
          flow: _flow(rings: _Silent()),
          timeout: const Duration(seconds: 2),
        ),
      ),
    ),
    'search-missing': LegacyCase(
      () => _app(
        SearchScreen(
          flow: _flow(rings: FakeRingSetup(rings: const [])),
          timeout: const Duration(seconds: 2),
        ),
      ),
      (t) => settle(t, 4),
    ),
    'select': LegacyCase(
      () => _app(
        SelectScreen(
          flow: _flow(),
          rings: const [
            _a1f3,
            FoundRing(serial: '7C02', rssi: -78),
            FoundRing(serial: '9B11', rssi: -66, battery: 100),
          ],
        ),
      ),
    ),
    'select-failed': LegacyCase(
      () => _app(
        SelectScreen(
          flow: _flow(rings: _NoConnect()),
          rings: const [_a1f3],
        ),
      ),
      (t) => _tapText(t, 'A1F3'),
    ),
    'name': LegacyCase(() => _app(NameScreen(flow: _flow(ring: _a1f3))), (
      t,
    ) async {
      await t.enterText(find.byType(TextField), _longName);
      await settle(t);
    }),
    'nameConfirm': LegacyCase(
      () => _app(
        NameConfirmScreen(
          flow: _flow(ring: _a1f3),
          name: _longName,
        ),
      ),
    ),
    'consent': LegacyCase(() => _app(ConsentScreen(flow: _flow(ring: _a1f3)))),
    'consent-noRing': LegacyCase(() => _app(ConsentScreen(flow: _flow()))),
    'consent-importing': LegacyCase(
      () => _app(
        ConsentScreen(
          flow: _flow(ring: _a1f3, name: _longName, consent: true),
        ),
      ),
      (t) => t.pump(const Duration(milliseconds: 50)),
    ),
    'consent-imported': LegacyCase(
      () => _app(
        ConsentScreen(
          flow: _flow(ring: _a1f3, name: _longName, consent: true),
        ),
      ),
    ),
    'consent-importFailed': LegacyCase(
      () => _app(
        ConsentScreen(
          flow: _flow(
            ring: _a1f3,
            name: _longName,
            consent: true,
            rings: _NoImport(),
          ),
        ),
      ),
    ),
    'done-unpaired': LegacyCase(() => _app(DoneScreen(flow: _flow()))),
  };
  return c;
}
