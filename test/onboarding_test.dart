import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voltgen_ring/main.dart';
import 'package:voltgen_ring/ring/ring_device.dart';
import 'package:voltgen_ring/screens/onboarding/bluetooth_screen.dart';
import 'package:voltgen_ring/screens/onboarding/code_screen.dart';
import 'package:voltgen_ring/screens/onboarding/consent_screen.dart';
import 'package:voltgen_ring/screens/onboarding/contact_screen.dart';
import 'package:voltgen_ring/screens/onboarding/done_screen.dart';
import 'package:voltgen_ring/screens/onboarding/gender_screen.dart';
import 'package:voltgen_ring/screens/onboarding/login_screen.dart';
import 'package:voltgen_ring/screens/onboarding/name_screen.dart';
import 'package:voltgen_ring/screens/onboarding/search_screen.dart';
import 'package:voltgen_ring/screens/onboarding/select_screen.dart';
import 'package:voltgen_ring/screens/onboarding/setup_flow.dart';
import 'package:voltgen_ring/screens/onboarding/setup_services.dart';
import 'package:voltgen_ring/screens/onboarding/setup_widgets.dart';
import 'package:voltgen_ring/screens/onboarding/welcome_back_screen.dart';
import 'package:voltgen_ring/screens/onboarding/welcome_screen.dart';
import 'package:voltgen_ring/screens/settings/profile_screens.dart';
import 'package:voltgen_ring/theme/look.dart';
import 'package:voltgen_ring/theme/tokens.dart';

const _newUser = Account(id: 'a@b.jp', method: SignInMethod.email);
const _returning = Account(
  id: 'back@example.com',
  method: SignInMethod.email,
  returning: true,
  gender: Gender.male,
  ringName: 'ルナ',
  ringSerial: 'A1F3',
  recordDays: 289,
  healthConsent: true,
);
const _a1f3 = FoundRing(serial: 'A1F3', rssi: -48, battery: 78);

SetupResult? lastResult;

SetupFlow _flow({bool ios = true, bool bluetooth = true}) => SetupFlow(
  auth: FakeAuthService(delay: const Duration(milliseconds: 10)),
  rings: FakeRingSetup(
    findAfter: const Duration(milliseconds: 500),
    step: const Duration(milliseconds: 20),
    bluetoothGranted: bluetooth,
  ),
  isIOS: ios,
  onDone: (_, r) => lastResult = r,
);

Future<void> _show(WidgetTester t, Widget page) async {
  t.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
  await t.pumpWidget(MaterialApp(theme: buildTheme(), home: page));
  await t.pump();
}

Pill _pill(WidgetTester t, String label) =>
    t.widget<Pill>(find.widgetWithText(Pill, label));

