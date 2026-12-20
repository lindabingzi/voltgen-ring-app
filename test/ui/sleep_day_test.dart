import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voltgen_ring/ui/screens/sleep_day.dart';
import 'package:voltgen_ring/ui/widgets/sleep_cards.dart';

import 'fixtures.dart';

void main() {
  Future<List<String>> pump(
    WidgetTester t, {
    Size size = const Size(390, 1558),
    double scale = 1,
  }) async {
    final opened = <String>[];
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(scale),
          ),
          child: Scaffold(
            body: SleepDayView(data: nightFixture, onOpen: opened.add),
          ),
        ),
      ),
    );
    return opened;
  }

  testWidgets('shows the prototype copy, リング never 指輪', (t) async {
    await pump(t);
    for (final s in [
      '12月11日(金) の夜',
      '睡眠時間',
      '23:40 – 6:52',
      '睡眠スコア',
      '92',
      nightFixture.line,
      'ひと晩の流れ',
      'タップ・なぞって見る',
      '昼寝',
      '30 分以内の短い昼寝でした',
      '睡眠ステージ',
      'いつもより +20分',
      'いつもと比べて',
      '寝つくまで',
      '52 bpm',
      'すべてのデータ',
    ]) {
      expect(find.text(s), findsWidgets, reason: s);
    }
    expect(find.textContaining('指輪'), findsNothing);
  });

  testWidgets('the flow card starts on the first deep sleep', (t) async {
    await pump(t);
    expect(find.text('0:00 – 0:38'), findsOneWidget);
  });

  testWidgets('tapping the chart reads the stretch under the finger', (
    t,
  ) async {
    await pump(t);
    final chart = find.descendant(
      of: find.byType(NightFlowCard),
      matching: find.byType(CustomPaint),
    );
    final box = t.getRect(chart.last);
    // 262 + 19 minutes into the night of 432: the light sleep 4:02 – 4:40.
    await t.tapAt(Offset(box.left + box.width * 281 / 432, box.center.dy));
    await t.pump();
    expect(find.text('4:02 – 4:40'), findsOneWidget);
    expect(find.text('浅い睡眠'), findsWidgets);
  });

  testWidgets('週, 月 and すべてのデータ open their screens', (t) async {
    final opened = await pump(t);
    await t.tap(find.text('週'));
    await t.tap(find.text('月'));
    await t.tap(find.text('すべてのデータ'));
    expect(opened, ['KirokuWeek', 'KirokuMonth', 'AllData']);
  });

  testWidgets('scrolls on a small phone with large text', (t) async {
    await pump(t, size: const Size(375, 667), scale: 1.3);
    expect(t.takeException(), isNull);
    await t.drag(find.text('睡眠時間'), const Offset(0, -2000));
    await t.pump();
    expect(find.text('すべてのデータ'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
