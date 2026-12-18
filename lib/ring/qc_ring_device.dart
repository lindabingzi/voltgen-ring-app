import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'models.dart';
import 'ring_device.dart';
import 'ring_store.dart';
import 'sleep_codec.dart';

/// A ring found by a scan.
class RingCandidate {
  const RingCandidate({required this.id, required this.name, this.rssi});

  /// MAC address on Android, peripheral UUID on iOS.
  final String id;
  final String name;
  final int? rssi;
}

/// Finding and binding a ring. Kept apart from [RingDevice] so screens that
/// only show data never see it.
abstract interface class RingPairing {
  /// Asks for Bluetooth permission. False if the user declined.
  Future<bool> requestPermission();

  /// Rings nearby, strongest first. Updates until [timeout].
  Stream<List<RingCandidate>> scan({Duration timeout});

  Future<void> connect(String id);

  /// Disconnects and forgets the ring.
  Future<void> forget();

  /// The id of the bound ring, if any.
  Future<String?> boundId();
}

/// Talks to the QC Wireless SDK through the native bridge in
/// `android/.../ring/RingBridge.kt` and `ios/Runner/RingBridge.swift`.
///
/// Not verified on a real ring yet.
class QcRingDevice implements RingDevice, RingPairing {
  QcRingDevice({
    required this.store,
    required this.platform,
    this.commandTimeout = const Duration(seconds: 20),
    MethodChannel? methods,
    EventChannel? events,
  })  : _methods = methods ?? const MethodChannel(channelName),
        _events = events ?? const EventChannel('$channelName/events') {
    _sub = _events.receiveBroadcastStream().listen(_onEvent, onError: (_) {});
  }

  static const channelName = 'jp.voltgen/ring';

  /// Days of history the ring keeps. Every sync asks for all of them.
  static const historyDays = 7;

  final RingStore store;
  final RingPlatform platform;

  /// How long one read may take. The Android bridge gives up after 15 s;
  /// the iOS SDK has no limit of its own, and a read that never answers
  /// would leave the status on syncing for good.
  final Duration commandTimeout;
  final MethodChannel _methods;
  final EventChannel _events;
  late final StreamSubscription<Object?> _sub;

  final _statusCtl = StreamController<RingStatus>.broadcast();
  final _scanCtl = StreamController<RingCandidate>.broadcast();
  RingStatus _status = const RingStatus(link: RingLink.disconnected);
  bool _syncing = false;
  Future<void>? _syncRun;
  int _scanRun = 0;

  void _emit(RingStatus s) {
    _status = s;
    if (!_statusCtl.isClosed) _statusCtl.add(s);
  }

  void _onEvent(Object? e) {
    if (e is! Map) return;
    switch (e['type']) {
      case 'link':
        final link = switch (e['link']) {
          'connected' => RingLink.connected,
          'connecting' => RingLink.connecting,
          _ => RingLink.disconnected,
        };
        _emit(RingStatus(
          link: _syncing && link == RingLink.connected ? RingLink.syncing : link,
          batteryPercent: _status.batteryPercent,
          name: (e['name'] as String?) ?? _status.name,
        ));
      case 'battery':
        _emit(RingStatus(
          link: _status.link,
          batteryPercent: (e['value'] as num?)?.toInt(),
          name: _status.name,
        ));
      case 'scan':
        _scanCtl.add(RingCandidate(
          id: e['id'] as String,
          name: (e['name'] as String?) ?? '',
          rssi: (e['rssi'] as num?)?.toInt(),
        ));
    }
  }

  @override
  Stream<RingStatus> get status async* {
    yield _status;
    yield* _statusCtl.stream;
  }

  @override
  Future<bool> requestPermission() async =>
      await _methods.invokeMethod<bool>('requestPermission') ?? false;

  @override
  Stream<List<RingCandidate>> scan(
      {Duration timeout = const Duration(seconds: 15)}) {
    final found = <String, RingCandidate>{};
    late StreamController<List<RingCandidate>> out;
    StreamSubscription<RingCandidate>? sub;
    Timer? stop;
    var run = 0;
    Future<void> end() async {
      stop?.cancel();
      await sub?.cancel();
      // A newer scan owns the radio now; stopping here would end it.
      if (run == _scanRun) {
        try {
          await _methods.invokeMethod<void>('stopScan');
        } catch (_) {}
      }
      if (!out.isClosed) await out.close();
    }

    out = StreamController<List<RingCandidate>>(
      onListen: () async {
        run = ++_scanRun;
        sub = _scanCtl.stream.listen((c) {
          if (c.name.isEmpty) return;
          found[c.id] = c;
          final list = found.values.toList()
            ..sort((a, b) => (b.rssi ?? -999).compareTo(a.rssi ?? -999));
          out.add(list);
        });
        stop = Timer(timeout, end);
        try {
          await _methods.invokeMethod<void>('scan');
        } catch (e, st) {
          if (!out.isClosed) out.addError(e, st);
        }
      },
      onCancel: end,
    );
    return out.stream;
  }

