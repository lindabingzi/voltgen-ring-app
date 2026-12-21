import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:voltgen_ring/ring/models.dart';
import 'package:voltgen_ring/ring/ring_device.dart';
import 'package:voltgen_ring/data/sports.dart';
import 'package:voltgen_ring/store/workout_store.dart';

/// Not the mock: the app treats it as a real ring.
class PlainRing implements RingDevice {
  @override
  Stream<RingStatus> get status =>
      Stream.value(const RingStatus(link: RingLink.connected));

  @override
  Future<void> sync() async {}

  @override
  Future<DailySummary> summaryFor(DateTime d) => MockRingDevice().summaryFor(d);
}

final today = DateTime(2026, 12, 18);

Future<WorkoutRecord?> put(
  WorkoutStore s,
  String sport,
  DateTime start, {
  int seconds = 600,
  SessionKind kind = SessionKind.sport,
}) => s.add(
  kind: kind,
  sport: sport,
  start: start,
  duration: Duration(seconds: seconds),
);

void main() {
  group('store', () {
    test('keeps a session and lists newest first', () async {
      final s = MemoryWorkoutStore();
      var told = 0;
      s.addListener(() => told++);
      await put(s, 'ヨガ', DateTime(2026, 12, 16, 7));
      await put(s, 'ランニング', DateTime(2026, 12, 18, 7));
      await put(s, '水泳', DateTime(2026, 12, 17, 7));
      expect([for (final w in s.all) w.sport], ['ランニング', '水泳', 'ヨガ']);
      expect(told, 3);
      final w = s.all.first;
      expect(w.id, isNotNull);
      expect(w.seconds, 600);
      expect([w.kcal, w.avgHeartRate, w.distanceM], [null, null, null]);
    });

    test('under one minute is not kept', () async {
      final s = MemoryWorkoutStore();
      expect(await put(s, 'ヨガ', today, seconds: 0), isNull);
      expect(await put(s, 'ヨガ', today, seconds: 59), isNull);
      expect(s.all, isEmpty);
      expect(await put(s, 'ヨガ', today, seconds: 60), isNotNull);
      expect(s.all.single.minutes, 1);
    });

    test('a new store on the same file has the same rows', () async {
      sqfliteFfiInit();
      final dir = await Directory.systemTemp.createTemp('workouts');
      addTearDown(() => dir.delete(recursive: true));
      final path = p.join(dir.path, 'workouts.db');
      Future<SqfliteWorkoutStore> open() => SqfliteWorkoutStore.open(
        factory: databaseFactoryFfiNoIsolate,
        path: path,
      );

      final a = await open();
      expect(a.all, isEmpty);
      await put(a, 'ヨガ', DateTime(2026, 12, 16, 7, 5), seconds: 1505);
      await put(
        a,
        'メリハリウォーク',
        DateTime(2026, 12, 17, 18),
        seconds: 1800,
        kind: SessionKind.intervalWalk,
      );
      await put(a, '水泳', DateTime(2026, 12, 17, 9), seconds: 30);
      await a.close();

      final b = await open();
      addTearDown(b.close);
      expect(
        [
          for (final w in b.all)
            (w.kind, w.sport, w.start, w.seconds, w.kcal, w.avgHeartRate),
        ],
        [
          (
            SessionKind.intervalWalk,
            'メリハリウォーク',
            DateTime(2026, 12, 17, 18),
            1800,
            null,
            null,
          ),
          (
            SessionKind.sport,
            'ヨガ',
            DateTime(2026, 12, 16, 7, 5),
            1505,
            null,
            null,
          ),
        ],
      );
      expect(b.all.map((w) => w.id).toSet().length, 2);
      // Ids go on from where the first store stopped.
      final c = await put(b, 'テニス', DateTime(2026, 12, 18, 9));
      expect(b.all.first.sport, 'テニス');
      expect(c!.id, greaterThan(b.all.last.id!));
    });
  });


  group('sports', () {
    test('the picker lists the design\'s 176 sports once each', () {
      expect(allSports.toSet().length, allSports.length);
      expect(allSports, hasLength(176));
      expect(allSports, containsAll(frequentSports));
      expect(sportTypes.values, containsAll(frequentSports));
    });
  });
}
