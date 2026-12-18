import 'dart:async';
import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:voltgen_ring/screens/activity/interval_walk.dart';
import 'package:voltgen_ring/screens/activity/record_workout.dart';
import 'package:voltgen_ring/screens/activity/relax.dart';
import 'package:voltgen_ring/screens/activity/sports.dart';
import 'package:voltgen_ring/screens/activity/workout_detail.dart';
import 'package:voltgen_ring/screens/activity_screen.dart';
import 'package:voltgen_ring/store/workout_store.dart';

final today = DateTime(2026, 12, 18);

/// A store whose writes fail, like a full disk or a closed database.
class BrokenStore extends WorkoutStore {
  @override
  Future<WorkoutRecord> insert(WorkoutRecord w) async =>
      throw StateError('database_closed');
}

/// The longest name the ring knows, found from the list itself.
final longest = sportTypes.values.reduce((a, b) => b.length > a.length ? b : a);

Widget tab(WorkoutStore? store) => MaterialApp(
  home: Scaffold(
    body: ActivityScreen(today: today, store: store),
  ),
);

/// A page reached from a first page, so that it can be left.
Widget from(Widget page) => MaterialApp(
  home: Builder(
    builder: (context) => TextButton(
      onPressed: () => Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => page)),
      child: const Text('go'),
    ),
  ),
);

Future<void> back(WidgetTester t) async {
  final NavigatorState nav = t.state(find.byType(Navigator));
  await nav.maybePop();
}

void small(WidgetTester t, double scale) {
  t.view.physicalSize = const Size(320, 568);
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearAllTestValues);
}

