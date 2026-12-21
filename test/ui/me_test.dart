import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voltgen_ring/ui/screens/me/cycle.dart';
import 'package:voltgen_ring/ui/screens/me/data_ai.dart';
import 'package:voltgen_ring/ui/screens/me/gender.dart';
import 'package:voltgen_ring/ui/screens/me/heart_rate.dart';
import 'package:voltgen_ring/ui/screens/me/help.dart';
import 'package:voltgen_ring/ui/screens/me/lock_notify.dart';
import 'package:voltgen_ring/ui/screens/me/me.dart';
import 'package:voltgen_ring/ui/screens/me/monitoring.dart';
import 'package:voltgen_ring/ui/screens/me/notify_settings.dart';
import 'package:voltgen_ring/ui/screens/me/ring.dart';
import 'package:voltgen_ring/ui/widgets/tab_bar.dart';

import 'me_fixtures.dart';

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
  await t.pumpAndSettle();
}

void _expectCopy(List<String> copy) {
  for (final s in copy) {
    expect(find.text(s), findsOneWidget, reason: s);
  }
  expect(find.textContaining('指輪'), findsNothing);
  for (final w in ['検知', '異常', '改善', '不眠']) {
    expect(find.textContaining(w), findsNothing, reason: w);
  }
}

Finder _switch(String label) => find.byWidgetPredicate(
  (w) =>
      w is Semantics &&
      w.properties.label == label &&
      w.properties.toggled != null,
);

bool _isOn(WidgetTester t, String label) =>
    (t.widget(_switch(label)) as Semantics).properties.toggled!;

