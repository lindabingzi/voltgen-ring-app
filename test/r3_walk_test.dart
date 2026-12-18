// Found walking the web build (round 3).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voltgen_ring/screens/activity/interval_walk.dart';
import 'package:voltgen_ring/screens/activity/relax.dart';
import 'package:voltgen_ring/screens/activity_screen.dart';
import 'package:voltgen_ring/store/workout_store.dart';

/// A page reached from a first page, as the 運動＆休息 tab reaches them.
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
  await t.pumpAndSettle();
}

void main() {
  group('閉じる after a session leaves the flow, as after 運動を記録', () {
    testWidgets('relax: back on the tab, not on the start page', (t) async {
      await t.pumpWidget(from(const RelaxStartScreen()));
      await t.tap(find.text('go'));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('relax-1')));
      await t.tap(find.text('はじめる'));
      await t.pump();
      for (var i = 0; i < 62; i++) {
        await t.pump(const Duration(seconds: 1));
      }
      await t.pumpAndSettle();
      expect(find.text('おつかれさまでした'), findsOneWidget);
      await t.tap(find.text('閉じる'));
      await t.pumpAndSettle();
      expect(find.text('はじめる'), findsNothing);
      expect(find.text('go'), findsOneWidget);
    });

    testWidgets('relax: おわる early goes back to the start page', (t) async {
      await t.pumpWidget(from(const RelaxStartScreen()));
      await t.tap(find.text('go'));
      await t.pumpAndSettle();
      await t.tap(find.text('はじめる'));
      await t.pump();
      await t.pump(const Duration(seconds: 5));
      await t.tap(find.text('おわる'));
      await t.pumpAndSettle();
      expect(find.text('はじめる'), findsOneWidget);
    });

    testWidgets('interval walk: back on the tab, not on the intro', (t) async {
      final s = MemoryWorkoutStore();
      await t.pumpWidget(from(IntervalIntroScreen(store: s)));
      await t.tap(find.text('go'));
      await t.pumpAndSettle();
      await t.tap(find.text('はじめる'));
      await t.pump();
      await t.pump(const Duration(seconds: 3));
      await t.pump(const Duration(seconds: 70));
      await t.tap(find.text('一時停止'));
      await t.pump();
      await t.tap(find.text('終了する'));
      await t.pumpAndSettle();
      expect(s.all, hasLength(1));
      await t.tap(find.text('閉じる'));
      await t.pumpAndSettle();
      expect(find.text('はじめる'), findsNothing);
      expect(find.text('go'), findsOneWidget);
    });

    testWidgets('interval walk: left in the countdown, the intro stays', (
      t,
    ) async {
      await t.pumpWidget(from(const IntervalIntroScreen()));
      await t.tap(find.text('go'));
      await t.pumpAndSettle();
      await t.tap(find.text('はじめる'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      await back(t);
      expect(find.text('はじめる'), findsOneWidget);
    });

    testWidgets('from the tab: 閉じる shows the list with the new walk', (
      t,
    ) async {
      final s = MemoryWorkoutStore();
      await t.pumpWidget(MaterialApp(
        home: Scaffold(
          body: ActivityScreen(today: DateTime(2026, 12, 18), store: s),
        ),
      ));
      await t.pumpAndSettle();
      await t.tap(find.text('メリハリウォーク').first);
      await t.pumpAndSettle();
      await t.tap(find.text('はじめる'));
      await t.pump();
      await t.pump(const Duration(seconds: 3));
      await t.pump(const Duration(seconds: 70));
      await t.tap(find.text('一時停止'));
      await t.pump();
      await t.tap(find.text('終了する'));
      await t.pumpAndSettle();
      await t.tap(find.text('閉じる'));
      await t.pumpAndSettle();
      expect(find.text('最近の運動'), findsOneWidget);
    });
  });

  testWidgets('relax: おわる is inset like the other sessions\' buttons', (
    t,
  ) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      const MaterialApp(home: RelaxSessionScreen(total: Duration(minutes: 1))),
    );
    await t.pump(const Duration(milliseconds: 400));
    final r = t.getRect(find.byKey(const ValueKey('relax-end')));
    expect(r.left, 16);
    expect(r.right, 390 - 16);
    expect(r.height, 52);
  });
}
