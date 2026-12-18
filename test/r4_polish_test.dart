import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voltgen_ring/main.dart';
import 'package:voltgen_ring/profile.dart';
import 'package:voltgen_ring/ring/ring_device.dart';
import 'package:voltgen_ring/screens/activity/interval_walk.dart';
import 'package:voltgen_ring/screens/activity/record_workout.dart';
import 'package:voltgen_ring/screens/detail/all_data_screen.dart';
import 'package:voltgen_ring/screens/detail/metric_detail_screen.dart';
import 'package:voltgen_ring/screens/detail/metrics.dart';
import 'package:voltgen_ring/screens/onboarding/consent_screen.dart';
import 'package:voltgen_ring/screens/onboarding/done_screen.dart';
import 'package:voltgen_ring/screens/onboarding/login_screen.dart';
import 'package:voltgen_ring/screens/onboarding/name_screen.dart';
import 'package:voltgen_ring/screens/onboarding/setup_flow.dart';
import 'package:voltgen_ring/screens/onboarding/setup_services.dart';
import 'package:voltgen_ring/screens/onboarding/welcome_back_screen.dart';
import 'package:voltgen_ring/screens/settings/monitoring_screen.dart';
import 'package:voltgen_ring/screens/settings/profile_screens.dart';
import 'package:voltgen_ring/screens/settings/ring_manage_screen.dart';
import 'package:voltgen_ring/screens/settings/settings_state.dart';
import 'package:voltgen_ring/theme/tokens.dart';

// Round-4 polish: one test per walkthrough finding.

final today = DateTime(2026, 12, 12);

Widget _app(Widget home) => MaterialApp(theme: buildTheme(), home: home);

SetupFlow _flow({FoundRing? ring, String? name, bool consent = false}) =>
    SetupFlow(
      auth: FakeAuthService(delay: const Duration(milliseconds: 10)),
      rings: FakeRingSetup(
        findAfter: const Duration(milliseconds: 100),
        step: const Duration(milliseconds: 20),
      ),
      isIOS: true,
      onDone: (_, _) {},
    )
      ..account = const Account(id: 'a', method: SignInMethod.email)
      ..gender = Gender.female
      ..ring = ring
      ..ringName = name
      ..consent = consent;

const _ring = FoundRing(serial: 'A1F3', rssi: -48, battery: 78);

