import 'package:flutter_test/flutter_test.dart';
import 'package:voltgen_ring/main.dart';
import 'package:voltgen_ring/ring/models.dart';
import 'package:voltgen_ring/ring/ring_device.dart';

void main() {
  test('sleep night totals exclude awake time', () async {
    final s = await MockRingDevice().summaryFor(DateTime(2026, 12, 12));
    expect(s.night!.spanMinutes, 432);
    expect(s.night!.asleepMinutes, 432 - 18);
    expect(s.night!.segments.first.stage, SleepStage.light);
  });

  testWidgets('home shows the night and the three numbers', (tester) async {
    await tester.pumpWidget(
        VoltgenApp(ring: MockRingDevice(), now: DateTime(2026, 12, 12)));
    await tester.pumpAndSettle();
    expect(find.text('12月12日(土)'), findsOneWidget);
    expect(find.text('安静時心拍数'), findsOneWidget);
    expect(find.textContaining('6,840', findRichText: true), findsOneWidget);
    await tester.tap(find.text('睡眠').last);
    await tester.pumpAndSettle();
    expect(find.text('安静時心拍数'), findsNothing);
  });

  testWidgets('activity tab lists recent workouts in equal rows',
      (tester) async {
    await tester.pumpWidget(
        VoltgenApp(ring: MockRingDevice(), now: DateTime(2026, 12, 12)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('運動＆休息'));
    await tester.pumpAndSettle();
    expect(find.text('運動を記録'), findsOneWidget);
    expect(find.text('自動'), findsNWidgets(2));
    final xs = [
      for (final k in ['約 138 kcal', '約 104 kcal', '約 118 kcal', '約 236 kcal'])
        tester.getTopRight(find.text(k)).dx
    ];
    expect(xs.toSet().length, 1);
  });

  testWidgets('my page starts with the ring card', (tester) async {
    await tester.pumpWidget(
        VoltgenApp(ring: MockRingDevice(), now: DateTime(2026, 12, 12)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('マイページ'));
    await tester.pumpAndSettle();
    expect(find.text('ルナ'), findsOneWidget);
    expect(find.text('78%'), findsOneWidget);
  });
}
