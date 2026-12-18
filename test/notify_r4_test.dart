import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voltgen_ring/main.dart';
import 'package:voltgen_ring/notify/notifier.dart';
import 'package:voltgen_ring/notify/notify_host.dart';
import 'package:voltgen_ring/notify/notify_policy.dart';
import 'package:voltgen_ring/profile.dart';
import 'package:voltgen_ring/ring/models.dart';
import 'package:voltgen_ring/ring/ring_device.dart';
import 'package:voltgen_ring/screens/settings/settings_state.dart';
import 'package:voltgen_ring/screens/weekly_screen.dart';
import 'package:voltgen_ring/store/app_state.dart';

/// A ring whose days are given per test; reads can be held back.
class _Ring implements RingDevice {
  _Ring({this.asleep});

  int? Function(DateTime day)? asleep;
  int? Function(DateTime day)? rhr;

  /// While set, every read waits for it.
  Completer<void>? hold;
  final _status = StreamController<RingStatus>.broadcast();

  void synced(int? battery) {
    _status.add(RingStatus(link: RingLink.syncing, batteryPercent: battery));
    _status.add(RingStatus(link: RingLink.connected, batteryPercent: battery));
  }

  @override
  Stream<RingStatus> get status => _status.stream;

  @override
  Future<void> sync() async {}

  @override
  Future<DailySummary> summaryFor(DateTime day) async {
    final h = hold;
    if (h != null) await h.future;
    final m = asleep?.call(day);
    return DailySummary(
      day: day,
      night: m == null
          ? null
          : SleepNight(
              bedtime: day.subtract(const Duration(hours: 1)),
              segments: [SleepSegment(SleepStage.light, 0, m)]),
      restingHeartRate: rhr?.call(day),
    );
  }
}

