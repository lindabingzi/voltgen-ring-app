import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voltgen_ring/ui/screens/today.dart';
import 'package:voltgen_ring/ui/widgets/tab_bar.dart';

import 'fixtures.dart';

void main() {
  Future<List<String>> pumpToday(WidgetTester t, {List<VTab>? tabs}) async {
    final opened = <String>[];
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TodayView(
            data: todayFixture,
            onOpen: opened.add,
            onTab: tabs?.add,
          ),
        ),
      ),
    );
    return opened;
  }

  testWidgets('shows the prototype copy, リング never 指輪', (t) async {
    await pumpToday(t);
    for (final s in [
      '12月12日(土)',
      'ルナが見た、昨夜の眠り',
      'よく眠れた夜でした。',
      '安静時心拍数',
      'HRV',
      '歩数',
      '今週のまとめ',
      '睡眠が 18 分伸びました',
      '運動＆休憩',
    ]) {
      expect(find.text(s), findsOneWidget, reason: s);
    }
    expect(find.textContaining('指輪'), findsNothing);
    expect(find.bySemanticsLabel('バッテリー 78%'), findsOneWidget);
  });

  testWidgets('every card opens the screen the prototype links to', (t) async {
    final opened = await pumpToday(t);
    await t.tap(find.text('よく眠れた夜でした。'));
    await t.tap(find.text('安静時心拍数'));
    await t.tap(find.text('HRV'));
    await t.tap(find.text('歩数'));
    await t.tap(find.text('今週のまとめ'));
    await t.tap(find.bySemanticsLabel('バッテリー 78%'));
    expect(opened, [
      'Kiroku',
      'Detail',
      'AllData',
      'DetailSteps',
      'Weekly',
      'Ring',
    ]);
  });

  testWidgets('tab bar reports the tab tapped', (t) async {
    final tabs = <VTab>[];
    await pumpToday(t, tabs: tabs);
    await t.tap(find.text('睡眠'));
    await t.tap(find.text('マイページ'));
    expect(tabs, [VTab.sleep, VTab.me]);
  });

  testWidgets('fits a small phone with large text', (t) async {
    t.view.physicalSize = const Size(375, 667);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(375, 667),
            textScaler: TextScaler.linear(1.3),
          ),
          child: Scaffold(
            body: SingleChildScrollView(
              child: SizedBox(
                height: 1000,
                child: TodayView(data: todayFixture),
              ),
            ),
          ),
        ),
      ),
    );
    expect(t.takeException(), isNull);
  });
}
