import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../screens/settings/settings_state.dart';
import 'models.dart';
import 'qc_ring_device.dart';

/// How well the ring can do what an option says.
enum MonitorFit {
  /// The ring does exactly this.
  exact,

  /// The ring only has a switch for this measurement. On is sent; when
  /// and how often it measures is the ring's own choice, not the option's.
  onOffOnly,

  /// The ring has no setting for this. Nothing is sent.
  unsupported,
}

/// What one option of a [Monitor] means for the ring.
class MonitorPlan {
  const MonitorPlan.exact({required this.enabled, this.intervalMinutes})
      : fit = MonitorFit.exact;
  const MonitorPlan.onOffOnly()
      : fit = MonitorFit.onOffOnly,
        enabled = true,
        intervalMinutes = null;
  const MonitorPlan.unsupported()
      : fit = MonitorFit.unsupported,
        enabled = false,
        intervalMinutes = null;

  final MonitorFit fit;
  final bool enabled;

  /// Minutes between two measurements. Null when the ring is not told.
  final int? intervalMinutes;

  bool get supported => fit != MonitorFit.unsupported;

  @override
  bool operator ==(Object other) =>
      other is MonitorPlan &&
      other.fit == fit &&
      other.enabled == enabled &&
      other.intervalMinutes == intervalMinutes;

  @override
  int get hashCode => Object.hash(fit, enabled, intervalMinutes);

  @override
  String toString() => 'MonitorPlan(${fit.name}, '
      '${enabled ? 'on' : 'off'}, $intervalMinutes)';
}

/// The interval sent along with "off" where the ring's command always
/// carries one (heart rate, blood pressure), so that it stays a value
/// the ring knows.
const monitorOffIntervalMinutes = <Monitor, int>{
  Monitor.heartRate: 30,
  Monitor.bp: 60,
};

final _everyMinutes = RegExp(r'^(\d+) 分ごと$');

/// Maps an option of the settings page to what the ring is told.
///
/// What both SDKs can set (Android `com.oudmon.ble`, iOS `QCBandSDK`):
///  * heart rate: switch and interval in minutes
///  * blood pressure: switch, interval in minutes and a time window
///    (the whole day is sent; "while asleep" cannot be said)
///  * SpO2, HRV, stress: a switch only
///  * skin temperature: nothing
MonitorPlan monitorPlan(Monitor m, String option) {
  if (!m.options.contains(option)) return const MonitorPlan.unsupported();
  final off = option == 'オフ';
  final every = _everyMinutes.firstMatch(option);
  final minutes = every == null ? null : int.parse(every.group(1)!);
  switch (m) {
    case Monitor.heartRate:
    case Monitor.bp:
      if (off) {
        return MonitorPlan.exact(
            enabled: false, intervalMinutes: monitorOffIntervalMinutes[m]);
      }
      // One byte on the wire.
      if (minutes == null || minutes < 1 || minutes > 255) {
        return const MonitorPlan.unsupported();
      }
      return MonitorPlan.exact(enabled: true, intervalMinutes: minutes);
    case Monitor.spo2:
    case Monitor.hrv:
    case Monitor.stress:
      return off
          ? const MonitorPlan.exact(enabled: false)
          : const MonitorPlan.onOffOnly();
    case Monitor.temp:
      return const MonitorPlan.unsupported();
  }
}

/// How the last push of one monitor ended.
enum MonitorPush { sent, refused, unsupported }

/// Sends the monitor settings to the ring: all of them after each new
/// connection, and the changed ones when a setting changes while the
/// ring is linked. One command at a time. A setting the ring refuses or
/// does not answer is noted in [results] and never stops the others or
/// a data sync.
class MonitorSync {
  MonitorSync({required this.ring, required this.settings});

  final QcRingDevice ring;
  final AppSettings settings;

  /// By monitor, for the option that was current at the last push.
  Map<Monitor, MonitorPush> get results => Map.unmodifiable(_results);
  final _results = <Monitor, MonitorPush>{};

  /// The option last tried on this link. Not tried again until it
  /// changes or the ring links anew.
  final _tried = <Monitor, String>{};
  StreamSubscription<RingStatus>? _sub;
  bool _linked = false;

  /// Counts links; a command answered after the link it went out on
  /// ended says nothing about the ring now.
  int _link = 0;
  bool _again = false;
  Future<void>? _run;

  /// The push that is running, if any. For tests.
  Future<void> get idle => _run ?? Future<void>.value();

  void start() {
    if (_sub != null) return;
    var dropped = true;
    _sub = ring.status.listen((s) {
      if (s.link == RingLink.disconnected || s.link == RingLink.connecting) {
        if (!dropped) _link++;
        dropped = true;
        _linked = false;
      } else {
        _linked = true;
        if (dropped) {
          dropped = false;
          // A ring that was away may have been reset, or be another ring.
          _tried.clear();
          _push();
        }
      }
    });
    settings.addListener(_push);
  }

  Future<void> stop() async {
    settings.removeListener(_push);
    await _sub?.cancel();
    _sub = null;
    _linked = false;
  }

  void _push() {
    if (!_linked) return;
    if (_run != null) {
      _again = true;
      return;
    }
    _run = _pushAll().whenComplete(() {
      _run = null;
      if (_again) {
        _again = false;
        _push();
      }
    });
  }

  Future<void> _pushAll() async {
    final link = _link;
    for (final m in Monitor.values) {
      if (!_linked || link != _link) return;
      final option = settings.monitor(m);
      if (_tried[m] == option) continue;
      final plan = monitorPlan(m, option);
      if (!plan.supported) {
        _tried[m] = option;
        _results[m] = MonitorPush.unsupported;
        continue;
      }
      try {
        await ring.setMonitor(m.name,
            enabled: plan.enabled, intervalMinutes: plan.intervalMinutes);
        // The ring went away meanwhile: the push of the new link sends it.
        if (link != _link) return;
        _results[m] = MonitorPush.sent;
      } on PlatformException catch (e) {
        // The link is gone: the next connection sends everything.
        if (e.code == 'not_connected' || link != _link) return;
        _results[m] = MonitorPush.refused;
        debugPrint('ring monitor ${m.name} not set: ${e.code}');
      } catch (e) {
        if (link != _link) return;
        _results[m] = MonitorPush.refused;
        debugPrint('ring monitor ${m.name} not set: $e');
      }
      _tried[m] = option;
    }
  }
}
