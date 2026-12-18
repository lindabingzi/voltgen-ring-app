import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'models.dart';
import 'ring_device.dart';
import 'ring_store.dart';
import 'sleep_codec.dart';
import 'vitals_codec.dart';

export 'ring_device.dart' show BluetoothOffException;

/// A ring found by a scan.
class RingCandidate {
  const RingCandidate({
    required this.id,
    required this.name,
    this.rssi,
    this.services = const [],
  });

  /// MAC address on Android, peripheral UUID on iOS.
  final String id;
  final String name;
  final int? rssi;

  /// Service UUIDs in the advertisement, as the platform spells them.
  final List<String> services;
}

/// Finding and binding a ring. Kept apart from [RingDevice] so screens that
/// only show data never see it.
abstract interface class RingPairing {
  /// Asks for Bluetooth permission. False if the user declined.
  Future<bool> requestPermission();

  /// Rings nearby, strongest first. Updates until [timeout]. Fails with
  /// [BluetoothOffException] while Bluetooth is off.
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
  }) : _methods = methods ?? const MethodChannel(channelName),
       _events = events ?? const EventChannel('$channelName/events') {
    _sub = _events.receiveBroadcastStream().listen(_onEvent, onError: (_) {});
  }

  static const channelName = 'jp.voltgen/ring';

  /// Services the QC SDKs know for their devices, lower-case 128-bit:
  /// QCBANDSDKSERVERUUID1..4 in QCSDKManager.h (QCBandSDK), the last also
  /// the Android SDK's background scan filter (BluetoothScannerImplLollipop).
  /// Assumed: an R1 advertises at least one of them.
  static const ringServices = {
    '7905fff0-b5ce-4e99-a40f-4b1e122d00d0',
    '6e40fff0-b5a3-f393-e0a9-e50e24dcca9e',
    'de5bf728-d711-4e47-af26-65e3012a5dc7',
    '0000fee7-0000-1000-8000-00805f9b34fb',
  };

  static String _fullUuid(String s) {
    final u = s.trim().toLowerCase();
    if (u.length == 4) return '0000$u-0000-1000-8000-00805f9b34fb';
    if (u.length == 8) return '$u-0000-1000-8000-00805f9b34fb';
    return u;
  }

  /// Whether [c] advertises a service of the QC rings.
  static bool isRing(RingCandidate c) =>
      c.services.any((s) => ringServices.contains(_fullUuid(s)));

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
  final _btCtl = StreamController<bool>.broadcast();

  /// Last adapter state the bridge reported; null until it does.
  bool? _bluetooth;
  RingStatus _status = const RingStatus(link: RingLink.disconnected);
  bool _syncing = false;
  Future<void>? _syncRun;

  /// End of the last command that must not share the ring with another.
  Future<void> _turn = Future<void>.value();

  /// Runs [run] when the reads and writes queued before it are over. The
  /// SDK wants one request at a time.
  Future<T> _alone<T>(Future<T> Function() run) {
    final done = Completer<void>();
    final before = _turn;
    _turn = done.future;
    return before.then((_) => run()).whenComplete(done.complete);
  }

  int _scanRun = 0;

  /// What went wrong with steps, heart rate or HRV in the last sync, by
  /// channel method. Empty when all three were read.
  Map<String, Object> get lastVitalsErrors => Map.unmodifiable(_vitalsErrors);
  final _vitalsErrors = <String, Object>{};

  /// Counts links. A battery read answered after the link it went out
  /// on ended, or after [forget], says nothing about the ring now.
  int _link = 0;

  /// Set by [forget] until the next [connect]: what the old ring still
  /// sends must not bring it back.
  bool _forgotten = false;

  static bool _live(RingLink l) =>
      l == RingLink.connected || l == RingLink.syncing;

  /// Whether the last sync read none of steps, heart rate and HRV.
  bool get vitalsAllFailed =>
      const ['steps', 'heartRate', 'hrv'].every(_vitalsErrors.containsKey);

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
        if (_forgotten && link == RingLink.disconnected) return;
        // The battery was read on the link that ended; the next one
        // shows it once read again.
        if (!_live(link)) _link++;
        _emit(
          RingStatus(
            link: _syncing && link == RingLink.connected
                ? RingLink.syncing
                : link,
            batteryPercent: _live(link) ? _status.batteryPercent : null,
            name: (e['name'] as String?) ?? _status.name,
          ),
        );
      case 'battery':
        if (!_live(_status.link)) return;
        _emit(
          RingStatus(
            link: _status.link,
            batteryPercent: (e['value'] as num?)?.toInt(),
            name: _status.name,
          ),
        );
      case 'scan':
        _scanCtl.add(
          RingCandidate(
            id: e['id'] as String,
            name: (e['name'] as String?) ?? '',
            rssi: (e['rssi'] as num?)?.toInt(),
            services: [
              for (final s in (e['services'] as List?) ?? const [])
                if (s is String) s,
            ],
          ),
        );
      case 'bluetooth':
        final on = e['on'];
        if (on is! bool) return;
        _bluetooth = on;
        if (!_btCtl.isClosed) _btCtl.add(on);
    }
  }

  @override
  Stream<RingStatus> get status async* {
    yield _status;
    yield* _statusCtl.stream;
  }

  /// Whether the phone's Bluetooth is on: the last known state first,
  /// then each change.
  Stream<bool> get bluetoothOn async* {
    final now = _bluetooth;
    if (now != null) yield now;
    yield* _btCtl.stream;
  }

  @override
  Future<bool> requestPermission() async =>
      await _methods.invokeMethod<bool>('requestPermission') ?? false;

  /// Only devices advertising a ring service ([isRing]) are listed. When
  /// none has shown after [unknownAfter], the other named devices are
  /// listed too, rings first: a ring that advertises none of the known
  /// services can still be picked.
  @override
  Stream<List<RingCandidate>> scan({
    Duration timeout = const Duration(seconds: 15),
    Duration unknownAfter = const Duration(seconds: 10),
  }) {
    final rings = <String, RingCandidate>{};
    final others = <String, RingCandidate>{};
    var showOthers = false;
    late StreamController<List<RingCandidate>> out;
    StreamSubscription<RingCandidate>? sub;
    StreamSubscription<bool>? bt;
    Timer? stop;
    Timer? reveal;
    var run = 0;
    int byRssi(RingCandidate a, RingCandidate b) =>
        (b.rssi ?? -999).compareTo(a.rssi ?? -999);
    void publish() {
      if (out.isClosed) return;
      final list = rings.values.toList()..sort(byRssi);
      if (showOthers) list.addAll(others.values.toList()..sort(byRssi));
      if (list.isNotEmpty) out.add(list);
    }

    Future<void> end() async {
      stop?.cancel();
      reveal?.cancel();
      await sub?.cancel();
      await bt?.cancel();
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
          if (isRing(c)) {
            others.remove(c.id);
            rings[c.id] = c;
          } else {
            if (rings.containsKey(c.id)) return;
            others[c.id] = c;
            if (!showOthers) return;
          }
          publish();
        });
        bt = _btCtl.stream.listen((on) {
          if (!on && !out.isClosed) {
            out.addError(const BluetoothOffException());
          }
        });
        stop = Timer(timeout, end);
        reveal = Timer(unknownAfter, () {
          if (rings.isNotEmpty) return;
          showOthers = true;
          publish();
        });
        try {
          await _methods.invokeMethod<void>('scan');
        } on PlatformException catch (e, st) {
          if (out.isClosed) return;
          out.addError(
            e.code == 'bluetooth_off' ? const BluetoothOffException() : e,
            st,
          );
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
    final wasForgotten = _forgotten;
    _forgotten = false;
    _link++;
    _emit(RingStatus(link: RingLink.connecting, name: before.name));
    try {
      await _methods.invokeMethod<void>('connect', {'id': id});
    } catch (_) {
      if (_status.link == RingLink.connecting) {
        _forgotten = wasForgotten;
        _emit(before);
      }
      rethrow;
    }
  }

  @override
  Future<void> forget() async {
    await _methods.invokeMethod<void>('forget');
    // Name and battery belonged to the ring that is gone.
    _forgotten = true;
    _link++;
    _emit(const RingStatus(link: RingLink.disconnected));
  }

  @override
  Future<String?> boundId() => _methods.invokeMethod<String>('boundId');

  /// Reconnects the bound ring, if any. Call once at start-up.
  Future<void> resume() async {
    final id = await boundId();
    if (id != null && id.isNotEmpty) await connect(id);
  }

  /// Pulls battery, the ring's sleep history and its steps, heart rate
  /// and HRV into [store]. Throws if the ring is not connected or the
  /// battery or a sleep read fails; steps, heart rate and HRV are read on
  /// a best effort (see [lastVitalsErrors]). A call made while a sync
  /// runs joins that sync and gets its result.
  @override
  Future<void> sync() =>
      _syncRun ??= _sync().whenComplete(() => _syncRun = null);

  Future<void> _sync() async {
    if (_status.link != RingLink.connected) {
      throw StateError('ring not connected');
    }
    _syncing = true;
    _emit(
      RingStatus(
        link: RingLink.syncing,
        batteryPercent: _status.batteryPercent,
        name: _status.name,
      ),
    );
    try {
      await _alone(_read);
    } finally {
      _syncing = false;
      _emit(
        RingStatus(
          link: _status.link == RingLink.syncing
              ? RingLink.connected
              : _status.link,
          batteryPercent: _status.batteryPercent,
          name: _status.name,
        ),
      );
    }
  }

  /// The reads of one sync, in order.
  Future<void> _read() async {
    final link = _link;
    final battery = await _methods
        .invokeMethod<int>('battery')
        .timeout(commandTimeout);
    // The link is kept as it is now: the ring may have gone while the
    // battery was read, and calling it syncing here would end the sync
    // as connected. A link that ended since keeps no battery.
    if (link == _link) {
      _status = RingStatus(
        link: _status.link,
        batteryPercent: battery,
        name: _status.name,
      );
    }
    for (var i = 0; i < historyDays; i++) {
      final raw = await _methods
          .invokeListMethod<Map<Object?, Object?>>('sleep', {'dayIndex': i})
          .timeout(commandTimeout);
      final night = decodeNight(platform, [
        for (final m in raw ?? const []) RawSleepSegment.fromWire(m),
      ]);
      if (night != null) await store.putNight(nightDay(night), night);
    }
    await store.setMeta('last_sync', DateTime.now().toIso8601String());
    await _syncVitals();
  }

  /// Turns one scheduled measurement on or off on the ring. [kind] is
  /// heartRate, spo2, hrv, stress or bp; [intervalMinutes] is needed for
  /// heartRate and bp and not sent to the others, which only switch.
  /// Waits for a running sync. Throws when the ring is not connected,
  /// refuses or does not answer.
  Future<void> setMonitor(
    String kind, {
    required bool enabled,
    int? intervalMinutes,
  }) => _alone(
    () => _methods
        .invokeMethod<void>('setMonitor', {
          'kind': kind,
          'enabled': enabled,
          'intervalMinutes': ?intervalMinutes,
        })
        .timeout(commandTimeout),
  );

  static DateTime _today() => dateOnly(clock.now());

  /// Reads one metric for each day the ring holds, one request at a time.
  /// The first failure ends this metric for this sync: a ring that does
  /// not answer would otherwise cost a timeout per day. What was read
  /// before it is kept.
  Future<void> _eachDay<T>(
    String method,
    void Function(T raw, DateTime day) keep,
  ) async {
    for (var i = 0; i < historyDays; i++) {
      final today = _today();
      try {
        final raw =
            await _methods
                    .invokeMethod<Object?>(method, {'dayIndex': i})
                    .timeout(commandTimeout)
                as T;
        // Past midnight the same index means another day.
        if (_today() != today) throw StateError('day changed during read');
        keep(raw, DateTime(today.year, today.month, today.day - i));
      } catch (e) {
        _vitalsErrors[method] = e;
        debugPrint('ring $method read failed (day $i): $e');
        return;
      }
    }
  }

  /// Steps, heart rate and HRV, after sleep so the nights are in the
  /// store. Never throws: one metric failing must not lose the others or
  /// the sleep already saved.
  Future<void> _syncVitals() async {
    _vitalsErrors.clear();
    final steps = <DateTime, StepsDay>{};
    final hr = <VitalSample>[], hrv = <VitalSample>[];
    final hrDays = <DateTime>{}, hrvDays = <DateTime>{};
    // Days that were answered, with readings or without.
    final hrRead = <DateTime>{}, hrvRead = <DateTime>{};

    await _eachDay<List<Object?>?>('steps', (raw, day) {
      final s = decodeSteps(platform, [
        for (final m in raw ?? const [])
          if (m is Map) m,
      ], day);
      if (s != null) steps[s.day] = s;
    });
    await _eachDay<Map<Object?, Object?>?>('heartRate', (raw, day) {
      final d = decodeHeartRate(platform, raw, day, now: clock.now());
      // A day that comes back a second time would count twice.
      if (!hrRead.add(d.day) || d.samples.isEmpty) return;
      hrDays.add(d.day);
      hr.addAll(d.samples);
    });
    await _eachDay<Map<Object?, Object?>?>('hrv', (raw, day) {
      final d = decodeHrv(platform, raw, day, now: clock.now());
      if (!hrvRead.add(d.day) || d.samples.isEmpty) return;
      hrvDays.add(d.day);
      hrv.addAll(d.samples);
    });

    try {
      for (final day in {...steps.keys, ...hrDays, ...hrvDays}) {
        final night = await store.night(day);
        final s = steps[day];
        // The night usually starts the evening before. When that evening
        // was not read (the oldest day on the ring, or a failed read), a
        // value from the rest of the night must not replace the one an
        // earlier sync worked out from the whole night.
        final old = await store.vitals(day);
        final keepHr =
            old?.restingHeartRate != null && !_nightRead(night, day, hrRead);
        final keepHrv = old?.hrvMs != null && !_nightRead(night, day, hrvRead);
        await store.putVitals(
          DayVitals(
            day: day,
            steps: s?.steps,
            caloriesRaw: s?.caloriesRaw,
            distanceMeters: s?.distanceMeters,
            restingHeartRate: hrDays.contains(day) && !keepHr
                ? restingHeartRate(hr, day: day, night: night)
                : null,
            hrvMs: hrvDays.contains(day) && !keepHrv
                ? hrvFor(hrv, day: day, night: night)
                : null,
          ),
        );
      }
    } catch (e) {
      _vitalsErrors['store'] = e;
      debugPrint('ring vitals save failed: $e');
    }
  }

  /// Whether every day the night touches before [day] is in [read].
  static bool _nightRead(SleepNight? night, DateTime day, Set<DateTime> read) {
    if (night == null) return true;
    for (
      var d = dateOnly(night.bedtime);
      d.isBefore(day);
      d = DateTime(d.year, d.month, d.day + 1)
    ) {
      if (!read.contains(d)) return false;
    }
    return true;
  }

  /// Everything comes from the local store. Resting heart rate, HRV and
  /// steps are null for a day the ring gave nothing for.
  @override
  Future<DailySummary> summaryFor(DateTime day) async {
    final v = await store.vitals(day);
    return DailySummary(
      day: day,
      night: await store.night(day),
      restingHeartRate: v?.restingHeartRate,
      hrvMs: v?.hrvMs,
      steps: v?.steps,
    );
  }

  /// Syncs on each fresh connection, not when a sync itself ends. A link
  /// that dropped and came back while a sync ran shows as syncing, so
  /// the drop is remembered until the status is connected again.
  StreamSubscription<RingStatus> syncOnEachLink() {
    var dropped = true;
    return status.listen((s) {
      if (s.link == RingLink.disconnected || s.link == RingLink.connecting) {
        dropped = true;
      } else if (s.link == RingLink.connected && dropped) {
        dropped = false;
        sync().catchError((Object e) => debugPrint('ring sync failed: $e'));
      }
    });
  }

  Future<void> dispose() async {
    await _sub.cancel();
    await _statusCtl.close();
    await _scanCtl.close();
    await _btCtl.close();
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
  ring.syncOnEachLink();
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
