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
  final MethodChannel _methods;
  final EventChannel _events;
  late final StreamSubscription<Object?> _sub;

  final _statusCtl = StreamController<RingStatus>.broadcast();
  final _scanCtl = StreamController<RingCandidate>.broadcast();
  RingStatus _status = const RingStatus(link: RingLink.disconnected);
  bool _syncing = false;

  void _emit(RingStatus s) {
    _status = s;
    _statusCtl.add(s);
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
    Future<void> end() async {
      stop?.cancel();
      await sub?.cancel();
      await _methods.invokeMethod<void>('stopScan');
      if (!out.isClosed) await out.close();
    }

    out = StreamController<List<RingCandidate>>(
      onListen: () async {
        sub = _scanCtl.stream.listen((c) {
          if (c.name.isEmpty) return;
          found[c.id] = c;
          final list = found.values.toList()
            ..sort((a, b) => (b.rssi ?? -999).compareTo(a.rssi ?? -999));
          out.add(list);
        });
        stop = Timer(timeout, end);
        await _methods.invokeMethod<void>('scan');
      },
      onCancel: end,
    );
    return out.stream;
  }

  @override
  Future<void> connect(String id) =>
      _methods.invokeMethod<void>('connect', {'id': id});

  @override
  Future<void> forget() => _methods.invokeMethod<void>('forget');

  @override
  Future<String?> boundId() => _methods.invokeMethod<String>('boundId');

  /// Reconnects the bound ring, if any. Call once at start-up.
  Future<void> resume() async {
    final id = await boundId();
    if (id != null && id.isNotEmpty) await connect(id);
  }

  /// Pulls battery and the ring's sleep history into [store].
  /// Throws if the ring is not connected or a read fails.
  @override
  Future<void> sync() async {
    if (_syncing) return;
    if (_status.link != RingLink.connected) {
      throw StateError('ring not connected');
    }
    _syncing = true;
    _emit(RingStatus(
        link: RingLink.syncing,
        batteryPercent: _status.batteryPercent,
        name: _status.name));
    try {
      final battery = await _methods.invokeMethod<int>('battery');
      _status = RingStatus(
          link: RingLink.syncing, batteryPercent: battery, name: _status.name);
      // The SDK wants one request at a time.
      for (var i = 0; i < historyDays; i++) {
        final raw = await _methods
            .invokeListMethod<Map<Object?, Object?>>('sleep', {'dayIndex': i});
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

/// Opens the real ring for a test build (`--dart-define=REAL_RING=true`).
///
/// Until the pairing screen exists this binds the strongest ring in range,
/// then syncs whenever the ring reports connected.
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
  if (!await ring.requestPermission()) return ring;
  if (await ring.boundId() != null) {
    await ring.resume();
    return ring;
  }
  final nearest = await ring
      .scan(timeout: const Duration(seconds: 8))
      .where((l) => l.isNotEmpty)
      .map((l) => l.first)
      .last
      .catchError((Object _) => const RingCandidate(id: '', name: ''));
  if (nearest.id.isNotEmpty) await ring.connect(nearest.id);
  return ring;
}
