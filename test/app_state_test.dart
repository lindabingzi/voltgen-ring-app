import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voltgen_ring/main.dart';
import 'package:voltgen_ring/profile.dart';
import 'package:voltgen_ring/ring/cycle_store.dart';
import 'package:voltgen_ring/ring/ring_device.dart';
import 'package:voltgen_ring/setup/setup_services.dart';
import 'package:voltgen_ring/store/settings.dart';
import 'package:voltgen_ring/store/app_state.dart';

void main() {
  final today = DateTime(2026, 12, 18);

  test('profile comes back after a restart', () async {
    final kv = MemoryKeyValues();
    final a = await AppState.load(kv);
    final p = Profile.fromJson(a[AppState.profileKey]);
    expect(p.setupDone, isFalse);
    a.follow(AppState.profileKey, p, p.toJson);
    p.signedIn(SignInMethod.line, Gender.female);
    await Future<void>.delayed(Duration.zero);

    final b = await AppState.load(kv);
    final q = Profile.fromJson(b[AppState.profileKey]);
    expect(q.setupDone, isTrue);
    expect(q.gender, Gender.female);
    expect(q.signIn, SignInMethod.line);
  });

  test('cycle records, lengths and switches come back', () async {
    final kv = MemoryKeyValues();
    final a = await AppState.load(kv);
    final s = CycleStore(null, today: today);
    a.follow(AppState.cycleKey, s, s.toJson);
    for (final d in [1, 2, 3, 29, 30]) {
      s.toggle(DateTime(2026, 11, d), today: today);
    }
    s.setCycleLength(30);
    s.hideOnHome = true;
    s.lock = true;
    await Future<void>.delayed(Duration.zero);

    final b = await AppState.load(kv);
    final r = CycleStore(null, today: today)..restore(b[AppState.cycleKey]);
    expect(r.hasData, isTrue);
    expect(r.starts, s.starts);
    expect(r.cycleLength, 30);
    expect(r.info.lastStart, s.info.lastStart);
    expect(r.isRecorded(DateTime(2026, 11, 2)), isTrue);
    expect(r.hideOnHome, isTrue);
    expect(r.lock, isTrue);
  });

  test('settings come back; a choice that no longer exists is dropped', () {
    final s = AppSettings()
      ..setMonitor(Monitor.heartRate, '10 分ごと')
      ..setNotice(Notice.weekly, false);
    final j = s.toJson();
    (j['monitor'] as Map)['spo2'] = '毎秒';
    final r = AppSettings()..restore(j);
    expect(r.monitor(Monitor.heartRate), '10 分ごと');
    expect(r.notice(Notice.weekly), isFalse);
    expect(r.monitor(Monitor.spo2), Monitor.spo2.initial);
  });

  test('an interval saved for an on/off-only monitor comes back on', () {
    final r = AppSettings()
      ..restore({
        'monitor': {
          'spo2': '睡眠中',
          'hrv': '30 分ごと',
          'stress': '日中 1 時間ごと',
          'heartRate': '睡眠中',
        },
      });
    expect(r.monitor(Monitor.spo2), 'オン');
    expect(r.monitor(Monitor.hrv), 'オン');
    expect(r.monitor(Monitor.stress), 'オン');
    // Heart rate never offered 睡眠中: it keeps its default.
    expect(r.monitor(Monitor.heartRate), Monitor.heartRate.initial);
    final off = AppSettings()
      ..restore({
        'monitor': {'spo2': 'オフ', 'hrv': 'オフ', 'stress': 'オフ'},
      });
    for (final m in [Monitor.spo2, Monitor.hrv, Monitor.stress]) {
      expect(off.monitor(m), 'オフ', reason: m.name);
      expect(m.options, ['オフ', 'オン']);
    }
  });

  test('broken values read as never saved', () async {
    final kv = MemoryKeyValues()
      ..values[AppState.profileKey] = '{not json'
      ..values[AppState.cycleKey] = '[1,2]'
      ..values[AppState.settingsKey] = '{"monitor": 3, "notice": "x"}';
    final a = await AppState.load(kv);
    expect(a[AppState.profileKey], isNull);
    expect(a[AppState.cycleKey], isNull);
    final s = AppSettings()..restore(a[AppState.settingsKey]);
    expect(s.monitor(Monitor.heartRate), Monitor.heartRate.initial);
    final c = CycleStore(null, today: today)
      ..restore({'recorded': ['x', 5, '2026-12-01'], 'cycleLength': 900});
    expect(c.starts, [DateTime(2026, 12, 1)]);
    expect(c.cycleLength, lessThanOrEqualTo(CycleStore.maxCycle));
  });

  test('a store that fails to write does not throw', () async {
    final a = await AppState.load(_Failing());
    a.save(AppState.profileKey, {'gender': 'male'});
    await Future<void>.delayed(Duration.zero);
    expect(a[AppState.profileKey], {'gender': 'male'});
  });

  testWidgets('second launch: no setup, her look and records are there',
      (t) async {
    final kv = MemoryKeyValues();
    final first = await AppState.load(kv);
    final p = Profile.fromJson(first[AppState.profileKey]);
    await t.pumpWidget(VoltgenApp(
        ring: MockRingDevice(), now: today, showSetup: !p.setupDone,
        profile: p, saved: first));
    await t.pump();
    expect(find.text('ホーム'), findsNothing); // setup first
    p.signedIn(SignInMethod.email, Gender.female, ringName: 'Mochi');
    await t.pump();

    final second = await AppState.load(kv);
    final q = Profile.fromJson(second[AppState.profileKey]);
    await t.pumpWidget(VoltgenApp(
        key: UniqueKey(),
        ring: MockRingDevice(), now: today, showSetup: !q.setupDone,
        profile: q, saved: second));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('ホーム'), findsOneWidget);
    expect(q.ringName, 'Mochi');
    await t.tap(find.text('マイページ'));
    await t.pump(const Duration(seconds: 1));
    // Her look: the cycle row is on マイページ.
    expect(find.text('生理周期'), findsOneWidget);
    expect(find.textContaining('Mochi', findRichText: true), findsWidgets);
    expect(find.textContaining('ルナ', findRichText: true), findsNothing);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 2));
  });
}

class _Failing implements KeyValues {
  @override
  Future<String?> read(String key) async => throw StateError('no disk');
  @override
  Future<void> write(String key, String value) async =>
      throw StateError('no disk');

  @override
  Future<void> clear() async {}
}
