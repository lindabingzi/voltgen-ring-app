import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:voltgen_ring/ring/models.dart';
import 'package:voltgen_ring/ring/qc_ring_device.dart';
import 'package:voltgen_ring/ring/qc_ring_setup.dart';
import 'package:voltgen_ring/ring/ring_device.dart';

class _Ring implements RingDevice, RingPairing {
  final ctl = StreamController<RingStatus>.broadcast();
  String? connectedTo;
  var synced = 0;
  var answers = true;

  @override
  Stream<RingStatus> get status => ctl.stream;
  @override
  Future<bool> requestPermission() async => true;
  @override
  Stream<List<RingCandidate>> scan({Duration timeout = Duration.zero}) =>
      Stream.value(const [
        RingCandidate(id: 'AA:BB:CC:DD:A1:F3', name: 'R1_A1F3', rssi: -48),
        RingCandidate(id: 'AA:BB:CC:DD:7C:02', name: 'R1'),
      ]);
  @override
  Future<void> connect(String id) async {
    connectedTo = id;
    if (answers) {
      ctl.add(const RingStatus(link: RingLink.connected, name: 'R1'));
    }
  }

  @override
  Future<void> sync() async => synced++;
  @override
  Future<void> forget() async {}
  @override
  Future<String?> boundId() async => connectedTo;
  @override
  Future<DailySummary> summaryFor(DateTime day) async =>
      DailySummary(day: day);
}

void main() {
  test('setup scans, connects by id and imports through the bridge', () async {
    final ring = _Ring();
    final setup = QcRingSetup(pairing: ring, device: ring);
    final found = await setup.scan().first;
    // Serial from the name when it has one, else from the id.
    expect([for (final f in found) f.serial], ['A1F3', '7C02']);
    expect(found.last.rssi, -100);

    await setup.connect(found.first);
    expect(ring.connectedTo, 'AA:BB:CC:DD:A1:F3');
    expect(await setup.importHistory().toList(), [.1, 1]);
    expect(ring.synced, 1);
  });

  test('connect fails when the ring never answers', () async {
    final ring = _Ring()..answers = false;
    final setup = QcRingSetup(
        pairing: ring,
        device: ring,
        connectTimeout: const Duration(milliseconds: 20));
    final found = await setup.scan().first;
    expect(setup.connect(found.first), throwsA(isA<TimeoutException>()));
  });
}
