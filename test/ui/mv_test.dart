import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voltgen_ring/ui/screens/mv/interval_walk.dart';
import 'package:voltgen_ring/ui/screens/mv/relax.dart';
import 'package:voltgen_ring/ui/screens/mv/sport.dart';
import 'package:voltgen_ring/ui/screens/mv/sport_rec.dart';
import 'package:voltgen_ring/ui/widgets/tab_bar.dart';

import 'mv_fixtures.dart';

Future<void> _pump(
  WidgetTester t,
  Widget child, {
  Size size = const Size(390, 844),
  double scale = 1,
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
        child: Scaffold(body: child),
      ),
    ),
  );
}

void _expectCopy(List<String> copy) {
  for (final s in copy) {
    expect(find.textContaining(s, findRichText: true), findsWidgets, reason: s);
  }
  expect(find.textContaining('指輪', findRichText: true), findsNothing);
}

/// Every screen with its prototype copy.
final _screens = <String, (Widget, List<String>)>{
  'Sport': (
    const SportView(data: sportFixture),
    [
      '12月12日(土)',
      'おすすめ ・ 30 分',
      'メリハリウォーク',
      'リラックスの時間',
      '176 種目',
      '運動を記録',
      '最近の運動',
      '約 236 kcal',
      '自動',
      '消費カロリーは推定値です。',
    ],
  ),
  'SportList': (
    const SportListView(data: sportListFixture),
    ['運動を選ぶ', '種目を探す', 'よく使う', 'すべての種目', '障害物レース', 'レジャー・その他'],
  ),
  'SportRec': (
    const SportRecView(data: sportLiveFixture, elapsed: sportElapsedFixture),
    ['記録中', '経過時間', '12:48', '心拍数', '130', 'ルナが心拍を見守っています。', '長押しで終了'],
  ),
  'SportRecPause': (
    const SportRecPauseView(
      data: sportLiveFixture,
      elapsed: sportElapsedFixture,
    ),
    ['一時停止中', '再開する', '終了して記録する', 'ここまでの 12:48 が、記録に残ります。'],
  ),
  'SportRecDone': (
    const SportRecDoneView(data: sportDoneFixture),
    [
      '12月12日(土) 7:30 – 7:55',
      'おつかれさまでした',
      '25 分の筋力トレーニングを記録しました。',
      '消費カロリー（推定）',
      '最高心拍数',
      '心拍数の変化',
      'この記録は「最近の運動」に入りました。',
      '運動＆休憩に戻る',
    ],
  ),
  'IwIntro': (
    const IwIntroView(plan: iwPlanFixture),
    [
      'メリハリウォーク ・ 30 分',
      '早歩きと、ゆっくり歩きを\n3 分ずつ。',
      'これを 5 回繰り返します。',
      '早歩き ・ 緑の画面',
      'ゆっくり ・ 白い画面',
      '早歩き 114 以上 ・ ゆっくり 90 以下',
      '体力チェックで測り直せます',
      'はじめる',
    ],
  ),
  'IwCountdown': (const IwCountdownView(count: 3), ['3', '早歩きから始まります', 'やめる']),
  'IwFast': (
    const IwWalkView(
      plan: iwPlanFixture,
      elapsed: iwFastElapsed,
      heartRate: 119,
    ),
    ['1 / 5', '早歩き', '1:10', '119', '一時停止'],
  ),
  'IwSlow': (
    const IwWalkView(
      plan: iwPlanFixture,
      elapsed: iwSlowElapsed,
      heartRate: 83,
    ),
    ['1 / 5', 'ゆっくり', '0:50', '83'],
  ),
  'IwPause': (
    const IwPauseView(plan: iwPlanFixture, elapsed: iwPauseElapsed),
    ['3 / 5', '一時停止中', '13:20', '経過', '終了する', '終了すると、ここまでを記録します。'],
  ),
  'IwSummary': (
    const IwSummaryView(data: iwSummaryFixture),
    [
      '12月12日(土) 17:20',
      '早歩きは 5 回とも、目安に届きました。',
      '距離',
      '平均',
      '103',
      '消費カロリー（推定）',
      'ゆっくり',
      '閉じる',
    ],
  ),
  'IwCheck': (
    const IwCheckView(plan: iwPlanFixture),
    ['はじめての方へ', 'まず 3 分、\nいちばん速く歩きます', 'ルナが目安を決めます。', 'あとで'],
  ),
  'IwCheckRun': (
    const IwCheckRunView(left: Duration(seconds: 84), heartRate: 131),
    ['131', 'できるだけ速く', '1:24', '中止する'],
  ),
  'IwCheckDone': (
    const IwCheckDoneView(plan: iwPlanFixture),
    ['体力チェック', 'あなたの目安が\n決まりました', 'bpm 以上', 'bpm 以下', 'メリハリウォークをはじめる'],
  ),
  'RelaxStart': (
    const RelaxStartView(watcher: 'ルナ'),
    [
      '運動＆休憩',
      'リラックスの時間',
      '1 分',
      '5 分',
      'ルナが心拍と HRV を見守ります。',
      '気分が悪くなったら、すぐにやめてください。',
    ],
  ),
  'RelaxSession': (
    const RelaxSessionView(minutes: 3, time: relaxSessionTime),
    ['リラックスの時間', '3:00', 'まもなくはじまります', 'おわる'],
  ),
  'RelaxResult': (
    const RelaxResultView(data: relaxResultFixture),
    [
      'リラックスの時間 ・ 3 分',
      '8 下がりました',
      '13 上がりました',
      'はじめ',
      'おわり',
      '数値は目安です。',
      'とじる',
      'もう一度',
    ],
  ),
};

