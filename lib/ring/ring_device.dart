import 'dart:async';

import 'models.dart';

/// The only door to the ring. The real implementation will bridge to the
/// QC Wireless SDK over a platform channel (iOS QCBandSDK / Android
/// com.oudmon.ble); screens depend on this interface only.
///
/// The ring keeps 3 to 7 days of history, so every sync must be written to
/// the local store by the caller.
abstract interface class RingDevice {
  Stream<RingStatus> get status;
  Future<DailySummary> summaryFor(DateTime day);
  Future<void> sync();
}

/// Fixture data matching the prototype, used until the BLE bridge lands.
class MockRingDevice implements RingDevice {
  MockRingDevice({this.initial = _connected, this.hasNight = true});

  /// Status reported first. Tests use this to show each home state.
  final RingStatus initial;

  /// False simulates a night the ring was not worn.
  final bool hasNight;

  final _status = StreamController<RingStatus>.broadcast();

  static const _connected = RingStatus(
    link: RingLink.connected,
    batteryPercent: 78,
    name: 'ルナ',
  );

  RingStatus? _latest;

  void _emit(RingStatus s) {
    _latest = s;
    _status.add(s);
  }

  /// A new listener gets the latest status, not the first one.
  @override
  Stream<RingStatus> get status async* {
    yield _latest ?? initial;
    yield* _status.stream;
  }

  @override
  Future<void> sync() async {
    _emit(
      const RingStatus(link: RingLink.syncing, batteryPercent: 78, name: 'ルナ'),
    );
    await Future<void>.delayed(const Duration(milliseconds: 600));
    _emit(_connected);
  }

  @override
  Future<DailySummary> summaryFor(DateTime day) async {
    const raw = [
      [2, 0, 20],
      [3, 20, 38],
      [2, 58, 38],
      [1, 96, 16],
      [0, 112, 10],
      [2, 122, 38],
      [3, 160, 30],
      [2, 190, 32],
      [1, 222, 40],
      [2, 262, 38],
      [3, 300, 20],
      [2, 320, 34],
      [1, 354, 40],
      [2, 394, 30],
      [0, 424, 8],
    ];
    // The fixture night belongs to the 12th; other days stretch or shrink
    // it a little so week and month views have something to show.
    final f = 1 + (((day.day * 37) % 30) - 24) / 100;
    final prev = DateTime(
      day.year,
      day.month,
      day.day,
    ).subtract(Duration(minutes: 20 + ((day.day * 13) % 50) - 6));
    final segments = <SleepSegment>[];
    var at = 0;
    for (final r in raw) {
      final m = (r[2] * f).round();
      segments.add(SleepSegment(SleepStage.values[r[0]], at, m));
      at += m;
    }
    return DailySummary(
      day: day,
      night: hasNight ? SleepNight(bedtime: prev, segments: segments) : null,
      restingHeartRate: 58,
      hrvMs: 42,
      steps: 6840,
    );
  }
}

/// Bluetooth is off: a scan finds nothing until it is on again.
class BluetoothOffException implements Exception {
  const BluetoothOffException();

  @override
  String toString() => 'BluetoothOffException';
}
