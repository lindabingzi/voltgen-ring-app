import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voltgen_ring/main.dart';
import 'package:voltgen_ring/profile.dart';
import 'package:voltgen_ring/ring/cycle.dart';
import 'package:voltgen_ring/ring/cycle_store.dart';
import 'package:voltgen_ring/ring/models.dart';
import 'package:voltgen_ring/ring/ring_device.dart';
import 'package:voltgen_ring/screens/activity/interval_walk.dart';
import 'package:voltgen_ring/screens/activity/record_workout.dart';
import 'package:voltgen_ring/screens/activity/relax.dart';
import 'package:voltgen_ring/screens/cycle_screen.dart';
import 'package:voltgen_ring/screens/detail/all_data_screen.dart';
import 'package:voltgen_ring/screens/detail/metric_detail_screen.dart';
import 'package:voltgen_ring/screens/detail/metrics.dart';
import 'package:voltgen_ring/screens/onboarding/setup_services.dart';
import 'package:voltgen_ring/screens/settings/data_ai_screen.dart';
import 'package:voltgen_ring/screens/settings/health_consent_screen.dart';
import 'package:voltgen_ring/screens/settings/help_screen.dart';
import 'package:voltgen_ring/screens/settings/monitoring_screen.dart';
import 'package:voltgen_ring/screens/settings/notify_screen.dart';
import 'package:voltgen_ring/screens/settings/profile_screens.dart';
import 'package:voltgen_ring/screens/settings/settings_state.dart';

// Every screen must lay out without overflow on a small phone and with
// enlarged text.
void main() {
  final today = DateTime(2026, 12, 12);
  final cycle = CycleInfo(lastStart: DateTime(2026, 12, 2));
  final cases = <String, Widget Function()>{
    'app': () => VoltgenApp(ring: MockRingDevice(), now: today, cycle: cycle),
    'off': () => VoltgenApp(ring: MockRingDevice(initial: const RingStatus(link: RingLink.disconnected, name: 'ルナ')), now: today),
    'sync': () => VoltgenApp(ring: MockRingDevice(initial: const RingStatus(link: RingLink.syncing, name: 'ルナ')), now: today),
    'relaxStart': () => const MaterialApp(home: RelaxStartScreen()),
    'relaxRun': () => const MaterialApp(home: RelaxSessionScreen(total: Duration(minutes: 1))),
    'relaxDone': () => const MaterialApp(home: RelaxResultScreen(done: Duration(minutes: 1))),
    'iwIntro': () => const MaterialApp(home: IntervalIntroScreen()),
    'iwRun': () => const MaterialApp(home: IntervalSessionScreen(plan: IntervalPlan())),
    'iwSum': () => const MaterialApp(home: IntervalSummaryScreen(plan: IntervalPlan(), walked: Duration(minutes: 30))),
    'pick': () => const MaterialApp(home: SportPickerScreen()),
    'rec': () => const MaterialApp(home: WorkoutRecordingScreen(sport: '筋力トレーニング')),
    'cycle': () => MaterialApp(home: CycleScreen(store: CycleStore(cycle, today: today), today: today)),
    'cycleEmpty': () => MaterialApp(home: CycleScreen(store: CycleStore(null, today: today), today: today)),
    'cycleLock': () => MaterialApp(home: CycleScreen(store: CycleStore(cycle, today: today)..lock = true, today: today)),
    'allData': () => MaterialApp(home: AllDataScreen(ring: MockRingDevice(), today: today)),
    for (final m in Metric.values)
      for (final r in DetailRange.values)
        if (r != DetailRange.day || m.intraday)
          'detail-${m.name}-${r.name}': () => MaterialApp(home: MetricDetailScreen(ring: MockRingDevice(), today: today, metric: m, initial: r)),
    'monitoring': () => MaterialApp(home: MonitoringScreen(settings: AppSettings())),
    'interval': () => MaterialApp(home: IntervalScreen(monitor: Monitor.stress, settings: AppSettings())),
    'notify': () => MaterialApp(home: NotifyScreen(settings: AppSettings())),
    'help': () => const MaterialApp(home: HelpScreen()),
    'dataAi': () => MaterialApp(home: DataAiScreen(ring: MockRingDevice(), today: today)),
    'account': () => MaterialApp(home: AccountScreen(profile: Profile(signIn: SignInMethod.email))),
    'consent': () => MaterialApp(home: HealthConsentScreen(profile: Profile())),
  };
  for (final size in const [Size(320, 568), Size(390, 844)]) {
    for (final scale in const [1.0, 1.3]) {
      for (final e in cases.entries) {
        testWidgets('${e.key} ${size.width} x$scale', (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.view.reset);
          addTearDown(tester.platformDispatcher.clearAllTestValues);
          await tester.pumpWidget(e.value());
          await tester.pump(const Duration(seconds: 5));
          if (e.key == 'app') {
            for (final t in ['睡眠', '運動＆休息', 'マイページ']) {
              await tester.tap(find.text(t).last);
              await tester.pump(const Duration(seconds: 1));
              if (t == '睡眠') {
                await tester.tap(find.byKey(const ValueKey('range-week')));
                await tester.pump(const Duration(seconds: 1));
                await tester.tap(find.byKey(const ValueKey('range-month')));
                await tester.pump(const Duration(seconds: 1));
              }
            }
          }
          await tester.pumpWidget(const SizedBox());
        });
      }
    }
  }
}