void main() {
  late _Ring ring;
  late FakeNotifier fake;
  late AppSettings settings;
  late AppState saved;
  late DateTime now;

  NotifyPolicy policy() => NotifyPolicy(
      ring: ring,
      notifier: fake,
      settings: settings,
      saved: saved,
      clock: Clock(() => now));

  setUp(() {
    ring = _Ring(asleep: (_) => 420);
    fake = FakeNotifier(allowed: true);
    settings = AppSettings();
    saved = AppState.empty();
    now = DateTime(2026, 12, 17, 19, 30);
  });

  group('weekly is one notice for the next Monday 8:00, not a repeat', () {
    // A repeating notice keeps its text: after the app is left unused,
    // every Monday would bring the same old week.
    test('Thursday: the coming Monday', () async {
      await policy().run();
      expect(fake.pending[NoticeKind.weekly]!.$3, DateTime(2026, 12, 21, 8));
    });

    test('Monday 7:59 is today; Monday 8:00 is next week', () async {
      now = DateTime(2026, 12, 21, 7, 59);
      await policy().run();
      expect(fake.pending[NoticeKind.weekly]!.$3, DateTime(2026, 12, 21, 8));
      now = DateTime(2026, 12, 21, 8);
      await policy().run();
      expect(fake.pending[NoticeKind.weekly]!.$3, DateTime(2026, 12, 28, 8));
    });

    test('across the year end: the 7 days and the Monday', () async {
      now = DateTime(2027, 1, 2, 10);
      await policy().run();
      final (_, body, at) = fake.pending[NoticeKind.weekly]!;
      expect(body, startsWith('12/27〜1/2 の平均睡眠は 7 時間 0 分です。'));
      expect(at, DateTime(2027, 1, 4, 8));
    });
  });

  test('change: the median has 28 days before the 3 even when today is unread',
      () async {
    now = DateTime(2026, 12, 17, 9);
    // Today unread: the 3 days are 12/14〜16; the 28 before are
    // 11/16〜12/13. Only 14 are known, one of them 11/16.
    ring.rhr = (d) {
      final back = DateTime(2026, 12, 17).difference(d).inDays;
      if (back == 0) return null;
      if (back <= 3) return 70;
      if (back == 31 || (back >= 4 && back <= 16)) return 58;
      return null;
    };
    await policy().run();
    expect(fake.pending, contains(NoticeKind.change));
  });

  test('permission taken away: what was set is cancelled and does not count',
      () async {
    final p = policy();
    await p.run(battery: 10);
    expect(fake.pending.keys,
        containsAll([NoticeKind.weekly, NoticeKind.battery]));
    fake.allowed = false;
    await p.run();
    expect(fake.pending, isEmpty);
    // Allowed again the same evening: the battery notice may come.
    fake.allowed = true;
    await p.run(battery: 10);
    expect(fake.pending, contains(NoticeKind.battery));
  });

  test('a run asked for before stop does not schedule', () async {
    final p = policy()..start();
    await p.stop();
    await p.idle;
    expect(fake.pending, isEmpty);
  });

  test('forget: cancels every notice, keeps none pending, and stays quiet',
      () async {
    final p = policy()..start();
    await p.idle;
    await p.run(battery: 10);
    expect(fake.pending, isNotEmpty);
    await p.forget();
    expect(fake.pending, isEmpty);
    final kept = saved[AppState.notifyKey]!;
    expect(kept['sent'], isEmpty, reason: 'unfired notices do not count');
    ring.synced(10);
    settings.setNotice(Notice.weekly, false);
    settings.setNotice(Notice.weekly, true);
    await pumpEventQueue();
    await p.idle;
    expect(fake.pending, isEmpty);
  });

  group('host', () {
    testWidgets('a new ring: the old policy does not schedule after the new',
        (t) async {
      final a = _Ring(asleep: (_) => 420)..hold = Completer<void>();
      final b = _Ring(asleep: (_) => 300);
      final n = FakeNotifier(allowed: true);
      final s = AppSettings();
      Widget host(RingDevice r) => MaterialApp(
          home: NotifyHost(
              ring: r,
              settings: s,
              notifier: n,
              child: const SizedBox()));
      await t.pumpWidget(host(a));
      await t.pump();
      await t.pumpWidget(host(b));
      await t.pump();
      a.hold!.complete();
      await t.pumpAndSettle();
      await t.runAsync(() => pumpEventQueue());
      await t.pumpAndSettle();
      expect(n.pending[NoticeKind.weekly]!.$2, contains('5 時間 0 分'));
    });

    testWidgets('the notice that opened the app opens 今週のまとめ once',
        (t) async {
      final n = FakeNotifier(allowed: true)..launched = NoticeKind.weekly;
      Widget host(Key k) => MaterialApp(
          home: NotifyHost(
              key: k,
              ring: MockRingDevice(),
              settings: AppSettings(),
              notifier: n,
              child: const Scaffold(body: Text('home'))));
      await t.pumpWidget(host(const ValueKey(1)));
      await t.pumpAndSettle();
      expect(find.byType(WeeklyScreen), findsOneWidget);
      // ログアウト and a new setup make a new host in the same run.
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(host(const ValueKey(2)));
      await t.pumpAndSettle();
      expect(find.byType(WeeklyScreen), findsNothing);
    });
  });

  group('leaving the account', () {
    late FakeNotifier n;
    setUp(() {
      n = FakeNotifier(allowed: true);
      appNotifier = n;
      appSettings.restore(const {});
    });
    tearDown(() {
      appNotifier = null;
      appSettings.restore(const {});
    });

    Future<void> settle(WidgetTester t) async {
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      await t.pump(const Duration(seconds: 1));
    }

    Future<AppState> start(WidgetTester t) async {
      final kv = MemoryKeyValues()
        ..values[AppState.profileKey] =
            '{"gender":"male","signIn":"email","setupDone":true,'
                '"healthConsent":true}';
      final st = await AppState.load(kv);
      await t.pumpWidget(VoltgenApp(
        ring: MockRingDevice(),
        now: DateTime(2026, 12, 17),
        profile: Profile.fromJson(st[AppState.profileKey]),
        saved: st,
        deleteRecords: () async {},
      ));
      await settle(t);
      expect(n.pending, contains(NoticeKind.weekly));
      await t.tap(find.text('マイページ'));
      await settle(t);
      await t.tap(find.text('アカウント'));
      await settle(t);
      return st;
    }

    testWidgets('アカウントを削除: no notice stays and nothing is kept',
        (t) async {
      final st = await start(t);
      await t.tap(find.text('アカウントを削除'));
      await settle(t);
      await t.tap(find.text('削除する'));
      await settle(t);
      expect(find.text('はじめる'), findsOneWidget);
      expect(n.pending, isEmpty);
      expect(st[AppState.notifyKey], isNull);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 2));
    });

    testWidgets('ログアウト: no notice stays', (t) async {
      await start(t);
      await t.tap(find.text('ログアウト'));
      await settle(t);
      await t.tap(find.text('ログアウト').last);
      await settle(t);
      expect(find.text('はじめる'), findsOneWidget);
      expect(n.pending, isEmpty);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 2));
    });
  });
}
