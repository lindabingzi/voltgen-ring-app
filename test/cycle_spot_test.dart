import 'package:flutter_test/flutter_test.dart';
import 'package:voltgen_ring/ring/cycle.dart';
import 'package:voltgen_ring/ring/cycle_store.dart';

void main() {
  final today = DateTime(2026, 12, 20);
  CycleStore store() =>
      CycleStore(CycleInfo(lastStart: DateTime(2026, 12, 1)), today: today);

  group('少量の出血', () {
    test('mid-cycle spotting starts no period and moves no estimate', () {
      final s = store();
      final before = s.info;
      // Day 17 of the cycle: past minGap, would have been a new period.
      s.toggleSpot(DateTime(2026, 12, 17), today: today);
      expect(s.isSpotted(DateTime(2026, 12, 17)), isTrue);
      expect(s.isRecorded(DateTime(2026, 12, 17)), isFalse);
      expect(s.starts, [DateTime(2026, 12, 1)]);
      expect(s.info.lastStart, before.lastStart);
      expect(s.info.cycleLength, before.cycleLength);
      expect(s.info.nextStart(today), before.nextStart(today));
    });

    test('a day is either a period or spotting, not both', () {
      final s = store();
      final d = DateTime(2026, 12, 18);
      s.toggle(d, today: today);
      s.toggleSpot(d, today: today);
      expect(s.isRecorded(d), isFalse);
      expect(s.isSpotted(d), isTrue);
      expect(s.starts, [DateTime(2026, 12, 1)]);
      s.toggle(d, today: today);
      expect(s.isSpotted(d), isFalse);
      expect(s.isRecorded(d), isTrue);
    });

    test('days ahead cannot be marked', () {
      final s = store();
      s.toggleSpot(DateTime(2026, 12, 21), today: today);
      expect(s.isSpotted(DateTime(2026, 12, 21)), isFalse);
    });

    test('kept over a relaunch', () {
      final s = store()..toggleSpot(DateTime(2026, 12, 15), today: today);
      final again = CycleStore(null)..restore(s.toJson());
      expect(again.isSpotted(DateTime(2026, 12, 15)), isTrue);
      expect(again.starts, s.starts);
      // Older saves have no spotting.
      final old = Map<String, dynamic>.of(s.toJson())..remove('spotted');
      expect(
        (CycleStore(null)..restore(old)).isSpotted(DateTime(2026, 12, 15)),
        isFalse,
      );
    });

  });

  group('お問い合わせ', () {

  });
}
