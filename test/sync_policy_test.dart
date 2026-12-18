import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voltgen_ring/ring/models.dart';
import 'package:voltgen_ring/ring/ring_device.dart';
import 'package:voltgen_ring/sync_policy.dart';

class _Ring implements RingDevice {
  int syncs = 0;
  bool fail = false;
  Completer<void>? run;

  @override
  Stream<RingStatus> get status => const Stream.empty();

  @override
  Future<DailySummary> summaryFor(DateTime day) async =>
      DailySummary(day: day);

  @override
  Future<void> sync() {
    syncs++;
    if (fail) return Future.error(StateError('out of reach'));
    return (run = Completer<void>()).future;
  }
}

void main() {
  late DateTime now;
  late _Ring ring;
  late SyncPolicy p;
  void pass(Duration d) => now = now.add(d);
  const stale = SyncPolicy.staleAfter;

  setUp(() {
    now = DateTime(2026, 12, 18, 9);
    ring = _Ring();
    p = SyncPolicy(ring, clock: Clock(() => now));
  });

  test('the threshold is fifteen minutes', () {
    expect(stale, const Duration(minutes: 15));
  });

  test('foreground: only when the last sync is old', () async {
    p.saw(RingLink.connected);
    pass(stale - const Duration(seconds: 1));
    expect(await p.resumed(), isFalse);
    expect(ring.syncs, 0);
    pass(const Duration(seconds: 1));
    final started = p.resumed();
    await Future<void>.delayed(Duration.zero);
    expect(ring.syncs, 1);
    ring.run!.complete();
    expect(await started, isTrue);
    // Counted from the end of that sync.
    pass(stale - const Duration(seconds: 1));
    expect(await p.resumed(), isFalse);
    expect(ring.syncs, 1);
  });

  test('never while a sync runs, its own or the ring\'s', () async {
    p.saw(RingLink.connected);
    pass(stale);
    final first = p.resumed();
    await Future<void>.delayed(Duration.zero);
    pass(stale * 4);
    expect(await p.resumed(), isFalse);
    expect(await p.refresh(), isFalse);
    expect(ring.syncs, 1);
    ring.run!.complete();
    await first;

    // The ring started one itself (a fresh connection).
    p.saw(RingLink.syncing);
    pass(stale * 4);
    expect(await p.resumed(), isFalse);
    expect(await p.refresh(), isFalse);
    expect(ring.syncs, 1);
    // When it ends, the data is fresh.
    p.saw(RingLink.connected);
    pass(stale - const Duration(minutes: 1));
    expect(await p.resumed(), isFalse);
    expect(ring.syncs, 1);
  });

  test('nothing without a link', () async {
    for (final l in [null, RingLink.disconnected, RingLink.connecting]) {
      p.saw(l);
      pass(stale * 2);
      expect(await p.resumed(), isFalse, reason: '$l');
      expect(await p.refresh(), isFalse, reason: '$l');
    }
    expect(ring.syncs, 0);
  });

  test('a failure is not retried until the next occasion', () async {
    ring.fail = true;
    p.saw(RingLink.connected);
    pass(stale);
    expect(await p.resumed(), isTrue);
    expect(ring.syncs, 1);
    expect(await p.resumed(), isFalse);
    pass(stale - const Duration(seconds: 1));
    expect(await p.resumed(), isFalse);
    expect(ring.syncs, 1);
    pass(const Duration(seconds: 1));
    expect(await p.resumed(), isTrue);
    expect(ring.syncs, 2);
  });

  test('a pull syncs at once, whatever the age', () async {
    p.saw(RingLink.connected);
    final r = p.refresh();
    await Future<void>.delayed(Duration.zero);
    expect(ring.syncs, 1);
    ring.run!.complete();
    expect(await r, isTrue);
  });
}
