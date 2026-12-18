import 'dart:async';

import '../screens/onboarding/setup_services.dart';
import 'models.dart';
import 'qc_ring_device.dart';
import 'ring_device.dart';

/// The setup's pairing steps on a real ring: scan, connect and first
/// sync all go through the bridge.
///
/// Not verified on a real ring yet.
class QcRingSetup implements RingSetup {
  QcRingSetup({
    required this.pairing,
    required this.device,
    this.connectTimeout = const Duration(seconds: 20),
  });

  final RingPairing pairing;
  final RingDevice device;
  final Duration connectTimeout;

  /// The 4 characters shown for a ring: the end of its advertised name,
  /// or of its id when the name carries none.
  static String serialOf(RingCandidate c) {
    String tail(String s) {
      final t = s.replaceAll(RegExp('[^A-Za-z0-9]'), '').toUpperCase();
      return t.length <= 4 ? t : t.substring(t.length - 4);
    }

    final byName = c.name.contains(RegExp('[_ -]')) ? tail(c.name.split(RegExp('[_ -]')).last) : '';
    return byName.length == 4 ? byName : tail(c.id);
  }

  @override
  Future<bool> requestBluetooth() => pairing.requestPermission();

  @override
  Stream<List<FoundRing>> scan() => pairing.scan().map((list) => [
        for (final c in list)
          FoundRing(id: c.id, serial: serialOf(c), rssi: c.rssi ?? -100),
      ]);

  @override
  Future<void> connect(FoundRing ring) async {
    final linked = device.status
        .firstWhere((s) => s.link == RingLink.connected)
        .timeout(connectTimeout);
    try {
      await pairing.connect(ring.id);
    } catch (_) {
      linked.ignore();
      rethrow;
    }
    await linked;
  }

  /// The bridge reads the days one by one without reporting each, so
  /// progress moves once at the start and once at the end.
  @override
  Stream<double> importHistory() async* {
    yield .1;
    await device.sync();
    // Sleep alone came through: the rest waits for the next sync, as
    // after a failed import.
    final d = device;
    if (d is QcRingDevice && d.vitalsAllFailed) {
      throw StateError('no steps, heart rate or HRV read');
    }
    yield 1;
  }
}
