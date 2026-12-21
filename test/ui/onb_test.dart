import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voltgen_ring/ui/screens/onb/login.dart';
import 'package:voltgen_ring/ui/screens/onb/setup.dart';
import 'package:voltgen_ring/ui/screens/onb/signup.dart';
import 'package:voltgen_ring/ui/screens/onb/welcome.dart';
import 'package:voltgen_ring/ui/screens/onb/welcome_back.dart';

import 'onb_fixtures.dart';

/// Every onb screen with the copy it must show.
final _screens = <String, (Widget Function(List<String> log), List<String>)>{
  'Main': (
    (log) => WelcomeView(onOpen: log.add),
    ['眠りを、\nわかりやすく。', 'はじめる', 'ログインして記録を引き継ぐ', '23:40', '6:52'],
  ),
  'OnbLogin': (
    (log) => OnbLoginView(onBack: () => log.add('back')),
    ['ログイン', '記録を保存して、機種変更しても引き継げます。', 'Apple で続ける', 'LINE で続ける'],
  ),
  'Login': (
    (log) => OnbLoginView(fromMe: true, onBack: () => log.add('back')),
    ['記録をクラウドに\n保存する', '機種変更しても記録を引き継げます。', 'メールアドレスで続ける', '電話番号で続ける'],
  ),
  'SignupMail': (
    (log) => SignupContactView(channel: OnbChannel.mail, onSubmit: log.add),
    ['メールアドレスを\n入力してください', 'メールアドレス', '確認コードを送る'],
  ),
  'SignupPhone': (
    (log) => SignupContactView(channel: OnbChannel.phone, onSubmit: log.add),
    ['電話番号を\n入力してください', '携帯電話番号', '+81', 'SMS でコードを送る'],
  ),
  'SignupMailCode': (
    (log) => SignupCodeView(
      channel: OnbChannel.mail,
      sentTo: 'name@example.com',
      resendSeconds: 45,
      onSubmit: log.add,
    ),
    ['届いたコードを\n入力してください', 'メールアドレスを変更する', '確認して続ける'],
  ),
  'SignupPhoneCode': (
    (log) => SignupCodeView(
      channel: OnbChannel.phone,
      sentTo: '090-****-5678',
      resendSeconds: 45,
      onSubmit: log.add,
    ),
    ['090-****-5678 に\nSMS で 6 桁のコードを送りました。', '電話番号を変更する'],
  ),
  'WelcomeBack': (
    (log) => WelcomeBackView(
      data: onbWelcomeBackFixture,
      onConnect: () => log.add('connect'),
    ),
    ['おかえりなさい', '前回のリング', 'ルナ（A1F3）', '男性', '済み', 'リングとつなぐ'],
  ),
  'OnbGender': (
    (log) => OnbGenderView(onSelect: (g) => log.add(g.name)),
    ['1 / 6', '性別を選ぶ', '女性', '男性', 'あとから、マイページで変更できます'],
  ),
  'Onb2': (
    (log) => OnbBluetoothView(onAllow: () => log.add('allow')),
    ['2 / 6', 'Bluetooth を\nオンにする', '許可する', 'あとで'],
  ),
  'Onb3': (
    (log) => OnbSearchView(onShowFound: () => log.add('found')),
    ['3 / 6', 'リングを\n探しています', '見つかったリングを見る'],
  ),
  'Onb4': (
    (log) => OnbPickRingView(rings: onbFoundRingsFixture, onConnect: log.add),
    ['4 / 6', 'リングを選ぶ', 'A1F3', '7C02', '接続', 'すぐ近く ・ バッテリー 78%'],
  ),
  'OnbName': (
    (log) => OnbNameView(initial: onbRingName, onSubmit: log.add),
    ['5 / 6', 'リングに\n名前をつける', '2 / 10', 'この名前にする'],
  ),
  'Onb5': (
    (log) =>
        OnbConsentView(ringName: onbRingName, onStart: () => log.add('start')),
    ['6 / 6', '健康データの\n保存と分析', '健康データの保存と分析に同意する', '同意せずに進む'],
  ),
  'Onb5Sync': (
    (log) => OnbConsentView(
      ringName: onbRingName,
      sync: onbSyncFixture,
      onNext: () => log.add('next'),
    ),
    ['記録を\n同期しています', 'ルナとつながりました', '7 日分の記録を保存中', '次へ'],
  ),
  'Onb6': (
    (log) => OnbDoneView(data: onbDoneFixture, onHome: () => log.add('home')),
    ['ルナの準備が\nできました', '心拍・血中酸素の自動測定', 'オン', 'ホームへ'],
  ),
  'RingNameHas': (
    (log) => RingNameView(
      data: onbRingNameHasFixture,
      onKeep: () => log.add('keep'),
      onRename: () => log.add('rename'),
    ),
    ['このリングの名前は\n「ルナ」です', 'シリアル A1F3', 'このまま使う', '名前を変える'],
  ),
  'RingNameNone': (
    (log) => RingNameView(
      data: onbRingNameNoneFixture,
      onRename: () => log.add('rename'),
      onLater: () => log.add('later'),
    ),
    ['このリングには、\nまだ名前がありません', 'VOLTGEN スマートリング', '名前をつける', 'あとで'],
  ),
  // Female (plum) screens.
  'FWelcomeBack': (
    (log) => WelcomeBackView(
      data: onbFWelcomeBackFixture,
      female: true,
      onConnect: () => log.add('connect'),
    ),
    ['アカウントが見つかったよ。\nこれまでの記録と設定を引き継いだよ。', '女性', 'リングとつなぐ'],
  ),
  'FLogin': (
    (log) =>
        OnbLoginView(fromMe: true, female: true, onBack: () => log.add('back')),
    ['記録をクラウドに\n保存する', '機種変更しても、記録を引き継げるよ。', 'メールアドレスで続ける'],
  ),
  'FOnb2': (
    (log) => OnbBluetoothView(female: true, onAllow: () => log.add('allow')),
    ['Bluetooth を\nオンにしてね', 'リングとの接続だけに使うよ。\n位置情報や連絡先は使わないから、安心してね。', '許可する'],
  ),
  'FOnb3': (
    (log) => OnbSearchView(female: true, onShowFound: () => log.add('found')),
    ['リングを\n探しているよ', '見つからないときは、充電ケースに 3 秒戻してみてね', '見つかったリングを見る'],
  ),
  'FOnb4': (
    (log) => OnbPickRingView(
      rings: onbFoundRingsFixture,
      female: true,
      onConnect: log.add,
    ),
    ['リングを選ぶ', 'リングの内側にある 4 桁と、同じものを選んでね。', '接続'],
  ),
  'FOnbName': (
    (log) => OnbNameView(initial: onbRingName, female: true, onSubmit: log.add),
    ['リングに\n名前をつけよう', 'ソラ', 'コハク', 'まもる', '名前はいつでも変えられます。'],
  ),
  'FOnb5': (
    (log) => OnbConsentView(
      ringName: onbRingName,
      female: true,
      onStart: () => log.add('start'),
    ),
    ['心拍・血中酸素・HRV・睡眠・歩数・生理周期の記録', '毎朝のひとこと、運動の目安づくり、周期のリズム'],
  ),
  'FOnb5Sync': (
    (log) => OnbConsentView(
      ringName: onbRingName,
      sync: onbSyncFixture,
      female: true,
      onNext: () => log.add('next'),
    ),
    ['記録を\n同期しているよ', 'ルナとつながったよ', '時刻を合わせたよ', '7 日分の記録を保存しているよ'],
  ),
  'FOnb6': (
    (log) => OnbDoneView(
      data: onbFDoneFixture,
      female: true,
      onHome: () => log.add('home'),
    ),
    ['ルナの準備が\nできたよ', '心拍・血中酸素の自動記録', 'あとから、マイページで変えられるよ'],
  ),
  'FRingNameHas': (
    (log) => RingNameView(
      data: onbRingNameHasFixture,
      female: true,
      onKeep: () => log.add('keep'),
      onRename: () => log.add('rename'),
    ),
    ['このリングの名前は\n「ルナ」だよ', '前に使っていたときの名前が残っているよ。', '名前を変える？'],
  ),
  'FRingNameNone': (
    (log) => RingNameView(
      data: onbRingNameNoneFixture,
      female: true,
      onRename: () => log.add('rename'),
      onLater: () => log.add('later'),
    ),
    ['このリングには、\nまだ名前がないよ', '名前をつける？', 'あとで'],
  ),
};

