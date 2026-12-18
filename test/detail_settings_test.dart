import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voltgen_ring/main.dart';
import 'package:voltgen_ring/ring/ring_device.dart';
import 'package:voltgen_ring/screens/detail/metric_detail_screen.dart';
import 'package:voltgen_ring/screens/detail/metrics.dart';
import 'package:voltgen_ring/screens/settings/data_ai_screen.dart';

void main() {
  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(
      VoltgenApp(ring: MockRingDevice(), now: DateTime(2026, 12, 12)),
    );
    await tester.pumpAndSettle();
  }

  Future<void> scrollTo(WidgetTester tester, Finder f) async {
    final list = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    );
    await tester.scrollUntilVisible(f, 120, scrollable: list.first);
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await scrollTo(tester, find.text(text));
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  Future<void> back(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('back')).last);
    await tester.pumpAndSettle();
  }

  testWidgets('home: resting heart rate opens its detail page', (tester) async {
    await open(tester);
    await tapText(tester, '安静時心拍数');
    expect(find.text('今日の安静時心拍数'), findsOneWidget);
    expect(find.text('いつもの範囲です'), findsOneWidget);
    expect(find.textContaining('過去 30 日は'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('seg-週')));
    await tester.pumpAndSettle();
    expect(find.text('1日の平均 ・ 12月6日〜12日'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('seg-6か月')));
    await tester.pumpAndSettle();
    expect(find.text('1日の平均 ・ 7月〜12月'), findsOneWidget);
    await back(tester);
    expect(find.text('今日の安静時心拍数'), findsNothing);
  });

  testWidgets('home: steps detail starts on the week', (tester) async {
    await open(tester);
    await tapText(tester, '歩数');
    expect(find.text('1日の平均 ・ 12月6日〜12日'), findsOneWidget);
    expect(find.text('消費カロリー'), findsOneWidget);
    expect(find.text('距離'), findsOneWidget);
    expect(find.text('歩数と眠り'), findsOneWidget);
    await scrollTo(tester, find.text('歩数は、手の動きから数えた目安です。'));
  });

  testWidgets('sleep tab leads to all data, every row the same', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.text('睡眠').last);
    await tester.pumpAndSettle();
    await tapText(tester, 'すべてのデータ');
    expect(find.text('睡眠と回復'), findsOneWidget);
    expect(find.text('6,840 歩'), findsOneWidget);
    expect(find.text('58 bpm'), findsOneWidget);
    final rows = [
      for (final m in Metric.values) find.byKey(ValueKey('metric-${m.name}')),
    ];
    for (final r in rows) {
      await scrollTo(tester, r);
      expect(tester.getSize(r).height, 54);
    }
    await tapText(tester, '血中酸素');
    expect(find.text('1日の平均 ・ 12月6日〜12日'), findsOneWidget);
    expect(find.byKey(const ValueKey('seg-日')), findsNothing);
  });

  testWidgets('my page: monitoring interval can be changed', (tester) async {
    await open(tester);
    await tester.tap(find.text('マイページ'));
    await tester.pumpAndSettle();
    await tapText(tester, '健康モニタリング');
    // Heart rate has an interval; HRV is on or off only.
    expect(find.text('30 分ごと'), findsOneWidget);
    expect(find.text('オン'), findsNWidgets(3));
    await tester.tap(find.byKey(const ValueKey('monitor-heartRate')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('option-10 分ごと')));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check), findsOneWidget);
    await back(tester);
    expect(find.text('10 分ごと'), findsOneWidget);
    expect(find.text('30 分ごと'), findsNothing);
  });

  testWidgets('my page: notices toggle, LINE is not ready yet',
      (tester) async {
    await open(tester);
    await tester.tap(find.text('マイページ'));
    await tester.pumpAndSettle();
    await tapText(tester, '通知');
    Switch weekly() => tester.widget<Switch>(
      find.descendant(
        of: find.byKey(const ValueKey('notice-weekly')),
        matching: find.byType(Switch),
      ),
    );
    final was = weekly().value;
    await tester.tap(find.byKey(const ValueKey('notice-weekly')));
    await tester.pumpAndSettle();
    expect(weekly().value, !was);
    await tester.tap(find.byKey(const ValueKey('notice-weekly')));
    await tester.pumpAndSettle();
    final line = find.byKey(const ValueKey('notice-line'));
    expect(
        find.descendant(of: line, matching: find.byType(Switch)), findsNothing);
    expect(find.descendant(of: line, matching: find.text('準備中')),
        findsOneWidget);
  });

  testWidgets('my page: data and AI, MCP is not ready yet', (tester) async {
    await open(tester);
    await tester.tap(find.text('マイページ'));
    await tester.pumpAndSettle();
    await tapText(tester, 'データと AI 連携');
    expect(find.text('自分の AI に相談する'), findsOneWidget);
    expect(find.text('準備中'), findsNWidgets(2));
    final summary = tester.widget<Text>(
      find.byKey(const ValueKey('ai-summary')),
    );
    expect(summary.data, startsWith('11/13〜12/12 の記録'));
    await tester.tap(
      find.byKey(const ValueKey('mcp-row')),
      warnIfMissed: false,
    );
    await tester.pumpAndSettle();
    expect(find.text('自分の AI に相談する'), findsOneWidget);
  });

  testWidgets('my page: help lists the steps', (tester) async {
    await open(tester);
    await tester.tap(find.text('マイページ'));
    await tester.pumpAndSettle();
    await tapText(tester, 'ヘルプ');
    expect(find.text('つながらないとき'), findsOneWidget);
    expect(find.text('アプリを再起動する'), findsOneWidget);
    // No contact button until there is a support address.
    expect(find.textContaining('お問い合わせ'), findsNothing);
  });

  test('summary for an AI reads the last 30 days', () async {
    final days = await loadMetrics(
      MockRingDevice(),
      DateTime(2026, 12, 12),
      30,
    );
    final s = aiSummary(days);
    expect(s, contains('平均睡眠'));
    expect(s, contains('就寝 23:'));
    expect(s, contains('bpm'));
    expect(s, isNot(contains('診断')));
  });

  test('steps and sleep: more steps, more deep sleep in the fixture', () async {
    final days = await loadMetrics(
      MockRingDevice(),
      DateTime(2026, 12, 12),
      31,
    );
    expect(days.last.steps, 6840);
    expect(stepsSleepInsight(days), greaterThan(0));
  });
}