void main() {
  testWidgets('1 a night sits under its wake date on 日 and 週', (t) async {
    await t.pumpWidget(VoltgenApp(ring: MockRingDevice(), now: today));
    await t.pumpAndSettle();
    await t.tap(find.text('睡眠').last);
    await t.pumpAndSettle();
    // 12/12 is a Saturday: the night that ended that morning.
    expect(find.text('12月12日(土)'), findsOneWidget);
    expect(find.textContaining('の夜'), findsNothing);
    await t.tap(find.byKey(const ValueKey('range-week')));
    await t.pumpAndSettle();
    // The same night is the last bar of 週, under 土.
    final bar = find.byWidgetPredicate((w) =>
        w is Semantics && (w.properties.label ?? '').startsWith('12月12日 '));
    expect(bar, findsOneWidget);
    expect(find.descendant(of: bar, matching: find.text('土')), findsOneWidget);
  });

  group('2 setup step counters', () {
    testWidgets('consent is 6 / 6; the sync after it has no counter',
        (t) async {
      await t.pumpWidget(_app(ConsentScreen(flow: _flow(ring: _ring))));
      await t.pump();
      expect(find.text('6 / 6'), findsOneWidget);
      // Already agreed: straight to the sync.
      await t.pumpWidget(
          _app(ConsentScreen(
              key: UniqueKey(), flow: _flow(ring: _ring, consent: true))));
      await t.pump();
      expect(find.textContaining(' / 6'), findsNothing);
      expect(find.text('記録を\n同期しています'), findsOneWidget);
      await t.pump(const Duration(seconds: 5));
      await t.pumpWidget(const SizedBox());
    });
  });

  group('3 rename', () {
    testWidgets('from リング: 名前を変える, no setup footnote', (t) async {
      await t.pumpWidget(_app(RingManageScreen(
          ring: MockRingDevice(), profile: Profile(ringName: 'ソラ'))));
      await t.pump();
      await t.tap(find.byKey(const ValueKey('ring-rename')));
      await t.pumpAndSettle();
      expect(find.byType(NameScreen), findsOneWidget);
      expect(find.text('名前を変える'), findsOneWidget);
      expect(find.text('リングに\n名前をつける'), findsNothing);
      expect(find.text('名前はいつでも変更できます'), findsNothing);
      expect(find.text('あとで'), findsNothing);
    });

    testWidgets('in setup: the setup heading and footnote stay', (t) async {
      await t.pumpWidget(_app(NameScreen(flow: _flow(ring: _ring))));
      await t.pump();
      expect(find.text('リングに\n名前をつける'), findsOneWidget);
      expect(find.text('名前はいつでも変更できます'), findsOneWidget);
      expect(find.text('5 / 6'), findsOneWidget);
    });
  });

  group('4 + 5 account', () {
    testWidgets('every row of the action list has a chevron', (t) async {
      await t.pumpWidget(_app(AccountScreen(profile: Profile())));
      for (final k in ['sign-out', 'delete-account']) {
        expect(
            find.descendant(
                of: find.byKey(ValueKey(k)),
                matching: find.byIcon(Icons.chevron_right)),
            findsOneWidget,
            reason: k);
      }
      final h = ['sign-out', 'delete-account']
          .map((k) => t.getSize(find.byKey(ValueKey(k))).height)
          .toSet();
      expect(h, hasLength(1));
    });

    testWidgets('削除する is destructive; ログアウト is not', (t) async {
      await t.pumpWidget(_app(AccountScreen(profile: Profile())));
      await t.tap(find.byKey(const ValueKey('delete-account')));
      await t.pumpAndSettle();
      expect(t.widget<Text>(find.text('削除する')).style!.color,
          Tk.destructive);
      expect(Tk.destructive, isNot(Tk.heart));
      await t.tap(find.text('キャンセル'));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('sign-out')));
      await t.pumpAndSettle();
      expect(find.text('ログアウト'), findsNWidgets(2)); // row and button
      expect(t.widget<Text>(find.text('ログアウト').last).style!.color, Tk.ink);
    });
  });

  group('6 charts', () {
    testWidgets('bars start at zero: 96 and 98 look close', (t) async {
      expect(BarChart.barHeight([96, 98], 96, 140), closeTo(140 * 96 / 98, .01));
      expect(BarChart.barHeight([96, 98], 98, 140), 140);
      // A signed change grows up and down from one zero line.
      expect(BarChart.barHeight([-.3, .1], -.3, 140), closeTo(105, .01));
      expect(BarChart.barHeight([-.3, .1], .1, 140), closeTo(35, .01));
      await t.pumpWidget(_app(Scaffold(
          body: BarChart(
              values: const [-.3, .1, null],
              labels: const ['', '', ''],
              color: Tk.grey1))));
      expect(t.takeException(), isNull);
    });

    test('stress has no data colour of its own and borrows none', () {
      expect(Metric.stress.color, Tk.grey1);
      for (final c in [Tk.sleepDeep, Tk.sleepLight, Tk.hrv, Tk.heart]) {
        expect(Metric.stress.color, isNot(c));
      }
    });
  });

  group('7 blood pressure', () {
    testWidgets('mmHg wherever the value appears', (t) async {
      expect(Metric.bp.unit, 'mmHg');
      await t.pumpWidget(
          _app(AllDataScreen(ring: MockRingDevice(), today: today)));
      await t.pumpAndSettle();
      await t.scrollUntilVisible(
          find.byKey(const ValueKey('metric-bp')), 200,
          scrollable: find.byType(Scrollable).first);
      expect(
          find.descendant(
              of: find.byKey(const ValueKey('metric-bp')),
              matching: find.textContaining('mmHg')),
          findsOneWidget);
      await t.pumpWidget(_app(MetricDetailScreen(
          ring: MockRingDevice(), today: today, metric: Metric.bp)));
      await t.pumpAndSettle();
      expect(find.textContaining('mmHg', findRichText: true), findsWidgets);
    });

    testWidgets('its monitoring row is as tall as its peers', (t) async {
      await t.pumpWidget(_app(MonitoringScreen(settings: AppSettings())));
      final h = {
        for (final m in Monitor.values)
          if (m != Monitor.temp)
            t.getSize(find.byKey(ValueKey('monitor-${m.name}'))).height,
      };
      expect(h, hasLength(1));
    });
  });

  testWidgets('8 both workout results share one structure', (t) async {
    for (final page in [
      const WorkoutDoneScreen(sport: 'ヨガ', elapsed: Duration(minutes: 12)),
      const IntervalSummaryScreen(
          plan: IntervalPlan(), walked: Duration(minutes: 30)),
    ]) {
      await t.pumpWidget(_app(page));
      await t.pump();
      expect(find.byType(WorkoutResult), findsOneWidget);
      expect(find.byKey(const ValueKey('workout-figures')), findsOneWidget);
      expect(find.text('時間'), findsOneWidget);
      expect(find.text('おつかれさまでした'), findsOneWidget);
    }
  });

  testWidgets('9 copy that broke badly is shorter or split', (t) async {
    await t.pumpWidget(_app(LoginScreen(flow: _flow())));
    expect(find.text('続けると、利用規約と\nプライバシーポリシーに同意します。'),
        findsOneWidget);
    await t.pumpWidget(_app(WelcomeBackScreen(
        flow: _flow()
          ..account = const Account(
              id: 'b',
              method: SignInMethod.email,
              returning: true,
              gender: Gender.female,
              ringName: 'ルナ',
              recordDays: 3))));
    expect(find.text('リングをつなぎ直してください。'), findsOneWidget);
  });

  testWidgets('10 unnamed ring: リング on done and on マイページ', (t) async {
    await t.pumpWidget(_app(DoneScreen(flow: _flow(ring: _ring))));
    expect(find.text('リングの準備が\nできました'), findsOneWidget);
    await t.pumpWidget(VoltgenApp(ring: MockRingDevice(), now: today));
    await t.pumpAndSettle();
    await t.tap(find.text('マイページ'));
    await t.pumpAndSettle();
    expect(find.text('ルナ'), findsNothing);
  });

  testWidgets('11 consent names the true place: this phone', (t) async {
    await t.pumpWidget(_app(ConsentScreen(flow: _flow(ring: _ring))));
    expect(find.text('このスマホ'), findsOneWidget);
    expect(find.text('あなたのアカウント'), findsNothing);
  });
}
