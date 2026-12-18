import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';

import '../ring/models.dart';
import '../ring/ring_device.dart';
import '../screens/settings/settings_state.dart';
import '../screens/sleep_range_views.dart';
import '../screens/weekly_screen.dart' show weekSentence;
import '../store/app_state.dart';
import 'notifier.dart';

/// Companionship, not nagging: one summary a week, and besides it at
/// most [weekCap] notices in any 7 days, only when something is clear.
///
/// Runs when it starts, after every sync (the link goes from syncing to
/// connected) and when a 通知 switch changes. Nothing is scheduled
/// while the phone does not allow notices.
class NotifyPolicy {
  NotifyPolicy({
    required this.ring,
    required this.notifier,
    required this.settings,
    this.saved,
    Clock? clock,
  }) : _fixed = clock {
    _restore(saved?[AppState.notifyKey]);
  }

  final RingDevice ring;
  final Notifier notifier;
  final AppSettings settings;
  final AppState? saved;
  final Clock? _fixed;

  DateTime get _now => (_fixed ?? clock).now();

  /// Notices besides the weekly one in any 7 days.
  static const weekCap = 2;

  /// Battery at or below this, in the evening, gets one notice.
  static const lowBattery = 20;

  /// The weekly summary: Monday 8:00.
  static const weeklyDay = DateTime.monday, weeklyHour = 8;

  /// Battery: a sync between 18:00 and 23:00; the notice comes at 21:00,
  /// or at once when later.
  static const eveningFrom = 18, eveningTo = 23, batteryHour = 21;

  /// A change notice never comes before 8:00 or from 21:00.
  static const dayFrom = 8, dayTo = 21;

  static const weeklyTitle = '今週のまとめ',
      batteryTitle = '充電のお知らせ',
      batteryBody = 'リングの電池が少なくなっています。寝る前に充電しておくと安心です。',
      changeTitle = 'いつもと違う変化',
      changeBody = 'ここ 3 日、安静時心拍数がいつもより高めです（目安）。ゆっくり休めるといいですね。';

  /// When the battery and change notices fire (or fired). Only these
  /// count toward [weekCap].
  final List<(NoticeKind, DateTime)> _sent = [];

  /// The day a battery notice was set for.
  DateTime? _batteryDay;

  StreamSubscription<RingStatus>? _sub;
  RingLink? _link;
  Map<Notice, bool> _notices = {};
  Future<void> _chain = Future<void>.value();

  /// Completes when every run asked for so far has finished.
  Future<void> get idle => _chain;

  void start() {
    _notices = _snapshot();
    settings.addListener(_settingsChanged);
    _sub = ring.status.listen((s) {
      final synced = _link == RingLink.syncing && s.link == RingLink.connected;
      _link = s.link;
      if (synced) _enqueue(battery: s.batteryPercent);
    }, onError: (Object _) {});
    // What was read when the app last ran is the week to sum up.
    _enqueue();
  }

  Future<void> stop() async {
    settings.removeListener(_settingsChanged);
    await _sub?.cancel();
    _sub = null;
  }

  Map<Notice, bool> _snapshot() =>
      {for (final n in Notice.values) n: settings.notice(n)};

  void _settingsChanged() {
    final now = _snapshot();
    if (mapEquals(now, _notices)) return;
    _notices = now;
    _enqueue();
  }

  void _enqueue({int? battery}) {
    _chain = _chain.then((_) => run(battery: battery)).catchError((Object e) {
      debugPrint('notify: not scheduled ($e)');
    });
  }

  /// One pass. [battery] is the level a sync just reported.
  @visibleForTesting
  Future<void> run({int? battery}) async {
    if (!await notifier.permitted()) return;
    final now = _now;
    final today = DateTime(now.year, now.month, now.day);
    _sent.removeWhere((e) => now.difference(e.$2) >= const Duration(days: 7));
    await _weekly(today);
    await _battery(now, today, battery);
    await _change(now, today);
    _save();
  }

  bool get _capOk => _sent.length < weekCap;

  /// Drops a notice that has not fired yet, so it does not count.
  Future<void> _withdraw(NoticeKind kind, DateTime now) async {
    final before = _sent.length;
    _sent.removeWhere((e) => e.$1 == kind && e.$2.isAfter(now));
    if (_sent.length != before) {
      await notifier.cancel(kind);
      if (kind == NoticeKind.battery) _batteryDay = null;
    }
  }

