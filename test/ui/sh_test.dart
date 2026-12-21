import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voltgen_ring/ui/screens/sh/all_data.dart';
import 'package:voltgen_ring/ui/screens/sh/detail.dart';
import 'package:voltgen_ring/ui/screens/sh/kiroku_states.dart';
import 'package:voltgen_ring/ui/screens/sh/today_states.dart';
import 'package:voltgen_ring/ui/screens/sh/weekly.dart';
import 'package:voltgen_ring/ui/screens/sleep_day.dart';
import 'package:voltgen_ring/ui/screens/today.dart';

import 'fixtures.dart';
import 'sh_ffixtures.dart';
import 'sh_fixtures.dart';

/// Every screen of the sh group, with its callbacks recorded in [log].
Map<String, Widget Function(List<String> log)> screens = {
  'TodayFirst': (log) => TodayFirstView(
    data: shTodayFirst,
    onOpen: log.add,
    onTab: (t) => log.add('$t'),
  ),
  'TodayNone': (log) => TodayNoneView(data: shTodayNone, onOpen: log.add),
  'TodayOff': (log) => TodayOffView(
    data: shTodayOff,
    onOpen: log.add,
    onReconnect: () => log.add('reconnect'),
  ),
  'TodaySync': (log) => TodaySyncView(data: shTodaySync, onOpen: log.add),
  'TodayLow': (log) => TodayLowView(
    data: TodayData(
      date: todayFixture.date,
      battery: 18,
      watcher: todayFixture.watcher,
      hours: todayFixture.hours,
      minutes: todayFixture.minutes,
      line: todayFixture.line,
      parts: todayFixture.parts,
      bedtime: todayFixture.bedtime,
      wake: todayFixture.wake,
      restingHr: todayFixture.restingHr,
      hrv: todayFixture.hrv,
      steps: todayFixture.steps,
      weekLine: todayFixture.weekLine,
    ),
    onOpen: log.add,
  ),
  'Weekly': (log) => WeeklyView(
    data: shWeekly,
    onOpen: log.add,
    onBack: () => log.add('back'),
  ),
  'Detail': (log) => HeartDetailView(
    data: shHeart,
    onBack: () => log.add('back'),
    onMeasure: () => log.add('measure'),
    onPeriod: (i) => log.add('period $i'),
  ),
  'DetailSteps': (log) => StepsDetailView(
    data: shSteps,
    onBack: () => log.add('back'),
    onPeriod: (i) => log.add('period $i'),
  ),
  'AllData': (log) => AllDataView(
    data: shAllData,
    onOpen: log.add,
    onBack: () => log.add('back'),
  ),
  'KirokuWeek': (log) => SleepWeekView(data: shWeek, onOpen: log.add),
  'KirokuMonth': (log) => SleepMonthView(data: shMonth, onOpen: log.add),
  'KirokuNone': (log) => SleepNoneView(title: '12月5日(土) の夜', onOpen: log.add),
  'KirokuLow': (log) => SleepLowView(
    data: shLow,
    onOpen: log.add,
    onRemind: (on) => log.add('remind $on'),
  ),
  // Female versions (design F*).
  'FToday': (log) => TodayView(
    data: fToday(),
    female: true,
    onOpen: log.add,
    onTab: (t) => log.add('$t'),
  ),
  'FTodayLow': (log) =>
      TodayLowView(data: fToday(battery: 18), female: true, onOpen: log.add),
  'FTodayFirst': (log) =>
      TodayFirstView(data: fTodayFirst, female: true, onOpen: log.add),
  'FTodayNone': (log) =>
      TodayNoneView(data: fTodayNone, female: true, onOpen: log.add),
  'FTodayOff': (log) => TodayOffView(
    data: fTodayOff,
    female: true,
    onOpen: log.add,
    onReconnect: () => log.add('reconnect'),
  ),
  'FTodaySync': (log) =>
      TodaySyncView(data: fTodaySync, female: true, onOpen: log.add),
  'FKiroku': (log) => SleepDayView(data: fNight, female: true, onOpen: log.add),
  'FKirokuWeek': (log) =>
      SleepWeekView(data: fWeek, female: true, onOpen: log.add),
  'FKirokuMonth': (log) =>
      SleepMonthView(data: fMonth, female: true, onOpen: log.add),
  'FKirokuNone': (log) =>
      SleepNoneView(title: '12月5日(土) の夜', female: true, onOpen: log.add),
  'FKirokuLow': (log) => SleepLowView(
    data: fLow,
    female: true,
    onOpen: log.add,
    onRemind: (on) => log.add('remind $on'),
  ),
  'FWeekly': (log) => WeeklyView(
    data: fWeekly,
    female: true,
    onOpen: log.add,
    onBack: () => log.add('back'),
  ),
  'FDetail': (log) => HeartDetailView(
    data: fHeart,
    female: true,
    onOpen: log.add,
    onBack: () => log.add('back'),
    onMeasure: () => log.add('measure'),
  ),
  'FDetailSteps': (log) => StepsDetailView(
    data: fSteps,
    female: true,
    onBack: () => log.add('back'),
  ),
  'FAllData': (log) => AllDataView(
    data: fAllData,
    female: true,
    onOpen: log.add,
    onBack: () => log.add('back'),
  ),
};

