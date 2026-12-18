import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:voltgen_ring/main.dart';
import 'package:voltgen_ring/ring/activity.dart';
import 'package:voltgen_ring/ring/models.dart';
import 'package:voltgen_ring/ring/ring_device.dart';
import 'package:voltgen_ring/screens/activity/interval_walk.dart';
import 'package:voltgen_ring/screens/activity/record_workout.dart';
import 'package:voltgen_ring/screens/activity/sports.dart';
import 'package:voltgen_ring/screens/activity/workout_detail.dart';
import 'package:voltgen_ring/screens/activity_screen.dart';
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

Widget tab(WorkoutStore store, {List<Workout> recent = const []}) =>
    MaterialApp(
      home: Scaffold(
        body: ActivityScreen(today: today, recent: recent, store: store),
      ),
    );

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

  group('最近の運動', () {
    testWidgets('nothing saved: a few words, no kcal note', (t) async {
      await t.pumpWidget(tab(MemoryWorkoutStore()));
      expect(find.text('まだ記録がありません'), findsOneWidget);
      expect(find.textContaining('kcal'), findsNothing);
      expect(find.text('消費カロリーは推定値です。'), findsNothing);
    });

    testWidgets('saved rows: newest first, same height, no made-up kcal', (
      t,
    ) async {
      final s = MemoryWorkoutStore();
      await put(s, 'ヨガ', DateTime(2026, 12, 16, 7, 5), seconds: 1505);
      await put(s, 'アーティスティックスイミング', DateTime(2026, 12, 18, 6, 30));
      await put(
        s,
        'メリハリウォーク',
        DateTime(2026, 12, 17, 18),
        seconds: 1800,
        kind: SessionKind.intervalWalk,
      );
      await t.pumpWidget(tab(s));
      expect(find.text('まだ記録がありません'), findsNothing);
      final names = ['アーティスティックスイミング', 'メリハリウォーク', 'ヨガ'];
      final ys = [for (final n in names) t.getTopLeft(find.text(n).last).dy];
      expect(ys, [...ys]..sort());
      expect(ys[1] - ys[0], 66);
      expect(ys[2] - ys[1], 66);
      expect(find.text('12月16日(水) 7:05 ・ 25 分'), findsOneWidget);
      // Every row ends the same way: a chevron, and no kcal anywhere.
      final rows = find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey &&
            '${(w.key as ValueKey).value}'.startsWith('workout-'),
      );
      expect(rows, findsNWidgets(3));
      for (final r in rows.evaluate()) {
        expect(
          find.descendant(
            of: find.byWidget(r.widget),
            matching: find.byIcon(Icons.chevron_right),
          ),
          findsOneWidget,
        );
      }
      expect(find.textContaining('kcal'), findsNothing);
      expect(find.text('—'), findsNothing);
      expect(find.text('消費カロリーは推定値です。'), findsNothing);
    });

    testWidgets('a session saved while the tab is open shows up on top', (
      t,
    ) async {
      final s = MemoryWorkoutStore();
      await t.pumpWidget(tab(s));
      expect(find.text('まだ記録がありません'), findsOneWidget);
      await put(s, 'テニス', DateTime(2026, 12, 18, 9));
      await t.pump();
      expect(find.text('まだ記録がありません'), findsNothing);
      expect(find.text('テニス'), findsOneWidget);
    });

    testWidgets('demo rows and a saved one: one kcal column, a dash', (
      t,
    ) async {
      final s = MemoryWorkoutStore();
      await put(s, 'テニス', DateTime(2026, 12, 18, 9));
      await t.pumpWidget(tab(s, recent: fixtureWorkouts()));
      final ys = [
        for (final n in ['テニス', 'メリハリウォーク', '筋力トレーニング'])
          t.getTopLeft(find.text(n).last).dy,
      ];
      expect(ys, [...ys]..sort());
      final xs = [
        for (final k in ['—', '約 138 kcal', '約 236 kcal'])
          t.getTopRight(find.text(k)).dx,
      ];
      expect(xs.toSet().length, 1);
      expect(find.text('消費カロリーは推定値です。'), findsOneWidget);
    });

    testWidgets('the list stops at the newest ${ActivityScreen.maxRecent}', (
      t,
    ) async {
      final s = MemoryWorkoutStore();
      for (var i = 0; i < ActivityScreen.maxRecent + 5; i++) {
        await put(s, '種目 $i', DateTime(2026, 11, 1).add(Duration(days: i)));
      }
      await t.pumpWidget(tab(s));
      expect(find.text('種目 ${ActivityScreen.maxRecent + 4}'), findsOneWidget);
      expect(find.text('種目 5'), findsOneWidget);
      expect(find.text('種目 4'), findsNothing);
    });

    testWidgets('a new store on the same file shows the same rows', (t) async {
      sqfliteFfiInit();
      late Directory dir;
      late SqfliteWorkoutStore b;
      await t.runAsync(() async {
        dir = await Directory.systemTemp.createTemp('workouts');
        final path = p.join(dir.path, 'workouts.db');
        final a = await SqfliteWorkoutStore.open(
          factory: databaseFactoryFfiNoIsolate,
          path: path,
        );
        await put(a, 'ヨガ', DateTime(2026, 12, 16, 7, 5), seconds: 1505);
        await put(a, 'テニス', DateTime(2026, 12, 18, 9));
        await a.close();
        b = await SqfliteWorkoutStore.open(
          factory: databaseFactoryFfiNoIsolate,
          path: path,
        );
      });
      await t.pumpWidget(tab(b));
      expect(
        t.getTopLeft(find.text('テニス')).dy,
        lessThan(t.getTopLeft(find.text('ヨガ')).dy),
      );
      expect(find.text('12月16日(水) 7:05 ・ 25 分'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await t.runAsync(() async {
        await b.close();
        await dir.delete(recursive: true);
      });
    });

    testWidgets('without the mock ring the app shows no demo rows', (t) async {
      await t.pumpWidget(VoltgenApp(ring: PlainRing(), now: today));
      await t.pumpAndSettle();
      await t.tap(find.text('運動＆休息'));
      await t.pumpAndSettle();
      expect(find.text('まだ記録がありません'), findsOneWidget);
      expect(find.text('筋力トレーニング'), findsNothing);
      expect(find.textContaining('kcal'), findsNothing);
    });
  });

  group('saving', () {
    testWidgets('a recorded sport is saved and opens with a dash for kcal', (
      t,
    ) async {
      final s = MemoryWorkoutStore();
      await t.pumpWidget(tab(s));
      await t.tap(find.text('運動を記録'));
      await t.pumpAndSettle();
      await t.tap(find.text('ヨガ'));
      await t.pumpAndSettle();
      await t.pump(const Duration(seconds: 125));
      await t.tap(find.text('終了する'));
      await t.pumpAndSettle();
      expect(find.text('ヨガ'), findsOneWidget);
      expect(find.text('2:05'), findsOneWidget);
      expect(find.text('1 分未満は保存されません。'), findsNothing);
      await t.tap(find.text('閉じる'));
      await t.pumpAndSettle();
      final w = s.all.single;
      expect((w.kind, w.sport, w.seconds), (SessionKind.sport, 'ヨガ', 125));
      expect(find.text('まだ記録がありません'), findsNothing);
      await t.tap(find.text('ヨガ'));
      await t.pumpAndSettle();
      expect(find.byType(WorkoutDetailScreen), findsOneWidget);
      expect(find.text('2 分'), findsOneWidget);
      expect(find.text('—'), findsOneWidget);
      expect(find.text('手動'), findsOneWidget);
      expect(find.textContaining('kcal'), findsNothing);
      expect(find.text('消費カロリーは推定値です。'), findsNothing);
    });

    testWidgets('under a minute is not saved, and the result says so', (
      t,
    ) async {
      final s = MemoryWorkoutStore();
      await t.pumpWidget(
        MaterialApp(
          home: WorkoutRecordingScreen(sport: 'ヨガ', store: s),
        ),
      );
      await t.pump(const Duration(seconds: 59));
      await t.tap(find.text('終了する'));
      await t.pumpAndSettle();
      expect(find.text('ヨガ'), findsOneWidget);
      expect(find.text('0:59'), findsOneWidget);
      expect(find.text('1 分未満は保存されません。'), findsOneWidget);
      expect(s.all, isEmpty);
    });

    testWidgets('a finished interval walk is saved with its start time', (
      t,
    ) async {
      final s = MemoryWorkoutStore();
      const plan = IntervalPlan(phase: Duration(seconds: 20), rounds: 2);
      final before = DateTime.now();
      await t.pumpWidget(
        MaterialApp(
          home: IntervalSessionScreen(plan: plan, store: s),
        ),
      );
      await t.pump(const Duration(seconds: 3));
      await t.pump(const Duration(seconds: 80));
      await t.pumpAndSettle();
      expect(find.text('1:20'), findsOneWidget);
      expect(find.text('1 分未満は保存されません。'), findsNothing);
      final w = s.all.single;
      expect(
        (w.kind, w.sport, w.seconds),
        (SessionKind.intervalWalk, 'メリハリウォーク', 80),
      );
      expect(w.start.isBefore(before), isFalse);
    });

    testWidgets('an interval walk stopped early is not saved', (t) async {
      final s = MemoryWorkoutStore();
      await t.pumpWidget(
        MaterialApp(
          home: IntervalSessionScreen(plan: const IntervalPlan(), store: s),
        ),
      );
      await t.pump(const Duration(seconds: 3));
      await t.pump(const Duration(seconds: 30));
      await t.tap(find.text('一時停止'));
      await t.pump();
      await t.tap(find.text('終了する'));
      await t.pumpAndSettle();
      expect(find.text('0:30'), findsOneWidget);
      expect(find.text('1 分未満は保存されません。'), findsOneWidget);
      expect(s.all, isEmpty);
    });
  });

  group('leaving a running session', () {
    Future<void> back(WidgetTester t) async {
      final NavigatorState nav = t.state(find.byType(Navigator));
      await nav.maybePop();
      await t.pumpAndSettle();
    }

    Widget from(Widget page) => MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () =>
              Navigator.of(context)
                  .push(MaterialPageRoute<void>(builder: (_) => page)),
          child: const Text('go'),
        ),
      ),
    );

    testWidgets('recording: back asks; 続ける stays, 破棄する saves nothing', (
      t,
    ) async {
      final s = MemoryWorkoutStore();
      await t.pumpWidget(from(WorkoutRecordingScreen(sport: 'ヨガ', store: s)));
      await t.tap(find.text('go'));
      await t.pumpAndSettle();
      await t.pump(const Duration(seconds: 90));
      await back(t);
      expect(find.text('記録を破棄しますか？'), findsOneWidget);
      await t.tap(find.text('続ける'));
      await t.pumpAndSettle();
      expect(find.text('記録を破棄しますか？'), findsNothing);
      expect(find.text('記録中'), findsOneWidget);
      // The clock went on meanwhile.
      await t.pump(const Duration(seconds: 1));
      expect(find.text('1:30'), findsNothing);
      await back(t);
      await t.tap(find.text('破棄する'));
      await t.pumpAndSettle();
      expect(find.text('go'), findsOneWidget);
      expect(find.text('記録中'), findsNothing);
      expect(s.all, isEmpty);
    });

    testWidgets('interval walk: back in the countdown just leaves', (t) async {
      await t.pumpWidget(
        from(const IntervalSessionScreen(plan: IntervalPlan())),
      );
      await t.tap(find.text('go'));
      await t.pumpAndSettle();
      expect(find.text('早歩きから始まります'), findsOneWidget);
      await back(t);
      expect(find.text('記録を破棄しますか？'), findsNothing);
      expect(find.text('早歩きから始まります'), findsNothing);
    });

    testWidgets('interval walk: back while walking asks', (t) async {
      final s = MemoryWorkoutStore();
      await t.pumpWidget(
        from(IntervalSessionScreen(plan: const IntervalPlan(), store: s)),
      );
      await t.tap(find.text('go'));
      await t.pumpAndSettle();
      await t.pump(const Duration(seconds: 3));
      await t.pump(const Duration(seconds: 90));
      await back(t);
      expect(find.text('記録を破棄しますか？'), findsOneWidget);
      await t.tap(find.text('続ける'));
      await t.pumpAndSettle();
      expect(find.text('早歩き'), findsOneWidget);
      await back(t);
      await t.tap(find.text('破棄する'));
      await t.pumpAndSettle();
      expect(find.text('go'), findsOneWidget);
      expect(s.all, isEmpty);
    });

    testWidgets('interval walk: the plan ending under the question still '
        'saves and shows the result', (t) async {
      final s = MemoryWorkoutStore();
      const plan = IntervalPlan(phase: Duration(seconds: 20), rounds: 2);
      await t.pumpWidget(from(IntervalSessionScreen(plan: plan, store: s)));
      await t.tap(find.text('go'));
      await t.pumpAndSettle();
      await t.pump(const Duration(seconds: 3));
      await t.pump(const Duration(seconds: 70));
      await back(t);
      expect(find.text('記録を破棄しますか？'), findsOneWidget);
      await t.pump(const Duration(seconds: 15));
      await t.pumpAndSettle();
      expect(find.text('記録を破棄しますか？'), findsNothing);
      expect(find.text('おつかれさまでした'), findsOneWidget);
      expect(s.all.single.seconds, 80);
      await t.tap(find.text('閉じる'));
      await t.pumpAndSettle();
      expect(find.text('go'), findsOneWidget);
    });
  });

  group('sports', () {
    test('the picker list has no duplicates and starts with the usual six', () {
      expect(allSports.toSet().length, allSports.length);
      expect(allSports.take(6), frequentSports);
      expect(sportTypes.values, containsAll(frequentSports));
    });

    testWidgets('the card counts what the picker lists', (t) async {
      await t.pumpWidget(tab(MemoryWorkoutStore()));
      expect(find.text('${allSports.length} 種目'), findsOneWidget);
      expect(find.text('176 種目'), findsNothing);
      await t.tap(find.text('運動を記録'));
      await t.pumpAndSettle();
      for (final s in allSports) {
        expect(find.text(s), findsOneWidget);
      }
    });
  });
}
