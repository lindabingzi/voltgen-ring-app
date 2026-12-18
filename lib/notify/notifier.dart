import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_10y.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// What a notice opens when it is tapped.
enum NoticeKind { weekly, battery, change }

/// Shows and schedules notices on the phone. The app asks for the
/// permission only when a switch on the 通知 page is turned on.
abstract interface class Notifier {
  /// Whether the phone lets the app show notices. Never asks.
  Future<bool> permitted();

  /// Asks the phone; true when notices may be shown.
  Future<bool> request();

  /// Every week on [weekday] (DateTime.monday ...) at [hour]:00.
  Future<void> weekly(NoticeKind kind, String title, String body,
      {required int weekday, required int hour});

  /// Once at [at], or now when [at] is null.
  Future<void> once(NoticeKind kind, String title, String body,
      {DateTime? at});

  Future<void> cancel(NoticeKind kind);

  /// Notices tapped while the app runs.
  Stream<NoticeKind> get taps;

  /// The notice that opened the app, if one did.
  Future<NoticeKind?> launchedBy();
}

/// The notifier the app uses. Null in tests and previews: nothing is
/// shown and the 通知 switches ask for nothing.
Notifier? appNotifier;

/// [Notifier] on flutter_local_notifications. Times are Japan time;
/// Android alarms are inexact, so no exact-alarm permission is needed.
class PluginNotifier implements Notifier {
  PluginNotifier([FlutterLocalNotificationsPlugin? plugin])
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  final _taps = StreamController<NoticeKind>.broadcast();
  Future<void>? _ready;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails('notices', 'お知らせ',
        icon: 'ic_notify'),
    iOS: DarwinNotificationDetails(),
  );

  Future<void> _init() => _ready ??= () async {
        tzdata.initializeTimeZones();
        tz.setLocalLocation(tz.getLocation('Asia/Tokyo'));
        await _plugin.initialize(
          settings: const InitializationSettings(
            android: AndroidInitializationSettings('ic_notify'),
            // Never asked at start: see [request].
            iOS: DarwinInitializationSettings(
              requestAlertPermission: false,
              requestSoundPermission: false,
              requestBadgePermission: false,
            ),
          ),
          onDidReceiveNotificationResponse: (r) {
            final k = _kind(r.payload);
            if (k != null) _taps.add(k);
          },
        );
      }();

  static NoticeKind? _kind(String? payload) {
    for (final k in NoticeKind.values) {
      if (k.name == payload) return k;
    }
    return null;
  }

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
  IOSFlutterLocalNotificationsPlugin? get _ios =>
      _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();

  @override
  Future<bool> permitted() async {
    await _init();
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return (await _ios?.checkPermissions())?.isEnabled ?? false;
    }
    return await _android?.areNotificationsEnabled() ?? false;
  }

  @override
  Future<bool> request() async {
    await _init();
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return await _ios?.requestPermissions(
              alert: true, badge: false, sound: true) ??
          false;
    }
    return await _android?.requestNotificationsPermission() ?? false;
  }

  @override
  Future<void> weekly(NoticeKind kind, String title, String body,
      {required int weekday, required int hour}) async {
    await _init();
    final now = tz.TZDateTime.now(tz.local);
    var at = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour);
    while (at.weekday != weekday || !at.isAfter(now)) {
      at = tz.TZDateTime(tz.local, at.year, at.month, at.day + 1, hour);
    }
    await _plugin.zonedSchedule(
      id: kind.index,
      title: title,
      body: body,
      scheduledDate: at,
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      payload: kind.name,
    );
  }

  @override
  Future<void> once(NoticeKind kind, String title, String body,
      {DateTime? at}) async {
    await _init();
    if (at == null || !at.isAfter(DateTime.now())) {
      await _plugin.show(
          id: kind.index,
          title: title,
          body: body,
          notificationDetails: _details,
          payload: kind.name);
      return;
    }
    await _plugin.zonedSchedule(
      id: kind.index,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(at, tz.local),
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: kind.name,
    );
  }

  @override
  Future<void> cancel(NoticeKind kind) async {
    await _init();
    await _plugin.cancel(id: kind.index);
  }

  @override
  Stream<NoticeKind> get taps {
    unawaited(_init());
    return _taps.stream;
  }

  @override
  Future<NoticeKind?> launchedBy() async {
    await _init();
    final d = await _plugin.getNotificationAppLaunchDetails();
    if (d == null || !d.didNotificationLaunchApp) return null;
    return _kind(d.notificationResponse?.payload);
  }
}

/// Records what was asked, for tests.
class FakeNotifier implements Notifier {
  FakeNotifier({this.allowed = false, this.grants = true});

  /// What [permitted] answers.
  bool allowed;

  /// Whether [request] is granted.
  bool grants;
  int requests = 0;

  /// Kind → (title, body, at). [at] is null for now; weekly ones carry
  /// their weekday and hour in [weeklyAt].
  final Map<NoticeKind, (String, String, DateTime?)> pending = {};
  final Map<NoticeKind, (int, int)> weeklyAt = {};
  final List<(NoticeKind, String)> log = [];
  final _taps = StreamController<NoticeKind>.broadcast();
  NoticeKind? launched;

  void tap(NoticeKind k) => _taps.add(k);

  @override
  Future<bool> permitted() async => allowed;

  @override
  Future<bool> request() async {
    requests++;
    if (grants) allowed = true;
    return allowed;
  }

  @override
  Future<void> weekly(NoticeKind kind, String title, String body,
      {required int weekday, required int hour}) async {
    pending[kind] = (title, body, null);
    weeklyAt[kind] = (weekday, hour);
    log.add((kind, 'weekly'));
  }

  @override
  Future<void> once(NoticeKind kind, String title, String body,
      {DateTime? at}) async {
    pending[kind] = (title, body, at);
    log.add((kind, at == null ? 'now' : 'at'));
  }

  @override
  Future<void> cancel(NoticeKind kind) async {
    pending.remove(kind);
    weeklyAt.remove(kind);
    log.add((kind, 'cancel'));
  }

  @override
  Stream<NoticeKind> get taps => _taps.stream;

  @override
  Future<NoticeKind?> launchedBy() async => launched;
}