  Future<void> _weekly(DateTime today) async {
    if (!settings.notice(Notice.weekly)) {
      await notifier.cancel(NoticeKind.weekly);
      return;
    }
    DateTime d(int back) => DateTime(today.year, today.month, today.day - back);
    final body = weeklyBody(await loadDays(ring, d(6), 7),
        await loadDays(ring, d(13), 7));
    if (body == null) {
      // Nothing to sum up: no notice rather than an empty one.
      await notifier.cancel(NoticeKind.weekly);
      return;
    }
    await notifier.cancel(NoticeKind.weekly);
    await notifier.weekly(NoticeKind.weekly, weeklyTitle, body,
        weekday: weeklyDay, hour: weeklyHour);
  }

  Future<void> _battery(DateTime now, DateTime today, int? level) async {
    if (!settings.notice(Notice.battery)) {
      await _withdraw(NoticeKind.battery, now);
      return;
    }
    if (level == null) return;
    if (level > lowBattery) {
      // Charged before the notice came.
      await _withdraw(NoticeKind.battery, now);
      return;
    }
    if (now.hour < eveningFrom || now.hour >= eveningTo) return;
    if (_batteryDay == today || !_capOk) return;
    final at = DateTime(today.year, today.month, today.day, batteryHour);
    final later = at.isAfter(now);
    await notifier.once(NoticeKind.battery, batteryTitle, batteryBody,
        at: later ? at : null);
    _batteryDay = today;
    _sent.add((NoticeKind.battery, later ? at : now));
  }

  Future<void> _change(DateTime now, DateTime today) async {
    if (!settings.notice(Notice.change)) {
      await _withdraw(NoticeKind.change, now);
      return;
    }
    // One notice for one stretch: none again within 7 days.
    if (_sent.any((e) => e.$1 == NoticeKind.change) || !_capOk) return;
    final days = await loadDays(
        ring, DateTime(today.year, today.month, today.day - 30), 31);
    if (!restingHeartRateRaised([for (final d in days) d.restingHeartRate])) {
      return;
    }
    DateTime? at;
    if (now.hour < dayFrom) {
      at = DateTime(today.year, today.month, today.day, dayFrom);
    } else if (now.hour >= dayTo) {
      at = DateTime(today.year, today.month, today.day + 1, dayFrom);
    }
    await notifier.once(NoticeKind.change, changeTitle, changeBody, at: at);
    _sent.add((NoticeKind.change, at ?? now));
  }

  void _restore(Map<String, dynamic>? j) {
    if (j == null) return;
    final sent = j['sent'];
    if (sent is List) {
      for (final e in sent) {
        if (e is! Map) continue;
        final k = NoticeKind.values.where((k) => k.name == e['kind']);
        final at = e['at'] is String ? DateTime.tryParse(e['at']) : null;
        if (k.isNotEmpty && at != null) _sent.add((k.first, at));
      }
    }
    final b = j['batteryDay'];
    _batteryDay = b is String ? DateTime.tryParse(b) : null;
  }

  void _save() => saved?.save(AppState.notifyKey, {
        'sent': [
          for (final e in _sent)
            {'kind': e.$1.name, 'at': e.$2.toIso8601String()},
        ],
        'batteryDay': ?_batteryDay?.toIso8601String(),
      });
}

/// The weekly notice text, or null when no night of [week] has a record.
/// [week] and [before] are the seven days ending today and the seven
/// before them.
String? weeklyBody(List<DailySummary> week, List<DailySummary> before) {
  final avg = averageAsleepOrNull(week);
  if (avg == null) return null;
  final f = week.first.day, l = week.last.day;
  final line = '${f.month}/${f.day}〜${l.month}/${l.day} の平均睡眠は '
      '${hoursMinutes(avg)}です。';
  final prev = averageAsleepOrNull(before);
  if (prev == null) return line;
  return '$line${weekSentence(avg, prev)}。';
}

/// Resting heart rate, oldest day first, ending today. True when the
/// last 3 days in a row are each at least 7 bpm above the median of the
/// 28 days before them, with at least 14 of those days known. Today may
/// not be read yet: then the 3 days end yesterday.
bool restingHeartRateRaised(List<int?> rhr) {
  var days = rhr;
  if (days.isNotEmpty && days.last == null) {
    days = days.sublist(0, days.length - 1);
  }
  if (days.length < 3 + 14) return false;
  final last = days.sublist(days.length - 3);
  if (last.any((v) => v == null)) return false;
  final start = days.length - 3 - 28;
  final base = days
      .sublist(start < 0 ? 0 : start, days.length - 3)
      .nonNulls
      .toList()
    ..sort();
  if (base.length < 14) return false;
  final mid = base.length ~/ 2;
  final median =
      base.length.isOdd ? base[mid] : (base[mid - 1] + base[mid]) / 2;
  return last.every((v) => v! >= median + 7);
}