void main() {
  final screens = <String, Widget Function()>{
    'Me': () => const MeView(data: meFixture),
    'Ring': () => const RingView(data: ringFixture),
    'Monitoring': () => const MonitoringView(data: monitoringFixture),
    'NotifySettings': () => const NotifySettingsView(data: notifyFixture),
    'HeartRate': () => const HeartRateView(),
    'Help': () => const HelpView(ringName: 'ルナ'),
    'DataAI': () => const DataAIView(data: dataAIFixture),
    'Gender': () => const GenderView(),
    'Cycle': () => CycleView(data: cycleFixture),
    'LockNotify': () => const LockNotifyView(data: lockFixture),
    'FMe': () => const MeView(data: meFixtureF, female: true),
    'FRing': () => const RingView(data: ringFixture, female: true),
    'FMonitoring': () =>
        const MonitoringView(data: monitoringFixtureF, female: true),
    'FNotifySettings': () =>
        const NotifySettingsView(data: notifyFixtureF, female: true),
    'FHeartRate': () => const HeartRateView(female: true),
    'FHelp': () => const HelpView(ringName: 'ルナ', female: true),
    'FDataAI': () => const DataAIView(data: dataAIFixtureF, female: true),
    'FGender': () => const GenderView(gender: MeGender.female, female: true),
    'FLockNotify': () => const LockNotifyView(data: lockFixtureF, female: true),
  };

  for (final MapEntry(key: name, value: build) in screens.entries) {
    testWidgets('$name fits 375x667 at text scale 1.3', (t) async {
      await _pump(t, build(), size: const Size(375, 667), scale: 1.3);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('Me: copy and links', (t) async {
    final opened = <String>[];
    final tabs = <VTab>[];
    await _pump(
      t,
      MeView(data: meFixture, onOpen: opened.add, onTab: tabs.add),
    );
    _expectCopy([
      '健康モニタリング',
      '通知',
      'ルナの操作',
      'データと AI 連携',
      'アカウント',
      '未ログイン',
      '性別',
      '男性',
      'ヘルプ・お問い合わせ',
      '78%',
      'あと約 4 日',
      '接続中 ・ 3分前に同期',
    ]);
    for (final s in [
      'A1F3',
      '健康モニタリング',
      '通知',
      'ルナの操作',
      'データと AI 連携',
      'アカウント',
      '性別',
      'ヘルプ・お問い合わせ',
    ]) {
      await t.tap(find.textContaining(s).first);
    }
    expect(opened, [
      'Ring',
      'Monitoring',
      'NotifySettings',
      'Ring',
      'DataAI',
      'Login',
      'Gender',
      'Help',
    ]);
    await t.tap(find.text('ホーム'));
    expect(tabs, [VTab.home]);
  });

  testWidgets('Ring: copy, toggles, links', (t) async {
    final opened = <String>[];
    final toggled = <String, bool>{};
    var back = 0, find_ = 0, unpair = 0;
    await _pump(
      t,
      RingView(
        data: ringFixture,
        onOpen: opened.add,
        onBack: () => back++,
        onFind: () => find_++,
        onUnpair: () => unpair++,
        onToggle: (k, v) => toggled[k] = v,
      ),
    );
    _expectCopy([
      'バッテリー',
      'サイズ',
      'ファームウェア',
      '1.0.91',
      'ファームウェア更新',
      '最新です',
      'ルナを探す',
      '光らせる',
      'ジェスチャー操作',
      'ルナをタップして音楽・カメラを操作',
      'リモート撮影',
      'おやすみモード',
      '23:00–7:00',
      'ペアリングを解除',
    ]);
    expect(_isOn(t, 'ジェスチャー操作'), isTrue);
    await t.tap(_switch('リモート撮影'));
    await t.pumpAndSettle();
    expect(_isOn(t, 'リモート撮影'), isTrue);
    expect(toggled, {'remoteShutter': true});
    await t.tap(find.text('名前'));
    await t.tap(find.text('おやすみモード'));
    await t.tap(find.text('ルナを探す'));
    await t.tap(find.text('ペアリングを解除'));
    await t.tap(find.bySemanticsLabel('戻る'));
    expect(opened, ['OnbName', 'QuietHours']);
    expect([back, find_, unpair], [1, 1, 1]);
  });

  testWidgets('Monitoring: toggles and heart-rate link', (t) async {
    final opened = <String>[];
    final toggled = <String, bool>{};
    await _pump(
      t,
      MonitoringView(
        data: monitoringFixture,
        onOpen: opened.add,
        onToggle: (k, v) => toggled[k] = v,
      ),
    );
    _expectCopy([
      'ルナが自動で測ります。間隔を短くするとバッテリーの減りが早くなります。',
      '心拍数',
      '血中酸素',
      '心拍変動 (HRV)',
      '体表温',
      'ストレス',
      '血圧 (推定・参考値)',
      '医療機器ではありません',
    ]);
    await t.tap(find.text('心拍数'));
    expect(opened, ['HeartRate']);
    await t.tap(_switch('ストレス'));
    await t.tap(_switch('血中酸素'));
    await t.pumpAndSettle();
    expect(toggled, {'stress': true, 'spo2': false});
    expect(_isOn(t, 'ストレス'), isTrue);
  });

  testWidgets('NotifySettings: toggles', (t) async {
    final toggled = <String, bool>{};
    await _pump(
      t,
      NotifySettingsView(
        data: notifyFixture,
        onToggle: (k, v) => toggled[k] = v,
      ),
    );
    _expectCopy([
      'ルナからのお知らせ',
      '今週のまとめ',
      '毎週月曜の朝',
      'いつもと違う変化',
      '充電のお知らせ',
      'LINE でも受け取る',
    ]);
    await t.tap(_switch('LINE でも受け取る'));
    await t.pumpAndSettle();
    expect(toggled, {'line': true});
    expect(_isOn(t, 'LINE でも受け取る'), isTrue);
  });

  testWidgets('HeartRate: choosing an interval', (t) async {
    final chosen = <int>[];
    await _pump(t, HeartRateView(onSelect: chosen.add));
    _expectCopy(['オフにする', '5 分ごと', '30 分ごと', '60 分ごと']);
    await t.tap(find.text('10 分ごと'));
    await t.tap(find.text('オフにする'));
    expect(chosen, [10, 0]);
  });

  testWidgets('Gender: choosing', (t) async {
    final chosen = <MeGender>[];
    await _pump(t, GenderView(onSelect: chosen.add));
    _expectCopy(['女性', '男性', '記録の計算と、ホームに表示する項目に使います。']);
    await t.tap(find.text('女性'));
    expect(chosen, [MeGender.female]);
  });

  testWidgets('Help: copy and contact', (t) async {
    var contact = 0;
    await _pump(t, HelpView(ringName: 'ルナ', onContact: () => contact++));
    _expectCopy([
      'Bluetooth がオンか確認する',
      'ルナを充電ケースに 3 秒戻す',
      'スマホから 1m 以内に置く',
      'アプリを再起動する',
      'お問い合わせ',
    ]);
    await t.tap(find.text('お問い合わせ'));
    expect(contact, 1);
  });

  testWidgets('DataAI: copy puts the summary on the clipboard', (t) async {
    String? clip;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          clip = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    var copied = 0;
    final shared = <String>[];
    final health = <bool>[];
    await _pump(
      t,
      DataAIView(
        data: dataAIFixture,
        onCopied: () => copied++,
        onShare: shared.add,
        onAppleHealth: health.add,
      ),
    );
    _expectCopy(['自分の AI に相談する', 'コピー', '共有', 'Apple ヘルスケアに保存', '準備中']);
    await t.tap(find.text('コピー'));
    await t.pumpAndSettle();
    expect(clip, dataAIFixture.summary);
    expect(copied, 1);
    await t.tap(find.text('共有'));
    expect(shared, [dataAIFixture.summary]);
    await t.tap(_switch('Apple ヘルスケアに保存'));
    expect(health, [false]);
  });

  testWidgets('Cycle: month, steppers, toggles, period today', (t) async {
    final changes = <String, Object>{};
    final started = <DateTime>[];
    await _pump(
      t,
      CycleView(
        data: cycleFixture,
        onChanged: (k, v) => changes[k] = v,
        onPeriodToday: started.add,
      ),
      size: const Size(390, 1160),
    );
    _expectCopy([
      '生理のあと',
      '体が軽く感じやすいころだよ。',
      '次の生理は 12月30日ごろ',
      '2026年12月',
      '今日、生理がきた',
      '28 日',
      '5 日',
      'ホームで内容を隠す',
      '開くときにロック',
      '日にちは目安だよ。',
    ]);
    await t.tap(find.bySemanticsLabel('周期を増やす'));
    await t.pump();
    expect(find.text('29 日'), findsOneWidget);
    await t.tap(find.bySemanticsLabel('生理の日数を減らす'));
    await t.pump();
    expect(find.text('4 日'), findsOneWidget);
    await t.tap(_switch('開くときにロック'));
    await t.pumpAndSettle();
    expect(changes, {'cycleLength': 29, 'periodLength': 4, 'lockOnOpen': true});
    await t.tap(find.text('今日、生理がきた'));
    expect(started, [DateTime(2026, 12, 12)]);
    await t.tap(find.bySemanticsLabel('次の月'));
    await t.pump();
    expect(find.text('2027年1月'), findsOneWidget);
    await t.tap(find.bySemanticsLabel('前の月'));
    await t.pump();
    await t.tap(find.bySemanticsLabel('前の月'));
    await t.pump();
    expect(find.text('2026年11月'), findsOneWidget);
  });

  testWidgets('LockNotify: copy and taps', (t) async {
    final tapped = <int>[];
    await _pump(t, LockNotifyView(data: lockFixture, onTapNote: tapped.add));
    _expectCopy(['12月15日 月曜日', '7:42', 'ルナより：今週のまとめ', '土 9:00']);
    expect(find.text('VOLTGEN'), findsNWidgets(4));
    await t.tap(find.text('ルナより：昨夜はぐっすりでした'));
    expect(tapped, [2]);
  });

  testWidgets('FMe: cycle row, female copy, links', (t) async {
    final opened = <String>[];
    await _pump(t, MeView(data: meFixtureF, female: true, onOpen: opened.add));
    _expectCopy(['生理周期', '11 日目', '女性', '健康モニタリング', '通知']);
    await t.tap(find.text('生理周期'));
    await t.tap(find.text('性別'));
    expect(opened, ['Cycle', 'Gender']);
  });

  testWidgets('FMonitoring: friendly copy and cycle toggle', (t) async {
    final changes = <String, bool>{};
    await _pump(
      t,
      MonitoringView(
        data: monitoringFixtureF,
        female: true,
        onToggle: (k, v) => changes[k] = v,
      ),
    );
    _expectCopy([
      'ルナが自動で記録するよ。\n間隔を短くすると、バッテリーの減りが早くなるよ。',
      '生理周期の目安',
      '体表温から、周期の目安を表示するよ',
    ]);
    expect(_isOn(t, '生理周期の目安'), isFalse);
    await t.tap(_switch('生理周期の目安'));
    await t.pumpAndSettle();
    expect(_isOn(t, '生理周期の目安'), isTrue);
    expect(changes, {'cycleEstimate': true});
  });

  testWidgets('FNotifySettings, FHeartRate, FHelp, FGender: copy', (t) async {
    await _pump(
      t,
      const NotifySettingsView(data: notifyFixtureF, female: true),
    );
    _expectCopy(['まとめは週に 1 回。\nそのほかは、必要なときだけお知らせするね。', 'まとめを LINE に届けるよ']);
    int? minutes;
    await _pump(t, HeartRateView(female: true, onSelect: (m) => minutes = m));
    _expectCopy(['心拍を自動で記録する間隔を選んでね。']);
    await t.tap(find.text('10 分ごと'));
    expect(minutes, 10);
    var contacted = false;
    await _pump(
      t,
      HelpView(ringName: 'ルナ', female: true, onContact: () => contacted = true),
    );
    _expectCopy([
      'あわてなくて大丈夫。\n上から順に試してみてね。',
      'ルナは約 7 日分の記録を覚えているよ。\nその間につながれば、記録はなくならないよ。',
    ]);
    await t.tap(find.text('お問い合わせ'));
    expect(contacted, isTrue);
    MeGender? chosen;
    await _pump(
      t,
      GenderView(
        gender: MeGender.female,
        female: true,
        onSelect: (g) => chosen = g,
      ),
    );
    _expectCopy(['記録の計算と、ホームの表示に使うよ。', '男性を選ぶと、生理周期は表示されなくなるよ。いつでも戻せるよ。']);
    await t.tap(find.text('男性'));
    expect(chosen, MeGender.male);
  });

  testWidgets('FDataAI: include-cycle switch', (t) async {
    bool? include;
    await _pump(
      t,
      DataAIView(
        data: dataAIFixtureF,
        female: true,
        onIncludeCycle: (v) => include = v,
      ),
    );
    _expectCopy(['あなたのデータは、あなたのものだよ。', '生理周期も含める', 'オフのあいだは、周期の記録は入らないよ']);
    await t.tap(_switch('生理周期も含める'));
    await t.pumpAndSettle();
    expect(include, isTrue);
    expect(_isOn(t, '生理周期も含める'), isTrue);
  });

  testWidgets('FRing and FLockNotify: copy and taps', (t) async {
    await _pump(t, const RingView(data: ringFixture, female: true));
    _expectCopy(['ジェスチャー操作', 'ペアリングを解除']);
    int? tapped;
    await _pump(
      t,
      LockNotifyView(
        data: lockFixtureF,
        female: true,
        onTapNote: (i) => tapped = i,
      ),
    );
    _expectCopy(['ルナより：寝る前に充電してね', 'ルナより：きのうはぐっすりだったね']);
    await t.tap(find.text('ルナより：寝る前に充電してね'));
    expect(tapped, 1);
  });
}