void main() {
  Future<List<String>> pump(
    WidgetTester t,
    String name, {
    Size size = const Size(390, 844),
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
          child: Scaffold(body: _screens[name]!.$1(log)),
        ),
      ),
    );
    await t.pump();
    return log;
  }

  for (final MapEntry(key: name, value: (_, copy)) in _screens.entries) {
    testWidgets('$name shows the prototype copy, リング never 指輪', (t) async {
      await pump(t, name);
      for (final s in copy) {
        expect(
          find.textContaining(s, findRichText: true),
          findsWidgets,
          reason: s,
        );
      }
      expect(find.textContaining('指輪', findRichText: true), findsNothing);
    });

    testWidgets('$name fits 375x667 at 1.3x text', (t) async {
      await pump(t, name, size: const Size(375, 667), scale: 1.3);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('Main opens the sign-in page', (t) async {
    final log = await pump(t, 'Main');
    await t.tap(find.text('はじめる'));
    await t.tap(find.text('ログインして記録を引き継ぐ'));
    expect(log, ['OnbLogin', 'OnbLogin']);
  });

  testWidgets('sign-in buttons report their provider', (t) async {
    final got = <Object>[];
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    Future<void> show(bool android) => t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OnbLoginView(
            android: android,
            onProvider: got.add,
            onBack: () => got.add('back'),
            onOpen: got.add,
          ),
        ),
      ),
    );
    await show(false);
    for (final s in ['Apple で続ける', 'LINE で続ける', 'メールアドレスで続ける', '電話番号で続ける']) {
      await t.tap(find.text(s));
    }
    await t.tap(find.bySemanticsLabel('戻る'));
    expect(got, [
      OnbProvider.apple,
      OnbProvider.line,
      OnbProvider.mail,
      OnbProvider.phone,
      'back',
    ]);
    await show(true);
    expect(find.text('Apple で続ける'), findsNothing);
    await t.tap(find.text('Google で続ける'));
    expect(got.last, OnbProvider.google);
  });

  testWidgets('mail: the button wakes up for a valid address', (t) async {
    final log = await pump(t, 'SignupMail');
    await t.tap(find.text('確認コードを送る'));
    expect(log, isEmpty);
    await t.enterText(find.byType(TextField), 'name@exam');
    await t.pump();
    expect(find.text('メールアドレスの形式をご確認ください'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'name@example.com');
    await t.pump();
    expect(find.text('メールアドレスの形式をご確認ください'), findsNothing);
    await t.tap(find.text('確認コードを送る'));
    expect(log, ['name@example.com']);
  });

  testWidgets('phone: only 070/080/090 numbers of 11 digits', (t) async {
    final log = await pump(t, 'SignupPhone');
    await t.enterText(find.byType(TextField), '0312345678');
    await t.pump();
    expect(find.textContaining('070・080・090'), findsOneWidget);
    await t.enterText(find.byType(TextField), '090 1234 5678');
    await t.pump();
    await t.tap(find.text('SMS でコードを送る'));
    expect(log, ['090 1234 5678']);
  });

  testWidgets('code: digits fill the boxes, then submit', (t) async {
    final log = await pump(t, 'SignupMailCode');
    expect(find.textContaining('0:45', findRichText: true), findsOneWidget);
    await t.enterText(find.byType(TextField), '12a34');
    await t.pump();
    for (final d in ['1', '2', '3', '4']) {
      expect(find.text(d), findsOneWidget);
    }
    await t.tap(find.text('確認して続ける'));
    expect(log, isEmpty);
    await t.enterText(find.byType(TextField), '1234567');
    await t.pump();
    expect(find.text('6'), findsOneWidget);
    expect(find.text('7'), findsNothing);
    await t.tap(find.text('確認して続ける'));
    expect(log, ['123456']);
  });

  testWidgets('code: resend once the countdown is over', (t) async {
    var resent = 0, changed = 0;
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    Future<void> show(int s) => t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SignupCodeView(
            channel: OnbChannel.phone,
            sentTo: '090-****-5678',
            resendSeconds: s,
            onResend: () => resent++,
            onChangeContact: () => changed++,
          ),
        ),
      ),
    );
    await show(9);
    expect(find.textContaining('0:09', findRichText: true), findsOneWidget);
    await show(0);
    await t.tap(find.text('コードを再送する'));
    await t.tap(find.text('電話番号を変更する'));
    expect((resent, changed), (1, 1));
  });

  testWidgets('gender: tapping selects and reports it', (t) async {
    final log = await pump(t, 'OnbGender');
    await t.tap(find.text('男性'));
    await t.pump();
    expect(log, ['male']);
    expect(
      t.getSemantics(find.text('男性')),
      matchesSemantics(
        isChecked: true,
        hasCheckedState: true,
        isInMutuallyExclusiveGroup: true,
        isButton: true,
        hasTapAction: true,
        label: '男性',
      ),
    );
  });

  testWidgets('pick ring: only rings in reach connect', (t) async {
    final log = await pump(t, 'Onb4');
    await t.tap(find.text('7C02'));
    await t.tap(find.text('A1F3'));
    expect(log, ['A1F3']);
  });

  testWidgets('name: editing updates the count and submits', (t) async {
    final log = await pump(t, 'OnbName');
    await t.enterText(find.byType(TextField), 'ソラ123456789');
    await t.pump();
    expect(find.text('10 / 10'), findsOneWidget);
    await t.enterText(find.byType(TextField), '');
    await t.pump();
    await t.tap(find.text('この名前にする'));
    expect(log, isEmpty);
    await t.enterText(find.byType(TextField), 'ソラ');
    await t.pump();
    await t.tap(find.text('この名前にする'));
    expect(log, ['ソラ']);
  });

  testWidgets('consent: start needs the box ticked', (t) async {
    final log = await pump(t, 'Onb5');
    await t.tap(find.text('同意して保存をはじめる'));
    expect(log, isEmpty);
    await t.tap(find.text('健康データの保存と分析に同意する'));
    await t.pump();
    await t.tap(find.text('同意して保存をはじめる'));
    expect(log, ['start']);
  });

  testWidgets('the other buttons call back', (t) async {
    for (final (name, label, want) in [
      ('WelcomeBack', 'リングとつなぐ', 'connect'),
      ('Onb2', '許可する', 'allow'),
      ('Onb3', '見つかったリングを見る', 'found'),
      ('Onb5Sync', '次へ', 'next'),
      ('Onb6', 'ホームへ', 'home'),
      ('RingNameHas', 'このまま使う', 'keep'),
      ('RingNameHas', '名前を変える', 'rename'),
      ('RingNameNone', '名前をつける', 'rename'),
      ('RingNameNone', 'あとで', 'later'),
      ('FWelcomeBack', 'リングとつなぐ', 'connect'),
      ('FOnb2', '許可する', 'allow'),
      ('FOnb3', '見つかったリングを見る', 'found'),
      ('FOnb4', '接続', 'A1F3'),
      ('FOnb5Sync', '次へ', 'next'),
      ('FOnb6', 'ホームへ', 'home'),
      ('FRingNameHas', 'このまま使う', 'keep'),
      ('FRingNameHas', '名前を変える', 'rename'),
      ('FRingNameNone', '名前をつける', 'rename'),
      ('FRingNameNone', 'あとで', 'later'),
    ]) {
      final log = await pump(t, name);
      await t.tap(find.text(label));
      expect(log, [want], reason: '$name $label');
    }
  });

  testWidgets('female name: a suggestion becomes the name', (t) async {
    final log = await pump(t, 'FOnbName');
    await t.tap(find.text('コハク'));
    await t.pump();
    expect(find.text('3 / 10'), findsOneWidget);
    await t.tap(find.text('この名前にする'));
    expect(log, ['コハク']);
  });

  testWidgets('female consent: start needs the box ticked', (t) async {
    final log = await pump(t, 'FOnb5');
    await t.tap(find.text('同意して保存をはじめる'));
    expect(log, isEmpty);
    await t.tap(find.text('健康データの保存と分析に同意する'));
    await t.pump();
    await t.tap(find.text('同意して保存をはじめる'));
    expect(log, ['start']);
  });
}
