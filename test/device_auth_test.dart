import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voltgen_ring/device_auth.dart';
import 'package:voltgen_ring/ring/cycle.dart';
import 'package:voltgen_ring/ring/cycle_store.dart';
import 'package:voltgen_ring/screens/cycle_screen.dart';

/// The device unlock the test drives.
class FakeAuth implements DeviceAuth {
  FakeAuth({this.has = true, this.allow = true, this.error});
  bool has;
  bool allow;
  Object? error;
  final reasons = <String>[];

  @override
  Future<bool> available() async {
    if (error != null) throw error!;
    return has;
  }

  @override
  Future<bool> authenticate(String reason) async {
    reasons.add(reason);
    if (error != null) throw error!;
    return allow;
  }
}

const _line = '端末のパスコードを設定してください。';
const _unlock = ValueKey('cycle-unlock');

void main() {
  final today = DateTime(2027, 1, 20);
  final cycle = CycleInfo(
      lastStart: DateTime(2027, 1, 10), cycleLength: 28, periodLength: 5);
  late FakeAuth fake;
  late DeviceAuth real;

  setUp(() {
    real = deviceAuth;
    deviceAuth = fake = FakeAuth();
  });
  tearDown(() => deviceAuth = real);

  Future<void> open(WidgetTester t, CycleStore s) async {
    await t.binding.setSurfaceSize(const Size(390, 1600));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
        MaterialApp(home: CycleScreen(store: s, today: today)));
    await t.pumpAndSettle();
  }

  /// To the background and back.
  Future<void> away(WidgetTester t) async {
    for (final s in const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      t.binding.handleAppLifecycleStateChanged(s);
    }
    await t.pumpAndSettle();
  }

  bool shown(WidgetTester t) =>
      find.textContaining('次の生理').evaluate().isNotEmpty;

  group('device auth', () {
    test('a cancelled prompt is a refusal', () async {
      fake.allow = false;
      expect(await deviceAuthenticate(reason: 'r'), isFalse);
      fake.allow = true;
      expect(await deviceAuthenticate(reason: 'r'), isTrue);
    });

    test('a platform error is a refusal, not a crash', () async {
      fake.error = StateError('no activity');
      expect(await deviceAuthenticate(reason: 'r'), isFalse);
      expect(await deviceAuthAvailable(), isFalse);
    });

    test('without the native side nothing is available or allowed', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      deviceAuth = real;
      expect(await deviceAuthAvailable(), isFalse);
      expect(await deviceAuthenticate(reason: 'r'), isFalse);
    });

    test('the reason is short Japanese', () {
      expect(cycleUnlockReason, '生理周期を開きます');
    });
  });

  group('cycle lock', () {
    testWidgets('never opens on a plain tap: the device is asked',
        (t) async {
      fake.allow = false;
      await open(t, CycleStore(cycle, today: today)..lock = true);
      expect(shown(t), isFalse);
      // Cancelled or failed: still closed.
      await t.tap(find.byKey(_unlock));
      await t.pumpAndSettle();
      expect(shown(t), isFalse);
      expect(find.text(_line), findsNothing);
      fake.allow = true;
      await t.tap(find.byKey(_unlock));
      await t.pumpAndSettle();
      expect(shown(t), isTrue);
      expect(fake.reasons, [cycleUnlockReason, cycleUnlockReason]);
    });

    testWidgets('a platform error keeps it closed and does not crash',
        (t) async {
      fake.error = StateError('boom');
      await open(t, CycleStore(cycle, today: today)..lock = true);
      await t.tap(find.byKey(_unlock));
      await t.pumpAndSettle();
      expect(shown(t), isFalse);
      expect(t.takeException(), isNull);

      // The same when the callback given to the store throws.
      fake.error = null;
      await open(
          t,
          CycleStore(cycle,
              today: today, authenticate: () async => throw StateError('x'))
            ..lock = true);
      await t.tap(find.byKey(_unlock));
      await t.pumpAndSettle();
      expect(shown(t), isFalse);
      expect(t.takeException(), isNull);
    });

    testWidgets('a device without a passcode stays closed and says why',
        (t) async {
      fake
        ..has = false
        ..allow = false;
      await open(t, CycleStore(cycle, today: today)..lock = true);
      await t.tap(find.byKey(_unlock));
      await t.pumpAndSettle();
      expect(shown(t), isFalse);
      expect(find.text(_line), findsOneWidget);
    });

    testWidgets('the switch stays off when the device cannot lock',
        (t) async {
      fake.has = false;
      final s = CycleStore(cycle, today: today);
      await open(t, s);
      await t.tap(find.byKey(const ValueKey('cycle-lock')));
      await t.pumpAndSettle();
      expect(s.lock, isFalse);
      expect(find.text(_line), findsOneWidget);

      // A passcode was set meanwhile: it turns on and the line goes.
      fake.has = true;
      await t.tap(find.byKey(const ValueKey('cycle-lock')));
      await t.pumpAndSettle();
      expect(s.lock, isTrue);
      expect(find.text(_line), findsNothing);
      // Turning it off never asks the device.
      fake.has = false;
      await t.tap(find.byKey(const ValueKey('cycle-lock')));
      await t.pumpAndSettle();
      expect(s.lock, isFalse);
      expect(find.text(_line), findsNothing);
    });

    testWidgets('leaving the app closes the page again', (t) async {
      addTearDown(() => t.binding
          .handleAppLifecycleStateChanged(AppLifecycleState.resumed));
      final s = CycleStore(cycle, today: today)..lock = true;
      await open(t, s);
      await t.tap(find.byKey(_unlock));
      await t.pumpAndSettle();
      expect(shown(t), isTrue);
      // The unlock prompt and the control centre only make it inactive.
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await t.pump();
      expect(shown(t), isTrue);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pump();
      expect(shown(t), isTrue);
      await away(t);
      expect(shown(t), isFalse);
      expect(find.byKey(_unlock), findsOneWidget);

      // Without the lock the page stays as it is.
      s.lock = false;
      await t.tap(find.byKey(_unlock));
      await t.pumpAndSettle();
      await away(t);
      expect(shown(t), isTrue);
    });

    testWidgets('an unlock on a separate passcode screen stays open',
        (t) async {
      addTearDown(() => t.binding
          .handleAppLifecycleStateChanged(AppLifecycleState.resumed));
      await open(t, CycleStore(cycle, today: today)..lock = true);
      // Older Android: the passcode screen covers the app, the result
      // comes first and the app is shown again after it.
      for (final s in const [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        t.binding.handleAppLifecycleStateChanged(s);
      }
      await t.tap(find.byKey(_unlock), warnIfMissed: false);
      await t.pump();
      for (final s in const [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        t.binding.handleAppLifecycleStateChanged(s);
      }
      await t.pumpAndSettle();
      expect(fake.reasons, hasLength(1));
      expect(shown(t), isTrue);
    });

    testWidgets('a locked page does not show on home', (t) async {
      final s = CycleStore(cycle, today: today)..lock = true;
      expect(s.hideOnHome, isFalse);
      await t.pumpWidget(MaterialApp(
          home: Scaffold(body: CycleCard(store: s, today: today))));
      final h = t.ensureSemantics();
      expect(find.text('リズム'), findsOneWidget);
      expect(find.textContaining('日目'), findsNothing);
      final label = t
          .getSemantics(find.byKey(const ValueKey('cycle-card')))
          .getSemanticsData()
          .label;
      expect(label, isNot(contains('日目')));
      expect(label, isNot(contains('生理')));
      h.dispose();

      s.lock = false;
      await t.pump();
      expect(find.textContaining('日目'), findsOneWidget);
    });
  });
}