void main() {
  group('store not open yet', () {
    testWidgets('a session started before the store opened is still saved', (
      t,
    ) async {
      // The database answers late; then it fails, and the app falls back
      // to the memory store.
      final gate = Completer<void>();
      const channel = MethodChannel('com.tekartik.sqflite');
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) async {
        await gate.future;
        throw PlatformException(code: 'no database in tests');
      });
      addTearDown(
        () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        ),
      );
      await t.pumpWidget(tab(null));
      await t.tap(find.text('運動を記録'));
      await t.pump(const Duration(seconds: 1));
      gate.complete();
      await t.pumpAndSettle();
      await t.tap(find.text('ヨガ'));
      await t.pumpAndSettle();
      await t.pump(const Duration(seconds: 125));
      await t.tap(find.text('終了する'));
      await t.pumpAndSettle();
      await t.tap(find.text('閉じる'));
      await t.pumpAndSettle();
      expect(find.text('まだ記録がありません'), findsNothing);
      expect(find.text('ヨガ'), findsOneWidget);
    });
  });

  group('saving once', () {
    testWidgets('recording: two taps on 終了する save one session', (t) async {
      final s = MemoryWorkoutStore();
      await t.pumpWidget(from(WorkoutRecordingScreen(sport: 'ヨガ', store: s)));
      await t.tap(find.text('go'));
      await t.pumpAndSettle();
      await t.pump(const Duration(seconds: 90));
      // Both taps land before the next frame.
      await t.tap(find.text('終了する'));
      await t.tap(find.text('終了する'));
      await t.pumpAndSettle();
      expect(s.all, hasLength(1));
      expect(find.text('ヨガ'), findsOneWidget);
      expect(find.text('1:30'), findsOneWidget);
      await t.tap(find.text('閉じる'));
      await t.pumpAndSettle();
      expect(find.text('go'), findsOneWidget);
    });

    testWidgets('interval walk: two taps on 終了する save one session', (
      t,
    ) async {
      final s = MemoryWorkoutStore();
      await t.pumpWidget(
        from(IntervalSessionScreen(plan: const IntervalPlan(), store: s)),
      );
      await t.tap(find.text('go'));
      await t.pumpAndSettle();
      await t.pump(const Duration(seconds: 3));
      await t.pump(const Duration(seconds: 90));
      await t.tap(find.text('一時停止'));
      await t.pump();
      await t.tap(find.text('終了する'));
      await t.tap(find.text('終了する'));
      await t.pumpAndSettle();
      expect(s.all, hasLength(1));
      await t.tap(find.text('閉じる'));
      await t.pumpAndSettle();
      expect(find.text('go'), findsOneWidget);
    });

    testWidgets('interval walk: discarded just as the plan ends saves '
        'nothing and goes back', (t) async {
      final s = MemoryWorkoutStore();
      const plan = IntervalPlan(phase: Duration(seconds: 20), rounds: 2);
      await t.pumpWidget(from(IntervalSessionScreen(plan: plan, store: s)));
      await t.tap(find.text('go'));
      await t.pump();
      await t.pump(const Duration(seconds: 3));
      await t.pump(const Duration(milliseconds: 79900));
      await back(t);
      await t.pump();
      expect(find.text('記録を破棄しますか？'), findsOneWidget);
      await t.tap(find.text('破棄する'));
      // The last tick of the plan falls while the page is going away.
      await t.pump(const Duration(milliseconds: 150));
      await t.pumpAndSettle();
      expect(s.all, isEmpty);
      expect(find.text('おつかれさまでした'), findsNothing);
      expect(find.text('go'), findsOneWidget);
    });

    testWidgets('relax: left with back just as the time ends goes back', (
      t,
    ) async {
      await t.pumpWidget(
        from(const RelaxSessionScreen(total: Duration(minutes: 1))),
      );
      await t.tap(find.text('go'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 59900));
      await back(t);
      await t.pump(const Duration(milliseconds: 150));
      await t.pump(const Duration(seconds: 1));
      await t.pump(const Duration(seconds: 1));
      expect(find.text('おつかれさまでした'), findsNothing);
      expect(find.text('go'), findsOneWidget);
    });
  });

  group('a write that fails', () {
    testWidgets('recording: the result says it was not saved', (t) async {
      await t.pumpWidget(
        MaterialApp(
          home: WorkoutRecordingScreen(sport: 'ヨガ', store: BrokenStore()),
        ),
      );
      await t.pump(const Duration(seconds: 90));
      await t.tap(find.text('終了する'));
      await t.pumpAndSettle();
      expect(find.text('ヨガ'), findsOneWidget);
      expect(find.text('1:30'), findsOneWidget);
      expect(find.text('保存できませんでした。'), findsOneWidget);
      expect(find.text('1 分未満は保存されません。'), findsNothing);
    });

    testWidgets('interval walk: the result says it was not saved', (t) async {
      const plan = IntervalPlan(phase: Duration(seconds: 20), rounds: 2);
      await t.pumpWidget(
        MaterialApp(
          home: IntervalSessionScreen(plan: plan, store: BrokenStore()),
        ),
      );
      await t.pump(const Duration(seconds: 3));
      await t.pump(const Duration(seconds: 80));
      await t.pumpAndSettle();
      expect(find.text('1:20'), findsOneWidget);
      expect(find.text('保存できませんでした。'), findsOneWidget);
    });

    testWidgets('a saved session shows neither note', (t) async {
      await t.pumpWidget(
        MaterialApp(
          home: WorkoutRecordingScreen(
            sport: 'ヨガ',
            store: MemoryWorkoutStore(),
          ),
        ),
      );
      await t.pump(const Duration(seconds: 90));
      await t.tap(find.text('終了する'));
      await t.pumpAndSettle();
      expect(find.text('保存できませんでした。'), findsNothing);
      expect(find.text('1 分未満は保存されません。'), findsNothing);
    });
  });

  group('database', () {
    test('a row that cannot be read is skipped, the rest are listed', () async {
      sqfliteFfiInit();
      final dir = await Directory.systemTemp.createTemp('workouts');
      addTearDown(() => dir.delete(recursive: true));
      final path = p.join(dir.path, 'workouts.db');
      final a = await SqfliteWorkoutStore.open(
        factory: databaseFactoryFfiNoIsolate,
        path: path,
      );
      await a.add(
        kind: SessionKind.sport,
        sport: 'ヨガ',
        start: DateTime(2026, 12, 16, 7),
        duration: const Duration(minutes: 10),
      );
      await a.close();
      final raw = await databaseFactoryFfiNoIsolate.openDatabase(path);
      // A start that is no time, and one far outside what a date can hold.
      await raw.insert('workout', {
        'kind': 'sport',
        'sport': 'テニス',
        'start': 'yesterday',
        'seconds': 600,
      });
      await raw.insert('workout', {
        'kind': 'sport',
        'sport': '水泳',
        'start': 9000000000000000000,
        'seconds': 600,
      });
      await raw.close();

      final b = await SqfliteWorkoutStore.open(
        factory: databaseFactoryFfiNoIsolate,
        path: path,
      );
      addTearDown(b.close);
      expect([for (final w in b.all) w.sport], ['ヨガ']);
      // Writing still works afterwards.
      await b.add(
        kind: SessionKind.sport,
        sport: 'ランニング',
        start: DateTime(2026, 12, 18, 7),
        duration: const Duration(minutes: 10),
      );
      expect([for (final w in b.all) w.sport], ['ランニング', 'ヨガ']);
    });
  });

  group('order', () {
    testWidgets('equal start times: the one saved last is on top', (t) async {
      final s = MemoryWorkoutStore();
      final at = DateTime(2026, 12, 18, 7);
      for (var i = 0; i < 40; i++) {
        await s.add(
          kind: SessionKind.sport,
          sport: '種目 $i',
          start: at,
          duration: const Duration(minutes: 10),
        );
      }
      await t.pumpWidget(tab(s));
      final names = [
        for (final e in find.textContaining('種目 ').evaluate())
          (e.widget as Text).data,
      ];
      expect(names, [for (var i = 39; i >= 10; i--) '種目 $i']);
    });
  });

  group('picker', () {
    test('the list: a short one, none empty, none with a space', () {
      expect(allSports.length, inInclusiveRange(20, 30));
      expect(sportTypes.values, containsAll(allSports));
      expect(allSports.last, 'その他の運動');
      for (final s in allSports) {
        expect(s.trim(), s);
        expect(s, isNotEmpty);
        expect(s.contains(RegExp(r'\s')), isFalse, reason: s);
      }
      expect(allSports.toSet(), hasLength(allSports.length));
    });

    test('search: kana, kanji, Latin in any width or case, spaces', () {
      List<String> f(String q) => filterSports(sportTypes.values.toList(), q);
      List<String> g(String q) => filterSports(allSports, q);
      expect(g('すいえい'), ['水泳']);
      expect(g('やきゅ'), ['野球']);
      expect(g('きんりょく'), ['筋力トレーニング']);
      expect(g('とざん'), ['登山']);
      for (final s in allSports) {
        if (RegExp(r'[一-龠]').hasMatch(s)) {
          expect(sportReadings, contains(s));
        }
      }
      expect(f('らんにんぐ'), contains('ランニング'));
      expect(f('水泳'), ['水泳']);
      expect(f('bmx'), ['BMX']);
      expect(f('ｂｍｘ'), ['BMX']);
      expect(f('ＳＵＰ'), ['SUP']);
      expect(f('Ｅすぽーつ'), ['eスポーツ']);
      expect(f(' ヨガ　'), f('ヨガ'));
      expect(f('その他 の 運動'), ['その他の運動']);
      expect(f('筋力　トレーニング'), ['筋力トレーニング']);
      expect(g('　'), allSports);
    });

    testWidgets('the longest name is shown whole at 320 pt, large text', (
      t,
    ) async {
      small(t, 2.0);
      await t.pumpWidget(MaterialApp(home: SportPickerScreen(sports: [longest])));
      final RenderParagraph text = t.renderObject(find.text(longest));
      expect(
        text.size.height,
        greaterThanOrEqualTo(text.getMaxIntrinsicHeight(text.size.width)),
      );
    });
  });

  group('small screen', () {
    for (final scale in const [1.0, 1.3, 2.0]) {
      testWidgets('recording the longest name, paused, x$scale', (t) async {
        small(t, scale);
        await t.pumpWidget(
          MaterialApp(home: WorkoutRecordingScreen(sport: longest)),
        );
        await t.tap(find.text('一時停止'));
        await t.pump();
        expect(find.text('一時停止中'), findsOneWidget);
        await t.tap(find.text('終了する'));
        await t.pumpAndSettle();
        expect(find.text('おつかれさまでした'), findsOneWidget);
      });
    }

    testWidgets('最近の運動 rows hold large text with tall lines', (t) async {
      small(t, 2.0);
      // Tall enough for the list to be built below the three cards.
      t.view.physicalSize = const Size(320, 2000);
      final s = MemoryWorkoutStore();
      await s.add(
        kind: SessionKind.sport,
        sport: longest,
        start: DateTime(2026, 12, 18, 23, 50),
        duration: const Duration(hours: 10),
      );
      await s.add(
        kind: SessionKind.sport,
        sport: 'ヨガ',
        start: DateTime(2026, 12, 17, 7),
        duration: const Duration(minutes: 10),
      );
      // Japanese fonts on Android set lines about 1.45 high; the test
      // font sets them 1.0 high.
      await t.pumpWidget(
        MaterialApp(
          theme: ThemeData(
            textTheme: const TextTheme(bodyMedium: TextStyle(height: 1.45)),
          ),
          home: Scaffold(
            body: ActivityScreen(today: today, store: s),
          ),
        ),
      );
      // Peers keep one height.
      final a = t.getSize(find.byKey(const ValueKey('workout-1')));
      final b = t.getSize(find.byKey(const ValueKey('workout-2')));
      expect(a.height, b.height);
    });
  });

  group('detail', () {
    testWidgets('ten hours, no kcal', (t) async {
      small(t, 1.0);
      await t.pumpWidget(
        MaterialApp(
          home: WorkoutDetailScreen(
            workout: WorkoutRecord(
              id: 1,
              kind: SessionKind.sport,
              sport: longest,
              start: DateTime(2026, 12, 31, 23, 50),
              seconds: 36000 + 59,
            ),
          ),
        ),
      );
      expect(find.text('600 分'), findsOneWidget);
      expect(find.text('12月31日(木) 23:50'), findsOneWidget);
      expect(find.text('—'), findsOneWidget);
    });
  });
}