  /// The status leaves connected as soon as this is called, so a listener
  /// waiting for connected gets the new link, not the one before it.
  @override
  Future<void> connect(String id) async {
    final before = _status;
    _emit(RingStatus(
        link: RingLink.connecting,
        batteryPercent: before.batteryPercent,
        name: before.name));
    try {
      await _methods.invokeMethod<void>('connect', {'id': id});
    } catch (_) {
      if (_status.link == RingLink.connecting) _emit(before);
      rethrow;
    }
  }

  @override
  Future<void> forget() async {
    await _methods.invokeMethod<void>('forget');
    // Name and battery belonged to the ring that is gone.
    _emit(const RingStatus(link: RingLink.disconnected));
  }

  @override
  Future<String?> boundId() => _methods.invokeMethod<String>('boundId');

  /// Reconnects the bound ring, if any. Call once at start-up.
  Future<void> resume() async {
    final id = await boundId();
    if (id != null && id.isNotEmpty) await connect(id);
  }

  /// Pulls battery and the ring's sleep history into [store].
  /// Throws if the ring is not connected or a read fails. A call made
  /// while a sync runs joins that sync and gets its result.
  @override
  Future<void> sync() =>
      _syncRun ??= _sync().whenComplete(() => _syncRun = null);

  Future<void> _sync() async {
    if (_status.link != RingLink.connected) {
      throw StateError('ring not connected');
    }
    _syncing = true;
    _emit(RingStatus(
        link: RingLink.syncing,
        batteryPercent: _status.batteryPercent,
        name: _status.name));
    try {
      final battery =
          await _methods.invokeMethod<int>('battery').timeout(commandTimeout);
      _status = RingStatus(
          link: RingLink.syncing, batteryPercent: battery, name: _status.name);
      // The SDK wants one request at a time.
      for (var i = 0; i < historyDays; i++) {
        final raw = await _methods
            .invokeListMethod<Map<Object?, Object?>>('sleep', {'dayIndex': i})
            .timeout(commandTimeout);
        final night = decodeNight(
            platform, [for (final m in raw ?? const []) RawSleepSegment.fromWire(m)]);
        if (night != null) await store.putNight(nightDay(night), night);
      }
      await store.setMeta('last_sync', DateTime.now().toIso8601String());
    } finally {
      _syncing = false;
      _emit(RingStatus(
          link: _status.link == RingLink.syncing
              ? RingLink.connected
              : _status.link,
          batteryPercent: _status.batteryPercent,
          name: _status.name));
    }
  }

  /// Sleep comes from the local store. Heart rate, HRV and steps are not
  /// bridged yet.
  @override
  Future<DailySummary> summaryFor(DateTime day) async =>
      DailySummary(day: day, night: await store.night(day));

  Future<void> dispose() async {
    await _sub.cancel();
    await _statusCtl.close();
    await _scanCtl.close();
  }
}

/// Opens the real ring (`--dart-define=REAL_RING=true`) and reconnects
/// the bound one, then syncs whenever the ring reports connected. With
/// no ring bound yet, the setup flow does the pairing.
Future<QcRingDevice> openQcRing() async {
  final ring = QcRingDevice(
    store: await RingStore.open(),
    platform: defaultTargetPlatform == TargetPlatform.iOS
        ? RingPlatform.ios
        : RingPlatform.android,
  );
  // Sync on each fresh connection, not when a sync itself ends.
  var prev = RingLink.disconnected;
  ring.status.listen((s) {
    final fresh = s.link == RingLink.connected &&
        (prev == RingLink.disconnected || prev == RingLink.connecting);
    prev = s.link;
    if (fresh) {
      ring.sync().catchError((Object e) => debugPrint('ring sync failed: $e'));
    }
  });
  final bound = await ring.boundId();
  // A failed reconnect must not keep the app from starting.
  try {
    if (bound != null && bound.isNotEmpty && await ring.requestPermission()) {
      await ring.resume();
    }
  } catch (e) {
    debugPrint('ring resume failed: $e');
  }
  return ring;
}