void main() {
  for (final MapEntry(key: name, value: (screen, copy)) in _screens.entries) {
    testWidgets('$name shows the prototype copy', (t) async {
      await _pump(t, screen);
      _expectCopy(copy);
    });
    testWidgets('$name fits a small phone with large text', (t) async {
      await _pump(t, screen, size: const Size(375, 667), scale: 1.3);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('Sport opens its flows, records and tabs', (t) async {
    final opened = <String>[];
    VTab? tab;
    await _pump(
      t,
      SportView(data: sportFixture, onOpen: opened.add, onTab: (v) => tab = v),
    );
    await t.tap(find.text('メリハリウォーク').first);
    await t.tap(find.text('リラックスの時間'));
    await t.tap(find.text('運動を記録'));
    await t.tap(find.text('約 138 kcal'));
    await t.tap(find.text('約 104 kcal'));
    await t.tap(find.text('ホーム'));
    expect(opened, [
      'IwIntro',
      'RelaxStart',
      'SportList',
      'IwSummary',
      'SportRecDone',
    ]);
    expect(tab, VTab.home);
  });

  testWidgets('SportList picks an exercise and opens categories', (t) async {
    final picked = <String>[];
    var back = 0;
    await _pump(
      t,
      SportListView(
        data: sportListFixture,
        onPick: picked.add,
        onBack: () => back++,
      ),
    );
    await t.tap(find.text('ヨガ'));
    await t.tap(find.text('競歩'));
    await t.tap(find.bySemanticsLabel('戻る'));
    expect(picked, ['ヨガ', '競歩']);
    expect(back, 1);
    // Closing 歩く・走る hides its exercises.
    await t.tap(find.text('歩く・走る'));
    await t.pump();
    expect(find.text('競歩'), findsNothing);
    await t.tap(find.text('歩く・走る'));
    await t.pump();
    expect(find.text('競歩'), findsOneWidget);
  });

  testWidgets('recording counts, pauses, resumes and ends on long press', (
    t,
  ) async {
    Duration? done;
    await _pump(
      t,
      SportRecordFlow(data: sportLiveFixture, onFinish: (d) => done = d),
    );
    await t.pump(const Duration(seconds: 65));
    expect(find.text('1:05'), findsOneWidget);
    await t.tap(find.text('一時停止'));
    await t.pump();
    expect(find.text('一時停止中'), findsOneWidget);
    await t.pump(const Duration(seconds: 30));
    expect(find.text('ここまでの 1:05 が、記録に残ります。'), findsOneWidget);
    await t.tap(find.text('再開する'));
    await t.pump();
    await t.pump(const Duration(seconds: 10));
    expect(find.text('1:15'), findsOneWidget);
    await t.tap(find.text('長押しで終了'));
    await t.pump();
    expect(done, isNull, reason: 'a short tap does not end');
    await t.longPress(find.text('長押しで終了'));
    await t.pump();
    expect(done?.inSeconds, 75);
  });

  testWidgets('SportRecDone goes back to the tab', (t) async {
    var back = 0;
    await _pump(
      t,
      SportRecDoneView(data: sportDoneFixture, onBack: () => back++),
    );
    await t.tap(find.text('運動＆休憩に戻る'));
    await t.tap(find.bySemanticsLabel('戻る'));
    expect(back, 2);
  });

  testWidgets('IwIntro: back, check and start', (t) async {
    final calls = <String>[];
    await _pump(
      t,
      IwIntroView(
        plan: iwPlanFixture,
        onBack: () => calls.add('back'),
        onCheck: () => calls.add('IwCheck'),
        onStart: () => calls.add('IwCountdown'),
      ),
    );
    await t.tap(find.bySemanticsLabel('戻る'));
    await t.tap(find.text('あなたの心拍数の目安'));
    await t.tap(find.text('はじめる'));
    expect(calls, ['back', 'IwCheck', 'IwCountdown']);
  });

  testWidgets('interval walk: countdown, fast, slow, pause, end', (t) async {
    Duration? walked;
    await _pump(
      t,
      IntervalWalkFlow(
        plan: iwPlanFixture,
        heartRateAt: (e) => 100 + e.inSeconds % 10,
        onFinish: (d) => walked = d,
      ),
    );
    expect(find.text('3'), findsOneWidget);
    await t.pump(const Duration(seconds: 1));
    expect(find.text('2'), findsOneWidget);
    await t.pump(const Duration(seconds: 2));
    expect(find.text('早歩き'), findsOneWidget);
    expect(find.text('3:00'), findsOneWidget);
    expect(find.text('1 / 5'), findsOneWidget);
    await t.pump(const Duration(minutes: 3));
    expect(find.text('ゆっくり'), findsOneWidget);
    await t.pump(const Duration(minutes: 3));
    expect(find.text('2 / 5'), findsOneWidget);
    await t.tap(find.text('一時停止'));
    await t.pump();
    expect(find.text('6:00'), findsOneWidget);
    await t.tap(find.text('終了する'));
    expect(walked, const Duration(minutes: 6));
  });

  testWidgets('interval walk ends by itself after 30 minutes', (t) async {
    Duration? walked;
    await _pump(
      t,
      IntervalWalkFlow(
        plan: iwPlanFixture,
        heartRateAt: (_) => 110,
        onFinish: (d) => walked = d,
      ),
    );
    for (var i = 0; i < 34; i++) {
      await t.pump(const Duration(minutes: 1));
    }
    expect(walked, const Duration(minutes: 30));
  });

  testWidgets('countdown can be skipped or stopped', (t) async {
    var stop = 0, skip = 0;
    await _pump(
      t,
      IwCountdownView(count: 2, onStop: () => stop++, onSkip: () => skip++),
    );
    await t.tap(find.text('2'));
    await t.tap(find.text('やめる'));
    expect((stop, skip), (1, 1));
  });

  testWidgets('IwSummary closes', (t) async {
    var closed = 0;
    await _pump(
      t,
      IwSummaryView(data: iwSummaryFixture, onClose: () => closed++),
    );
    await t.tap(find.text('閉じる'));
    await t.tap(find.bySemanticsLabel('戻る'));
    expect(closed, 2);
  });

  testWidgets('fitness check: start, later, stop, done', (t) async {
    final calls = <String>[];
    await _pump(
      t,
      IwCheckView(
        plan: iwPlanFixture,
        onStart: () => calls.add('run'),
        onLater: () => calls.add('later'),
        onBack: () => calls.add('back'),
      ),
    );
    await t.tap(find.text('はじめる'));
    await t.tap(find.text('あとで'));
    await t.tap(find.bySemanticsLabel('戻る'));
    await _pump(
      t,
      FitnessCheckFlow(
        heartRateAt: (_) => 131,
        onDone: () => calls.add('done'),
        onStop: () => calls.add('stop'),
      ),
    );
    expect(find.text('3:00'), findsOneWidget);
    await t.pump(const Duration(seconds: 96));
    expect(find.text('1:24'), findsOneWidget);
    await t.tap(find.text('中止する'));
    await t.pump(const Duration(seconds: 90));
    await t.pump();
    await _pump(
      t,
      IwCheckDoneView(
        plan: iwPlanFixture,
        onStartWalk: () => calls.add('walk'),
        onLater: () => calls.add('later'),
        onClose: () => calls.add('close'),
      ),
    );
    await t.tap(find.text('メリハリウォークをはじめる'));
    await t.tap(find.text('あとで'));
    await t.tap(find.bySemanticsLabel('閉じる'));
    expect(calls, [
      'run',
      'later',
      'back',
      'stop',
      'done',
      'walk',
      'later',
      'close',
    ]);
  });

  testWidgets('RelaxStart picks the length', (t) async {
    final started = <int>[];
    await _pump(t, RelaxStartView(watcher: 'ルナ', onStart: started.add));
    await t.tap(find.text('はじめる'));
    await t.tap(find.text('5 分'));
    await t.pump();
    await t.tap(find.text('はじめる'));
    expect(started, [3, 5]);
  });

  testWidgets('relax session counts down, breathes and ends', (t) async {
    var ended = 0;
    await _pump(t, RelaxSessionFlow(minutes: 1, onEnd: () => ended++));
    expect(find.text('まもなくはじまります'), findsOneWidget);
    expect(find.text('1:00'), findsOneWidget);
    await t.pump(); // the ticker's first frame is its zero
    await t.pump(const Duration(seconds: 4));
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('まもなくはじまります'), findsNothing);
    expect(find.text('0:59'), findsOneWidget);
    // Hold a finger on the field.
    final g = await t.startGesture(const Offset(195, 400));
    await t.pump(const Duration(seconds: 1));
    await g.up();
    await t.pump(const Duration(seconds: 60));
    expect(ended, 1);
  });

  testWidgets('おわる ends the session early', (t) async {
    var ended = 0;
    await _pump(t, RelaxSessionFlow(minutes: 3, onEnd: () => ended++));
    await t.pump(const Duration(seconds: 5));
    await t.tap(find.text('おわる'));
    expect(ended, 1);
  });

  test('the breath slows from 6 s to 11 s', () {
    expect(RelaxField.phase(3), 0);
    expect(RelaxField.phase(3 + 3), closeTo(0.5, 0.02));
    expect(RelaxField.cue(4), 'すって');
    expect(RelaxField.cue(7), 'はいて');
    // After 55 s a breath takes 11 s.
    final a = RelaxField.phase(3 + 60), b = RelaxField.phase(3 + 65.5);
    expect((b - a) % 1, closeTo(0.5, 0.01));
  });

  testWidgets('RelaxResult closes or starts again', (t) async {
    final calls = <String>[];
    await _pump(
      t,
      RelaxResultView(
        data: relaxResultFixture,
        onClose: () => calls.add('close'),
        onAgain: () => calls.add('again'),
      ),
    );
    await t.tap(find.text('とじる'));
    await t.tap(find.text('もう一度'));
    expect(calls, ['close', 'again']);
  });
}
