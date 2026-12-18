import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voltgen_ring/device_auth.dart';
import 'package:voltgen_ring/main.dart';
import 'package:voltgen_ring/profile.dart';
import 'package:voltgen_ring/ring/cycle.dart';
import 'package:voltgen_ring/ring/cycle_store.dart';
import 'package:voltgen_ring/ring/ring_device.dart';
import 'package:voltgen_ring/screens/cycle_screen.dart';
import 'package:voltgen_ring/screens/onboarding/setup_services.dart';
import 'package:voltgen_ring/store/app_state.dart';

/// A device whose prompt stays up until the test answers it.
class SlowAuth implements DeviceAuth {
  bool has = true;
  final prompts = <Completer<bool>>[];

  @override
  Future<bool> available() async => has;

  @override
  Future<bool> authenticate(String reason) {
    final c = Completer<bool>();
    prompts.add(c);
    return c.future;
  }
}

const _line = '端末のパスコードを設定してください。';
const _unlock = ValueKey('cycle-unlock');
const _lock = ValueKey('cycle-lock');

void main() {
  final today = DateTime(2027, 1, 20);
  final cycle = CycleInfo(
      lastStart: DateTime(2027, 1, 10), cycleLength: 28, periodLength: 5);
  late SlowAuth auth;
  late DeviceAuth real;

  setUp(() {
    real = deviceAuth;
    deviceAuth = auth = SlowAuth();
  });
  tearDown(() => deviceAuth = real);

  Future<void> open(WidgetTester t, CycleStore s,
      {Size size = const Size(390, 1600), double scale = 1}) async {
    await t.binding.setSurfaceSize(size);
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: CycleScreen(store: s, today: today),
    ));
    await t.pumpAndSettle();
  }

  /// To the device settings and back.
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

  testWidgets('a second tap does not ask the device again', (t) async {
    await open(t, CycleStore(cycle, today: today)..lock = true);
    await t.tap(find.byKey(_unlock));
    await t.pump();
    await t.tap(find.byKey(_unlock));
    await t.pump();
    expect(auth.prompts, hasLength(1));
    expect(shown(t), isFalse);

    // Refused: the button asks again.
    auth.prompts.single.complete(false);
    await t.pumpAndSettle();
    expect(shown(t), isFalse);
    await t.tap(find.byKey(_unlock));
    await t.pump();
    expect(auth.prompts, hasLength(2));
    auth.prompts.last.complete(true);
    await t.pumpAndSettle();
    expect(shown(t), isTrue);
  });

  testWidgets('the passcode line goes once the device has one', (t) async {
    addTearDown(() => t.binding
        .handleAppLifecycleStateChanged(AppLifecycleState.resumed));
    auth.has = false;
    final s = CycleStore(cycle, today: today);
    await open(t, s);
    await t.tap(find.byKey(_lock));
    await t.pumpAndSettle();
    expect(find.text(_line), findsOneWidget);

    // Still none after coming back: the line stays.
    await away(t);
    expect(find.text(_line), findsOneWidget);

    // She sets a passcode in the device settings and comes back.
    auth.has = true;
    await away(t);
    expect(find.text(_line), findsNothing);
    expect(s.lock, isFalse);
  });

  testWidgets('the same on the lock view', (t) async {
    addTearDown(() => t.binding
        .handleAppLifecycleStateChanged(AppLifecycleState.resumed));
    auth.has = false;
    await open(t, CycleStore(cycle, today: today)..lock = true);
    await t.tap(find.byKey(_unlock));
    await t.pump();
    auth.prompts.single.complete(false);
    await t.pumpAndSettle();
    expect(find.text(_line), findsOneWidget);

    auth.has = true;
    await away(t);
    expect(find.text(_line), findsNothing);
    // Coming back never opens it.
    expect(shown(t), isFalse);
    expect(auth.prompts, hasLength(1));
  });

  testWidgets('a prompt answered after leaving the page does nothing',
      (t) async {
    await open(t, CycleStore(cycle, today: today)..lock = true);
    await t.tap(find.byKey(_unlock));
    await t.pump();
    await t.pumpWidget(const MaterialApp(home: SizedBox()));
    auth.prompts.single.complete(true);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });

  testWidgets('locked: no content, no switch, nothing said about the cycle',
      (t) async {
    final h = t.ensureSemantics();
    await open(t, CycleStore(cycle, today: today)..lock = true);
    expect(find.byKey(_lock), findsNothing);
    expect(find.byKey(const ValueKey('cycle-hide')), findsNothing);
    expect(find.byKey(const ValueKey('cycle-today')), findsNothing);
    expect(find.byKey(const ValueKey('cycle-next')), findsNothing);
    expect(find.bySemanticsLabel(RegExp(r'日目|予定|\d+月')), findsNothing);
    h.dispose();
  });

  testWidgets('re-locked in the background: the first frame back is closed',
      (t) async {
    addTearDown(() => t.binding
        .handleAppLifecycleStateChanged(AppLifecycleState.resumed));
    await open(t, CycleStore(cycle, today: today)..lock = true);
    await t.tap(find.byKey(_unlock));
    await t.pump();
    auth.prompts.single.complete(true);
    await t.pumpAndSettle();
    expect(shown(t), isTrue);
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
    // One frame only.
    await t.pump();
    expect(shown(t), isFalse);
    expect(find.textContaining('日目', findRichText: true), findsNothing);
  });

  for (final scale in const [1.0, 2.0]) {
    testWidgets('lock view with its line at 320 pt x$scale', (t) async {
      auth.has = false;
      await open(t, CycleStore(cycle, today: today)..lock = true,
          size: const Size(320, 568), scale: scale);
      await t.tap(find.byKey(_unlock));
      await t.pump();
      auth.prompts.single.complete(false);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.text(_line), findsOneWidget);
      // The label stays on one line inside the 52 pt pill.
      final label = t.getSize(find.text('ロックを解除'));
      expect(label.height, lessThanOrEqualTo(52));
      expect(label.width,
          lessThanOrEqualTo(t.getSize(find.byKey(_unlock)).width));
      expect(label.height, lessThan(scale * 16 * 2));
    });
  }

  testWidgets('restored with the lock on: home hides from the first frame',
      (t) async {
    final now = DateTime(2026, 12, 18);
    final src = CycleStore(
        CycleInfo(lastStart: DateTime(2026, 12, 10)),
        today: now)
      ..lock = true;
    final kv = MemoryKeyValues()
      ..values[AppState.cycleKey] = jsonEncode(src.toJson());
    late AppState saved;
    await t.runAsync(() async => saved = await AppState.load(kv));
    await t.pumpWidget(VoltgenApp(
      ring: MockRingDevice(),
      now: now,
      saved: saved,
      profile: Profile(gender: Gender.female, setupDone: true),
    ));
    // The first frame, before anything settles.
    expect(find.byKey(const ValueKey('cycle-card')), findsOneWidget);
    expect(find.text('リズム'), findsOneWidget);
    expect(find.textContaining('日目', findRichText: true), findsNothing);
    await t.pumpAndSettle();
    expect(find.text('リズム'), findsOneWidget);
    expect(find.textContaining('日目', findRichText: true), findsNothing);

    // And the page behind it opens closed.
    await t.tap(find.byKey(const ValueKey('cycle-card')));
    await t.pump();
    expect(find.textContaining('次の生理'), findsNothing);
    await t.pumpAndSettle();
    expect(find.byKey(_unlock), findsOneWidget);
    expect(find.textContaining('次の生理'), findsNothing);
  });
}