void main() {
  Future<List<String>> pump(
    WidgetTester t,
    String name, {
    Size size = const Size(390, 1800),
    double scale = 1,
  }) async {
    final log = <String>[];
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
          child: Scaffold(body: screens[name]!(log)),
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 100));
    return log;
  }

  void expectTexts(List<String> texts) {
    for (final s in texts) {
      expect(find.text(s, findRichText: true), findsWidgets, reason: s);
    }
    expect(find.textContaining('指輪', findRichText: true), findsNothing);
  }

  group('copy', () {
    testWidgets('TodayFirst', (t) async {
      await pump(t, 'TodayFirst');
      expectTexts(['12月12日(土)', 'はじめての夜', '今夜から、\n眠りを見守ります。', '78%', '—']);
    });
    testWidgets('TodayNone', (t) async {
      await pump(t, 'TodayNone');
      expectTexts(['昨夜の眠り', '昨夜の記録は\nありません', '最後の記録', '今週のまとめ']);
      expect(find.textContaining('7時間34分', findRichText: true), findsOneWidget);
    });
    testWidgets('TodayOff', (t) async {
      await pump(t, 'TodayOff');
      expectTexts([
        '42%',
        '12/9 時点',
        '未接続',
        '3 日間、ルナとつながっていません',
        'もう一度つなぐ',
        'つながらないときは',
      ]);
    });
    testWidgets('TodaySync', (t) async {
      await pump(t, 'TodaySync');
      expectTexts(['同期中', '同期中 43%', '昨夜の記録を\n同期しています']);
    });
    testWidgets('TodayLow', (t) async {
      await pump(t, 'TodayLow');
      expectTexts(['18%', '充電してください', 'ルナが見た、昨夜の眠り', 'よく眠れた夜でした。']);
    });
    testWidgets('Weekly', (t) async {
      await pump(t, 'Weekly');
      expectTexts([
        '今週のまとめ',
        '12月6日〜12日',
        '1 日平均 ・ 先週より +6%',
        'ルナから、来週のおすすめ',
        '自分の AI で詳しく見る',
      ]);
      expect(find.textContaining('7:02', findRichText: true), findsOneWidget);
    });
    testWidgets('Detail', (t) async {
      await pump(t, 'Detail');
      expectTexts([
        '安静時心拍数',
        '今日の安静時心拍数',
        '6か月',
        '0時',
        '18時',
        'いつもの範囲です',
        'いま測る',
      ]);
    });
    testWidgets('DetailSteps', (t) async {
      await pump(t, 'DetailSteps');
      expectTexts([
        '歩数',
        '1日の平均 ・ 12月6日〜12日',
        '歩数と眠り',
        '過去 30 日のあなたの記録から',
        '312 kcal',
        '4.6 km',
        '歩数は、手の動きから数えた目安です。',
      ]);
    });
    testWidgets('AllData', (t) async {
      await pump(t, 'AllData');
      expectTexts([
        'すべてのデータ',
        '睡眠と回復',
        '活動',
        '参考値',
        '心拍変動 (HRV)',
        '血圧 (推定)',
        '参考',
        '低め',
      ]);
      expect(find.text('58 bpm', findRichText: true), findsOneWidget);
    });
    testWidgets('KirokuWeek', (t) async {
      await pump(t, 'KirokuWeek');
      expectTexts([
        '12月6日 – 12日',
        '今週の平均（6 日）',
        '平均スコア',
        '夜ごとの睡眠時間とスコア',
        '7 時間',
        '今\n夜',
        '就寝・起床時刻',
        'ばらつき ±32分',
        '先週と比べて',
        '7時間06分',
      ]);
    });
    testWidgets('KirokuMonth', (t) async {
      await pump(t, 'KirokuMonth');
      expectTexts(['2026年12月', '今月の睡眠スコア（平均）', '今夜', '95 以上', '記録なし', '31']);
    });
    testWidgets('KirokuNone', (t) async {
      await pump(t, 'KirokuNone');
      expectTexts([
        'この夜の記録はありません',
        'ルナをつけて眠ると、\n次の朝に記録が届きます。',
        '記録のない夜は、今月の平均には入りません。',
        'つけていたのに記録がないとき',
      ]);
    });
    testWidgets('KirokuLow', (t) async {
      await pump(t, 'KirokuLow');
      expectTexts([
        '12月9日(水) の夜',
        '1:05 – 6:46',
        '今夜のひと工夫',
        '今夜は 30 分早く、0:30 までに布団へ',
        '0:00 にお知らせする',
        '寝る前に「リラックスの時間」（3 分）',
        '2:00',
        '4:00',
        '6:00',
        'いつもより −27分',
        '就寝時刻',
      ]);
    });
  });

  group('female copy', () {
    testWidgets('home', (t) async {
      await pump(t, 'FToday');
      expectTexts([
        'ルナが見た、きのうの眠り',
        'ぐっすり眠れたね。',
        '生理周期',
        '生理のあと',
        '次は 12月30日ごろ',
        '体が軽く感じやすいころ。\n好きなこと、やってみない？',
        '眠りが 18 分のびたよ',
      ]);
      await pump(t, 'FTodayLow');
      expectTexts(['充電してね']);
      await pump(t, 'FTodayFirst');
      expectTexts(['今夜から、\n眠りを見守るね。']);
      expect(find.text('生理周期'), findsNothing);
      await pump(t, 'FTodayNone');
      expectTexts(['きのうの眠り', 'きのうの夜は、\n記録がなかったよ。', '生理周期']);
      await pump(t, 'FTodayOff');
      expectTexts(['3 日間、ルナとつながっていないよ', '生理周期']);
      await pump(t, 'FTodaySync');
      expectTexts(['きのうの眠り', 'きのうの記録を\n同期しているよ']);
    });

    testWidgets('sleep', (t) async {
      await pump(t, 'FKiroku');
      expectTexts([
        '深い眠りが全体の 20%。いつも (16%) より\n多くて、よく休めた夜だったね。',
        '周期と眠り',
        'ぐっすり眠りやすいころだよ。\n夜ふかしは、ほどほどにね。',
        '30 分以内の、短いお昼寝だったね',
      ]);
      await pump(t, 'FKirokuWeek');
      expectTexts(['9日(水) は 1:05 に寝たね。ほかの夜は 23:00〜23:45 だよ。']);
      await pump(t, 'FKirokuMonth');
      expectTexts([
        'ルナが見守った 9 日のうち、5 日が 90 点以上だったよ。',
        'ルナをつけずに眠った夜は「記録なし」になるよ。\n平均には入らないから、気にしなくて大丈夫。',
      ]);
      await pump(t, 'FKirokuNone');
      expectTexts([
        'この夜の記録はないよ',
        'ルナをつけて眠ると、\n次の朝に記録が届くよ。\nつけない夜があっても、大丈夫。',
        '記録のない夜は、今月の平均には入らないよ。',
      ]);
      await pump(t, 'FKirokuLow');
      expectTexts(['今夜は 30 分早く、0:30 までにお布団へ']);
    });

    testWidgets('pushed pages', (t) async {
      await pump(t, 'FWeekly');
      expectTexts(['来週のからだ', '周期の後半へ', '歩数']);
      expect(find.textContaining('7,420', findRichText: true), findsOneWidget);
      await pump(t, 'FDetail');
      expectTexts(['いつもの範囲だよ', '周期と心拍', 'いま記録する']);
      await pump(t, 'FDetailSteps');
      expectTexts(['歩数は、手の動きから数えた目安だよ。']);
      await pump(t, 'FAllData');
      expectTexts(['からだのリズム', '生理周期', '生理のあと']);
    });
  });

  group('female navigation', () {
    testWidgets('home opens its screens', (t) async {
      var log = await pump(t, 'FToday');
      await t.tap(find.text('ルナが見た、きのうの眠り'));
      await t.tap(find.text('生理周期'));
      await t.tap(find.text('HRV'));
      await t.tap(find.text('今週のまとめ'));
      await t.tap(find.text('睡眠'));
      expect(log, ['Kiroku', 'Cycle', 'AllData', 'Weekly', 'VTab.sleep']);

      log = await pump(t, 'FTodayOff');
      await t.tap(find.text('もう一度つなぐ'));
      await t.tap(find.text('生理周期'));
      expect(log, ['reconnect', 'Cycle']);
    });

    testWidgets('cycle notes open the cycle page', (t) async {
      var log = await pump(t, 'FKiroku');
      await t.tap(find.text('周期と眠り'));
      await t.tap(find.text('すべてのデータ'));
      expect(log, ['Cycle', 'AllData']);

      log = await pump(t, 'FWeekly');
      await t.tap(find.text('来週のからだ'));
      await t.tap(find.bySemanticsLabel('戻る'));
      expect(log, ['Cycle', 'back']);

      log = await pump(t, 'FDetail');
      await t.tap(find.text('周期と心拍'));
      await t.tap(find.text('いま記録する'));
      expect(log, ['Cycle', 'measure']);

      log = await pump(t, 'FAllData');
      await t.tap(find.text('生理周期'));
      expect(log, ['Cycle']);
    });
  });

  group('navigation', () {
    testWidgets('home states open their screens', (t) async {
      var log = await pump(t, 'TodayFirst');
      await t.tap(find.text('78%'));
      await t.tap(find.text('安静時心拍数'));
      await t.tap(find.text('HRV'));
      await t.tap(find.text('歩数'));
      await t.tap(find.text('睡眠'));
      expect(log, ['Ring', 'Detail', 'AllData', 'DetailSteps', 'VTab.sleep']);

      log = await pump(t, 'TodayNone');
      await t.tap(find.text('昨夜の記録は\nありません'));
      await t.tap(find.text('最後の記録'));
      await t.tap(find.text('今週のまとめ'));
      expect(log, ['KirokuNone', 'Kiroku', 'Weekly']);

      log = await pump(t, 'TodayOff');
      await t.tap(find.text('もう一度つなぐ'));
      await t.tap(find.text('つながらないときは'));
      expect(log, ['reconnect', 'Help']);

      log = await pump(t, 'TodayLow');
      await t.tap(find.text('充電してください'));
      await t.tap(find.text('ルナが見た、昨夜の眠り'));
      expect(log, ['Ring', 'Kiroku']);
    });

    testWidgets('pushed pages go back and on', (t) async {
      var log = await pump(t, 'Weekly');
      await t.tap(find.bySemanticsLabel('戻る'));
      await t.tap(find.text('自分の AI で詳しく見る'));
      expect(log, ['back', 'DataAI']);

      log = await pump(t, 'Detail');
      await t.tap(find.text('いま測る'));
      await t.tap(find.text('週'));
      await t.pump();
      expect(log, ['measure', 'period 1']);

      log = await pump(t, 'AllData');
      await t.tap(find.text('睡眠時間'));
      await t.tap(find.text('歩数'));
      await t.tap(find.text('血中酸素'));
      expect(log, ['Kiroku', 'DetailSteps', 'Detail']);
    });

    testWidgets('sleep periods and days', (t) async {
      var log = await pump(t, 'KirokuWeek');
      await t.tap(find.text('日').first);
      await t.tap(find.text('月').first);
      await t.tap(find.bySemanticsLabel(RegExp('12月9日')));
      await t.tap(find.bySemanticsLabel(RegExp('12月11日')));
      await t.tap(find.bySemanticsLabel(RegExp('12月8日')));
      expect(log, ['Kiroku', 'KirokuMonth', 'KirokuLow', 'Kiroku']);

      log = await pump(t, 'KirokuMonth');
      await t.tap(find.bySemanticsLabel('12月2日 記録なし'));
      await t.tap(find.bySemanticsLabel('12月9日 スコア 72'));
      await t.tap(find.text('週'));
      expect(log, ['KirokuNone', 'KirokuLow', 'KirokuWeek']);

      log = await pump(t, 'KirokuNone');
      await t.tap(find.text('つけていたのに記録がないとき'));
      expect(log, ['Help']);
    });

    testWidgets('the tip sets a reminder and opens relax', (t) async {
      final log = await pump(t, 'KirokuLow');
      await t.tap(find.text('0:00 にお知らせする'));
      await t.pump();
      expect(find.text('0:00 にお知らせします ✓'), findsOneWidget);
      await t.tap(find.text('0:00 にお知らせします ✓'));
      await t.pump();
      expect(find.text('0:00 にお知らせする'), findsOneWidget);
      await t.tap(find.text('寝る前に「リラックスの時間」（3 分）'));
      expect(log, ['remind true', 'remind false', 'RelaxStart']);
    });

    testWidgets('the steps period switch moves', (t) async {
      final log = await pump(t, 'DetailSteps');
      await t.tap(find.text('月').first);
      await t.pump();
      await t.tap(find.bySemanticsLabel('戻る'));
      expect(log, ['period 2', 'back']);
    });
  });

  for (final name in screens.keys) {
    testWidgets('$name fits 375x667 at 1.3x text', (t) async {
      await pump(t, name, size: const Size(375, 667), scale: 1.3);
      expect(t.takeException(), isNull);
    });
  }
}
