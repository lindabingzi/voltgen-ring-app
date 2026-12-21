import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voltgen_ring/notify/notifier.dart';
import 'package:voltgen_ring/notify/notify_policy.dart';
import 'package:voltgen_ring/ring/models.dart';
import 'package:voltgen_ring/ring/ring_device.dart';
import 'package:voltgen_ring/store/settings.dart';
import 'package:voltgen_ring/store/app_state.dart';

/// A ring whose days are given per test; status is pushed by hand.
class _Ring implements RingDevice {
  _Ring({this.asleep});

  /// Minutes asleep for a day, or null for no night.
  int? Function(DateTime day)? asleep;
  int? Function(DateTime day)? rhr;
  final _status = StreamController<RingStatus>.broadcast();

  void emit(RingLink link, {int? battery}) =>
      _status.add(RingStatus(link: link, batteryPercent: battery));

  /// A sync ends with [battery] left.
  void synced(int? battery) {
    emit(RingLink.syncing, battery: battery);
    emit(RingLink.connected, battery: battery);
  }

  @override
  Stream<RingStatus> get status => _status.stream;

  @override
  Future<void> sync() async {}

  @override
  Future<DailySummary> summaryFor(DateTime day) async {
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

class _Clock {
  _Clock(this.now);
  DateTime now;
  Clock get clock => Clock(() => now);
}

void main() {
  // Thursday.
  final thu = DateTime(2026, 12, 17, 19, 30);

  late _Ring ring;
  late FakeNotifier fake;
  late AppSettings settings;
  late AppState saved;
  late _Clock c;

  NotifyPolicy policy() => NotifyPolicy(
      ring: ring,
      notifier: fake,
      settings: settings,
      saved: saved,
      clock: c.clock);

  setUp(() {
    ring = _Ring(asleep: (d) => d.day >= 11 ? 420 : 400);
    fake = FakeNotifier(allowed: true);
    settings = AppSettings();
    saved = AppState.empty();
    c = _Clock(thu);
  });

  group('weekly', () {
    test('Monday 8:00, text from the last 7 days', () async {
      await policy().run();
      final (title, body, at) = fake.pending[NoticeKind.weekly]!;
      expect(at, DateTime(2026, 12, 21, 8));
      expect(title, '今週のまとめ');
      expect(body, '12/11〜12/17 の平均睡眠は 7 時間 0 分です。睡眠が 20 分伸びました。');
    });

    test('no earlier week: the average only; no nights: no notice', () async {
      ring.asleep = (d) => d.day >= 11 ? 395 : null;
      await policy().run();
      expect(fake.pending[NoticeKind.weekly]!.$2,
          '12/11〜12/17 の平均睡眠は 6 時間 35 分です。');
      ring.asleep = (_) => null;
      await policy().run();
      expect(fake.pending, isNot(contains(NoticeKind.weekly)));
    });

    test('a sync reschedules with fresh text; switch off cancels', () async {
      final p = policy()..start();
      await p.idle;
      expect(fake.pending[NoticeKind.weekly]!.$2, contains('20 分伸びました'));
      ring.asleep = (d) => 400;
      c.now = thu.add(const Duration(days: 1));
      ring.synced(80);
      await pumpEventQueue();
      await p.idle;
      expect(fake.pending[NoticeKind.weekly]!.$2,
          '12/12〜12/18 の平均睡眠は 6 時間 40 分です。睡眠はほぼ変わりません。');
      settings.setNotice(Notice.weekly, false);
      await p.idle;
      expect(fake.pending, isNot(contains(NoticeKind.weekly)));
      settings.setNotice(Notice.weekly, true);
      await p.idle;
      expect(fake.pending, contains(NoticeKind.weekly));
      await p.stop();
    });

    test('not permitted: nothing is scheduled', () async {
      fake.allowed = false;
      ring.rhr = (_) => 60;
      await policy().run(battery: 10);
      expect(fake.log, isEmpty);
      expect(fake.requests, 0, reason: 'never asks by itself');
    });
  });

  group('battery', () {
    test('low in the evening: one at 21:00, once a day', () async {
      final p = policy();
      await p.run(battery: 18);
      final (title, body, at) = fake.pending[NoticeKind.battery]!;
      expect(title, '充電のお知らせ');
      expect(body, 'リングの電池が少なくなっています。寝る前に充電しておくと安心です。');
      expect(at, DateTime(2026, 12, 17, 21));
      fake.log.clear();
      c.now = DateTime(2026, 12, 17, 22);
      await p.run(battery: 12);
      expect(fake.log.where((e) => e.$1 == NoticeKind.battery), isEmpty);
    });

    test('after 21:00 it shows at once; not before 18:00 or from 23:00',
        () async {
      c.now = DateTime(2026, 12, 17, 15);
      await policy().run(battery: 10);
      expect(fake.pending, isNot(contains(NoticeKind.battery)));
      c.now = DateTime(2026, 12, 17, 23, 10);
      await policy().run(battery: 10);
      expect(fake.pending, isNot(contains(NoticeKind.battery)));
      c.now = DateTime(2026, 12, 17, 22);
      await policy().run(battery: 20);
      expect(fake.pending[NoticeKind.battery]!.$3, isNull);
    });

    test('charged before 21:00: withdrawn, and it does not count', () async {
      final p = policy();
      await p.run(battery: 15);
      c.now = DateTime(2026, 12, 17, 20);
      await p.run(battery: 60);
      expect(fake.pending, isNot(contains(NoticeKind.battery)));
      // Low again the same evening: it may come again.
      await p.run(battery: 19);
      expect(fake.pending, contains(NoticeKind.battery));
    });

    test('kept across launches: not twice on one day', () async {
      await policy().run(battery: 15);
      fake.log.clear();
      await policy().run(battery: 15);
      expect(fake.log.where((e) => e.$1 == NoticeKind.battery), isEmpty);
    });
  });

  group('change', () {
    // 28 days at 58, then the last 3 as given.
    int? Function(DateTime) rhr(List<int?> last3) => (d) {
          final back = DateTime(2026, 12, 17).difference(d).inDays;
          return back < 3 ? last3[2 - back] : 58;
        };

    test('3 days each 7 above the median: one notice, phrased as noticing',
        () async {
      ring.rhr = rhr([65, 66, 70]);
      c.now = DateTime(2026, 12, 17, 9);
      await policy().run();
      final (title, body, at) = fake.pending[NoticeKind.change]!;
      expect(title, 'いつもと違う変化');
      expect(body, 'ここ 3 日、安静時心拍数がいつもより高めです（目安）。ゆっくり休めるといいですね。');
      expect(at, isNull);
      for (final w in ['検知', '異常', '診断']) {
        expect(body.contains(w), isFalse);
      }
    });

    test('quiet hours: before 8:00 waits for 8:00, late waits for morning',
        () async {
      ring.rhr = rhr([65, 66, 70]);
      c.now = DateTime(2026, 12, 17, 6);
      await policy().run();
      expect(fake.pending[NoticeKind.change]!.$3, DateTime(2026, 12, 17, 8));
      saved = AppState.empty();
      fake = FakeNotifier(allowed: true);
      c.now = DateTime(2026, 12, 17, 21, 30);
      await policy().run();
      expect(fake.pending[NoticeKind.change]!.$3, DateTime(2026, 12, 18, 8));
    });

    test('6 above, a gap, or too little history: nothing', () {
      List<int?> days(List<int?> last3, {int known = 28}) =>
          [for (var i = 0; i < 28; i++) i < 28 - known ? null : 58, ...last3];
      expect(restingHeartRateRaised(days([65, 65, 65])), isTrue);
      expect(restingHeartRateRaised(days([64, 65, 65])), isFalse);
      expect(restingHeartRateRaised(days([65, null, 65])), isFalse);
      expect(restingHeartRateRaised(days([65, 65, 65], known: 13)), isFalse);
      expect(restingHeartRateRaised(days([65, 65, 65], known: 14)), isTrue);
      // Today not read yet: the 3 days end yesterday.
      expect(restingHeartRateRaised([...days([58, 65, 65]), 65, null]),
          isTrue);
    });

    test('not again within 7 days of one', () async {
      ring.rhr = rhr([65, 66, 70]);
      c.now = DateTime(2026, 12, 17, 9);
      final p = policy();
      await p.run();
      fake.log.clear();
      c.now = DateTime(2026, 12, 20, 9);
      await p.run();
      expect(fake.log.where((e) => e.$1 == NoticeKind.change), isEmpty);
    });
  });

  test('at most 2 a week besides the weekly one, across kinds', () async {
    final p = policy();
    // Mon: change. Tue evening: battery. Wed evening: battery again → cap.
    ring.rhr = (_) => 58;
    c.now = DateTime(2026, 12, 15, 19);
    await p.run(battery: 10);
    c.now = DateTime(2026, 12, 16, 22);
    await p.run(battery: 10);
    fake.log.clear();
    c.now = DateTime(2026, 12, 17, 22);
    await p.run(battery: 10);
    expect(fake.log.where((e) => e.$1 == NoticeKind.battery), isEmpty);
    expect(fake.pending, contains(NoticeKind.weekly),
        reason: 'the weekly one does not count');
    // 7 days after the first, one may come again.
    c.now = DateTime(2026, 12, 22, 22);
    await p.run(battery: 10);
    expect(fake.log.where((e) => e.$1 == NoticeKind.battery), isNotEmpty);
  });


}