void main() {
  setUp(() => lastResult = null);

  testWidgets('welcome leads to login', (t) async {
    await _show(t, WelcomeScreen(flow: _flow()));
    expect(find.text('眠りを、\nわかりやすく。'), findsOneWidget);
    await t.tap(find.text('はじめる'));
    await t.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('login shows Apple on iPhone and Google on Android', (t) async {
    await _show(t, LoginScreen(flow: _flow(ios: true)));
    expect(find.text('Apple で続ける'), findsOneWidget);
    expect(find.text('Google で続ける'), findsNothing);
    for (final l in ['LINE で続ける', 'メールアドレスで続ける', '電話番号で続ける']) {
      expect(find.text(l), findsOneWidget);
    }
    await _show(t, LoginScreen(flow: _flow(ios: false)));
    expect(find.text('Google で続ける'), findsOneWidget);
    expect(find.text('Apple で続ける'), findsNothing);
  });

  testWidgets('LINE sign-in of a new account goes to gender', (t) async {
    await _show(t, LoginScreen(flow: _flow()));
    await t.tap(find.text('LINE で続ける'));
    await t.pumpAndSettle();
    expect(find.byType(GenderScreen), findsOneWidget);
  });

  test('contact parsing', () {
    expect(parseContact(ContactKind.email, ' a@b.jp '), 'a@b.jp');
    expect(parseContact(ContactKind.email, 'a@b'), isNull);
    expect(parseContact(ContactKind.phone, '090 1234 5678'), '09012345678');
    expect(parseContact(ContactKind.phone, '03-1234-5678'), isNull);
    expect(maskPhone('09012345678'), '090-****-5678');
  });

  testWidgets('email entry enables the button only for a valid address', (
    t,
  ) async {
    await _show(t, ContactScreen(flow: _flow(), kind: ContactKind.email));
    expect(_pill(t, '確認コードを送る').onPressed, isNull);
    await t.enterText(find.byType(TextField), 'name@');
    await t.pump();
    expect(_pill(t, '確認コードを送る').onPressed, isNull);
    await t.enterText(find.byType(TextField), 'name@example.com');
    await t.pump();
    await t.tap(find.text('確認コードを送る'));
    await t.pumpAndSettle();
    expect(find.byType(CodeScreen), findsOneWidget);
    expect(find.textContaining('name@example.com'), findsOneWidget);
  });

  testWidgets('phone entry sends an SMS code to a masked number', (t) async {
    await _show(t, ContactScreen(flow: _flow(), kind: ContactKind.phone));
    expect(find.text('+81'), findsOneWidget);
    await t.enterText(find.byType(TextField), '090 1234 5678');
    await t.pump();
    await t.tap(find.text('SMS でコードを送る'));
    await t.pumpAndSettle();
    expect(find.textContaining('090-****-5678'), findsOneWidget);
  });

  testWidgets('code screen: wrong code shows an error, resend after 45 s', (
    t,
  ) async {
    final f = _flow();
    await _show(
      t,
      CodeScreen(flow: f, kind: ContactKind.email, target: 'a@b.jp'),
    );
    expect(find.text('コードを再送する（0:45）'), findsOneWidget);
    await t.enterText(find.byKey(const Key('code-field')), '000000');
    await t.pump();
    await t.tap(find.text('確認して続ける'));
    await t.pump(const Duration(milliseconds: 50));
    expect(find.text('コードが違います。もう一度ご確認ください'), findsOneWidget);
    await t.pump(const Duration(seconds: 45));
    expect(find.text('コードを再送する'), findsOneWidget);
    await t.enterText(find.byKey(const Key('code-field')), '123456');
    await t.pump();
    await t.tap(find.text('確認して続ける'));
    await t.pumpAndSettle();
    expect(find.byType(GenderScreen), findsOneWidget);
  });

  testWidgets('a known address comes back to おかえりなさい', (t) async {
    final f = _flow();
    await _show(
      t,
      CodeScreen(flow: f, kind: ContactKind.email, target: 'back@example.com'),
    );
    await t.enterText(find.byKey(const Key('code-field')), '123456');
    await t.pump();
    await t.tap(find.text('確認して続ける'));
    await t.pumpAndSettle();
    expect(find.byType(WelcomeBackScreen), findsOneWidget);
    expect(find.text('289 日分'), findsOneWidget);
    expect(find.text('ルナ（A1F3）'), findsOneWidget);
    await t.tap(find.text('リングとつなぐ'));
    await t.pumpAndSettle();
    expect(find.byType(BluetoothScreen), findsOneWidget);
  });

  testWidgets('gender is required and moves on with one tap', (t) async {
    final f = _flow()..account = _newUser;
    await _show(t, GenderScreen(flow: f));
    expect(find.text('あとで'), findsNothing);
    expect(find.text('1 / 6'), findsOneWidget);
    await t.tap(find.text('女性'));
    await t.pumpAndSettle();
    expect(f.gender, Gender.female);
    expect(find.byType(BluetoothScreen), findsOneWidget);
  });

  testWidgets('bluetooth: declined shows a hint, あとで skips pairing', (t) async {
    final f = _flow(bluetooth: false)
      ..account = _newUser
      ..gender = Gender.male;
    await _show(t, BluetoothScreen(flow: f));
    await t.tap(find.text('許可する'));
    await t.pumpAndSettle();
    expect(find.text('スマホの設定で Bluetooth を許可してください'), findsOneWidget);
    await t.tap(find.text('あとで'));
    await t.pumpAndSettle();
    expect(find.byType(ConsentScreen), findsOneWidget);
    expect(f.ring, isNull);
  });

  testWidgets('search moves to select when rings are found', (t) async {
    final f = _flow()..account = _newUser;
    await _show(t, SearchScreen(flow: f));
    expect(find.text('リングを\n探しています'), findsOneWidget);
    await t.pump(const Duration(milliseconds: 600));
    await t.pumpAndSettle();
    expect(find.byType(SelectScreen), findsOneWidget);
  });

  testWidgets('search offers a retry when nothing is found', (t) async {
    final f = SetupFlow(
      auth: FakeAuthService(),
      rings: FakeRingSetup(rings: const []),
      onDone: (_, _) {},
    );
    await _show(t, SearchScreen(flow: f, timeout: const Duration(seconds: 2)));
    await t.pump(const Duration(seconds: 3));
    expect(find.text('リングが\n見つかりません'), findsOneWidget);
    expect(find.text('もう一度探す'), findsOneWidget);
  });

  testWidgets('select rows share height and the 接続 button', (t) async {
    final f = _flow()..account = _newUser;
    await _show(
      t,
      SelectScreen(
        flow: f,
        rings: [
          _a1f3,
          const FoundRing(serial: '7C02', rssi: -78),
        ],
      ),
    );
    expect(find.text('すぐ近く ・ バッテリー 78%'), findsOneWidget);
    expect(find.text('少し離れた場所'), findsOneWidget);
    expect(find.text('接続'), findsNWidgets(2));
    final hs = [
      for (final s in ['A1F3', '7C02'])
        t
            .getSize(
              find
                  .ancestor(of: find.text(s), matching: find.byType(Container))
                  .first,
            )
            .height,
    ];
    expect(hs[0], hs[1]);
    await t.tap(find.text('A1F3'));
    await t.pumpAndSettle();
    expect(find.byType(NameScreen), findsOneWidget);
  });

  testWidgets('the same ring of a returning account keeps its name', (t) async {
    final f = _flow()..account = _returning;
    await _show(t, SelectScreen(flow: f, rings: const [_a1f3]));
    await t.tap(find.text('A1F3'));
    await t.pumpAndSettle();
    expect(find.text('このリングの名前は\n「ルナ」です'), findsOneWidget);
    await t.tap(find.text('このまま使う'));
    await t.pumpAndSettle();
    expect(f.ringName, 'ルナ');
  });

  testWidgets('name needs text; あとで leaves it empty', (t) async {
    final f = _flow()
      ..account = _newUser
      ..ring = _a1f3;
    await _show(t, NameScreen(flow: f));
    expect(_pill(t, 'この名前にする').onPressed, isNull);
    await t.enterText(find.byType(TextField), 'ソラ');
    await t.pump();
    expect(find.text('2 / 10'), findsOneWidget);
    await t.tap(find.text('この名前にする'));
    await t.pumpAndSettle();
    expect(f.ringName, 'ソラ');
    expect(find.byType(ConsentScreen), findsOneWidget);
  });

  testWidgets('consent: agree, import the history, then done', (t) async {
    final f = _flow()
      ..account = _newUser
      ..gender = Gender.male
      ..ring = _a1f3
      ..ringName = 'ソラ';
    await _show(t, ConsentScreen(flow: f));
    expect(_pill(t, '同意して保存をはじめる').onPressed, isNull);
    expect(find.textContaining('診断'), findsNothing);
    await t.tap(find.text('健康データの保存と分析に同意する'));
    await t.pump();
    await t.tap(find.text('同意して保存をはじめる'));
    await t.pump();
    expect(find.text('ソラとつながりました'), findsOneWidget);
    expect(_pill(t, '次へ').onPressed, isNull);
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('100%'), findsOneWidget);
    await t.tap(find.text('次へ'));
    await t.pumpAndSettle();
    expect(find.byType(DoneScreen), findsOneWidget);
    expect(f.consent, isTrue);
  });

  testWidgets('declining consent still finishes the setup', (t) async {
    final f = _flow()
      ..account = _newUser
      ..gender = Gender.female;
    await _show(t, ConsentScreen(flow: f));
    await t.tap(find.text('同意せずに進む'));
    await t.pumpAndSettle();
    expect(find.text('設定が\nできました'), findsOneWidget);
    expect(f.consent, isFalse);
  });

  testWidgets('done names the ring, and no health store yet', (t) async {
    final f = _flow(ios: false)
      ..account = _newUser
      ..gender = Gender.male
      ..ring = _a1f3
      ..ringName = 'ルナ'
      ..consent = true;
    await _show(t, DoneScreen(flow: f));
    expect(find.text('ルナの準備が\nできました'), findsOneWidget);
    expect(find.text('ヘルスコネクトに保存'), findsNothing);
    await t.tap(find.text('ホームへ'));
    expect(lastResult?.ringName, 'ルナ');
    expect(lastResult?.ringSerial, 'A1F3');
    expect(lastResult?.healthConsent, isTrue);
  });

  testWidgets('search waits for slower rings before showing the list', (
    t,
  ) async {
    final f = SetupFlow(
      auth: FakeAuthService(),
      rings: _SlowRings(),
      onDone: (_, _) {},
    );
    await _show(t, SearchScreen(flow: f));
    await t.pump(const Duration(milliseconds: 600));
    // The first ring is in, the second not yet: still searching.
    expect(find.byType(SelectScreen), findsNothing);
    await t.pump(const Duration(seconds: 2));
    await t.pump();
    expect(find.byType(SelectScreen), findsOneWidget);
    expect(find.text('A1F3'), findsOneWidget);
    expect(find.text('7C02'), findsOneWidget);
    await t.pump(const Duration(seconds: 30));
  });

  testWidgets('a failed first import does not block the setup', (t) async {
    final f = SetupFlow(
      auth: FakeAuthService(),
      rings: _SlowRings(),
      onDone: (_, _) {},
    )
      ..account = _newUser
      ..gender = Gender.male
      ..ring = _a1f3;
    await _show(t, ConsentScreen(flow: f));
    await t.tap(find.text('健康データの保存と分析に同意する'));
    await t.pump();
    await t.tap(find.text('同意して保存をはじめる'));
    await t.pump(const Duration(milliseconds: 100));
    expect(find.text('記録は\nあとで同期します'), findsOneWidget);
    expect(_pill(t, '次へ').onPressed, isNotNull);
    await t.tap(find.text('次へ'));
    await t.pumpAndSettle();
    expect(find.byType(DoneScreen), findsOneWidget);
  });

  for (final female in [false, true]) {
  testWidgets('whole setup by email ends on the home tab, ${female ? '女性' : '男性'}', (t) async {
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await t.pumpWidget(
      VoltgenApp(
        ring: MockRingDevice(),
        now: DateTime(2026, 12, 12),
        showSetup: true,
        auth: FakeAuthService(delay: const Duration(milliseconds: 10)),
        ringSetup: FakeRingSetup(
          findAfter: const Duration(milliseconds: 100),
          step: const Duration(milliseconds: 10),
        ),
      ),
    );
    await t.tap(find.text('はじめる'));
    await t.pumpAndSettle();
    await t.tap(find.text('メールアドレスで続ける'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'new@example.com');
    await t.pump();
    await t.tap(find.text('確認コードを送る'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('code-field')), '123456');
    await t.pump();
    await t.tap(find.text('確認して続ける'));
    await t.pumpAndSettle();
    await t.tap(find.text(female ? '女性' : '男性'));
    await t.pumpAndSettle();
    await t.tap(find.text('許可する'));
    await t.pumpAndSettle();
    await t.pump(const Duration(milliseconds: 200));
    await t.pumpAndSettle();
    await t.tap(find.text('A1F3'));
    await t.pumpAndSettle();
    await t.tap(find.text('あとで'));
    await t.pumpAndSettle();
    await t.tap(find.text('健康データの保存と分析に同意する'));
    await t.pump();
    await t.tap(find.text('同意して保存をはじめる'));
    await t.pumpAndSettle();
    await t.tap(find.text('次へ'));
    await t.pumpAndSettle();
    expect(find.text('リングの準備が\nできました'), findsOneWidget);
    await t.tap(find.text('ホームへ'));
    await t.pumpAndSettle();
    expect(find.text('12月12日(土)'), findsOneWidget);

    // What was chosen in setup carries into the app.
    final ctx = t.element(find.text('12月12日(土)'));
    expect(Look.of(ctx), female ? Look.soft : Look.standard);
    expect(find.text('生理周期を記録する'),
        female ? findsOneWidget : findsNothing);
    await t.tap(find.text('マイページ'));
    await t.pumpAndSettle();
    expect(find.text('メールアドレス'), findsOneWidget);
    expect(find.text('未ログイン'), findsNothing);
    expect(find.text(female ? '女性' : '男性'), findsOneWidget);

    // 性別 can be changed there, and the look follows.
    await t.tap(find.text('性別'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(ValueKey('gender-${female ? 'male' : 'female'}')));
    await t.pumpAndSettle();
    expect(Look.of(t.element(find.byType(GenderSettingScreen))),
        female ? Look.standard : Look.soft);
  });
  }
}

/// Rings that answer one after another, and an import that breaks.
class _SlowRings implements RingSetup {
  @override
  Future<bool> requestBluetooth() async => true;

  @override
  Stream<List<FoundRing>> scan() async* {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    yield const [FoundRing(serial: '7C02', rssi: -78)];
    await Future<void>.delayed(const Duration(milliseconds: 900));
    yield const [_a1f3, FoundRing(serial: '7C02', rssi: -78)];
    await Future<void>.delayed(const Duration(seconds: 10));
  }

  @override
  Future<void> connect(FoundRing ring) async {}

  @override
  Stream<double> importHistory() async* {
    yield .1;
    throw StateError('ring not connected');
  }
}
