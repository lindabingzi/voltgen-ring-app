import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voltgen_ring/main.dart';
import 'package:voltgen_ring/profile.dart';
import 'package:voltgen_ring/ring/models.dart';
import 'package:voltgen_ring/ring/qc_ring_device.dart';
import 'package:voltgen_ring/ring/ring_device.dart';
import 'package:voltgen_ring/screens/onboarding/setup_services.dart';
import 'package:voltgen_ring/screens/settings/profile_screens.dart';
import 'package:voltgen_ring/screens/settings/settings_state.dart';
import 'package:voltgen_ring/store/app_state.dart';

/// A pairable ring whose forget can be held open.
class _Ring implements RingDevice, RingPairing {
  int forgetCalls = 0;
  bool bound = true;
  Completer<void>? gate;
  bool failForget = false;

  @override
  Stream<RingStatus> get status =>
      Stream.value(const RingStatus(link: RingLink.disconnected));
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
    forgetCalls++;
    await gate?.future;
    if (failForget) throw StateError('bridge');
    bound = false;
  }

  @override
  Future<String?> boundId() async => bound ? 'AA:BB' : null;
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
  await t.pump(const Duration(seconds: 3));
}

Future<void> _openAccount(WidgetTester t) async {
  await t.tap(find.text('マイページ'));
  await _settle(t);
  await t.tap(find.text('アカウント'));
  await _settle(t);
}

Future<(AppState, Profile)> _app(
  WidgetTester t,
  MemoryKeyValues kv, {
  required RingDevice ring,
  Future<void> Function()? deleteRecords,
}) async {
  final saved = await AppState.load(kv);
  final profile = Profile.fromJson(saved[AppState.profileKey]);
  await t.pumpWidget(VoltgenApp(
    ring: ring,
    now: DateTime(2026, 12, 12),
    profile: profile,
    saved: saved,
    ringSetup: FakeRingSetup(),
    deleteRecords: deleteRecords,
  ));
  await _settle(t);
  return (saved, profile);
}

void main() {
  tearDown(() => appSettings.restore(const {}));

  testWidgets('two quick taps on アカウントを削除 ask once', (t) async {
    final kv = _phone();
    await _app(t, kv, ring: MockRingDevice());
    await _openAccount(t);
    await t.tap(find.text('アカウントを削除'));
    await t.tap(find.text('アカウントを削除'), warnIfMissed: false);
    await _settle(t);
    expect(find.text('アカウントを削除しますか？'), findsOneWidget);
    await t.tap(find.text('キャンセル'));
    await _settle(t);
    // Nothing else asks once the question is answered.
    expect(find.text('アカウントを削除しますか？'), findsNothing);
    expect(find.byType(AccountScreen), findsOneWidget);
    await _close(t);
  });

  testWidgets('two quick taps on ログアウト ask once', (t) async {
    final kv = _phone();
    await _app(t, kv, ring: MockRingDevice());
    await _openAccount(t);
    await t.tap(find.text('ログアウト'));
    await t.tap(find.text('ログアウト'), warnIfMissed: false);
    await _settle(t);
    expect(find.text('ログアウトしますか？'), findsOneWidget);
    await t.tap(find.text('キャンセル'));
    await _settle(t);
    expect(find.text('ログアウトしますか？'), findsNothing);
    await _close(t);
  });

  testWidgets('削除する tapped twice: one delete, and a failure still says so',
      (t) async {
    final kv = _phone();
    var deleted = 0;
    await _app(t, kv,
        ring: MockRingDevice(),
        deleteRecords: () async {
          deleted++;
          throw StateError('disk');
        });
    await _openAccount(t);
    await t.tap(find.text('アカウントを削除'));
    await _settle(t);
    await t.tap(find.text('削除する'));
    await t.tap(find.text('削除する'), warnIfMissed: false);
    await _settle(t);
    expect(deleted, 1);
    expect(find.byType(AccountScreen), findsOneWidget);
    expect(find.text('削除できませんでした'), findsOneWidget);
    await _close(t);
  });

  testWidgets(
      'ログアウト while a delete is still running does not start a second one',
      (t) async {
    final kv = _phone();
    final ring = _Ring()..gate = Completer<void>();
    var deleted = 0;
    await _app(t, kv, ring: ring, deleteRecords: () async => deleted++);
    await _openAccount(t);
    await t.tap(find.text('アカウントを削除'));
    await _settle(t);
    await t.tap(find.text('削除する'));
    await _settle(t);
    expect(ring.forgetCalls, 1);
    // The ring is slow to let go: she goes back and signs out instead.
    await t.tap(find.byKey(const ValueKey('back')));
    await _settle(t);
    await t.tap(find.text('アカウント'));
    await _settle(t);
    await t.tap(find.text('ログアウト'));
    await _settle(t);
    await t.tap(find.text('ログアウト').last);
    await _settle(t);
    expect(ring.forgetCalls, 1);
    ring.gate!.complete();
    await _settle(t);
    expect(deleted, 1);
    expect(kv.values, isEmpty);
    expect(find.text('はじめる'), findsOneWidget);
    expect(Navigator.of(t.element(find.text('はじめる'))).canPop(), isFalse);
    await _close(t);
  });

  testWidgets(
      'a delete that fails after the ring was let go: the ring name goes',
      (t) async {
    final kv = _phone();
    final ring = _Ring();
    final (_, profile) = await _app(t, kv,
        ring: ring, deleteRecords: () async => throw StateError('disk'));
    await _openAccount(t);
    await t.tap(find.text('アカウントを削除'));
    await _settle(t);
    await t.tap(find.text('削除する'));
    await _settle(t);
    expect(find.text('削除できませんでした'), findsOneWidget);
    expect(ring.bound, isFalse);
    // No ring is bound any more: the app must not go on naming one.
    expect(profile.ringName, isNull);
    expect(profile.setupDone, isTrue);
    await t.pump(const Duration(seconds: 3));
    await _close(t);
  });

  testWidgets('a delete that fails before the ring was let go keeps the name',
      (t) async {
    final kv = _phone();
    final ring = _Ring();
    final (_, profile) = await _app(t, kv, ring: ring,
        deleteRecords: () async => throw StateError('disk'));
    ring.failForget = true;
    await _openAccount(t);
    await t.tap(find.text('アカウントを削除'));
    await _settle(t);
    await t.tap(find.text('削除する'));
    await _settle(t);
    expect(find.text('削除できませんでした'), findsOneWidget);
    expect(profile.ringName, 'ルナ');
    await t.pump(const Duration(seconds: 3));
    await _close(t);
  });
}
