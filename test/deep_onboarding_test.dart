import 'dart:async';

import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voltgen_ring/ring/ring_device.dart' show BluetoothOffException;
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
import 'package:voltgen_ring/theme/tokens.dart';

const _a1f3 = FoundRing(serial: 'A1F3', rssi: -48, battery: 78);
const _ring7c02 = FoundRing(serial: '7C02', rssi: -78);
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

/// Auth whose every call can be counted, held back or made to fail.
class _Auth implements AuthService {
  _Auth({this.account = _newUser});
  Account account;
  Object? failSend;
  Object? failSignIn;
  Completer<void>? hold;
  final sent = <String>[];
  final verified = <String>[];
  int social = 0;

  Future<void> _gate(Object? fail) async {
    await (hold?.future ??
        Future<void>.delayed(const Duration(milliseconds: 10)));
    if (fail != null) throw fail;
  }

  Future<Account> _in() async {
    social++;
    await _gate(failSignIn);
    return account;
  }

  @override
  Future<Account> signInWithApple() => _in();
  @override
  Future<Account> signInWithGoogle() => _in();
  @override
  Future<Account> signInWithLine() => _in();

  @override
  Future<void> sendEmailCode(String email) {
    sent.add(email);
    return _gate(failSend);
  }

  @override
  Future<void> sendSmsCode(String phone) {
    sent.add(phone);
    return _gate(failSend);
  }

  Future<Account> _verify(String code) async {
    verified.add(code);
    await _gate(failSignIn);
    return account;
  }

  @override
  Future<Account> verifyEmailCode(String email, String code) => _verify(code);
  @override
  Future<Account> verifySmsCode(String phone, String code) => _verify(code);
}

class _Rings implements RingSetup {
  _Rings({this.scanner});
  Stream<List<FoundRing>> Function()? scanner;
  Completer<bool>? bluetooth;
  Object? failBluetooth;
  Object? failConnect;
  int connects = 0;
  int imports = 0;

  @override
  Future<bool> requestBluetooth() async {
    if (failBluetooth != null) throw failBluetooth!;
    return bluetooth?.future ?? true;
  }

  @override
  Stream<List<FoundRing>> scan() =>
      scanner?.call() ??
      Stream.fromFuture(
        Future.delayed(
          const Duration(milliseconds: 100),
          () => const [_a1f3, _ring7c02],
        ),
      );

  @override
  Future<void> connect(FoundRing ring) async {
    connects++;
    await Future<void>.delayed(const Duration(milliseconds: 50));
    if (failConnect != null) throw failConnect!;
  }

  @override
  Stream<double> importHistory() async* {
    imports++;
    await Future<void>.delayed(const Duration(milliseconds: 20));
    yield 1;
  }
}

int done = 0;
SetupResult? lastResult;

SetupFlow _flow({AuthService? auth, RingSetup? rings, bool ios = true}) =>
    SetupFlow(
      auth: auth ?? _Auth(),
      rings: rings ?? _Rings(),
      isIOS: ios,
      onDone: (_, r) {
        done++;
        lastResult = r;
      },
    );

Future<void> _show(
  WidgetTester t,
  Widget page, {
  Size? size,
  double scale = 1,
  double keyboard = 0,
}) async {
  t.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
  if (size != null) {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
  }
  if (keyboard > 0) t.view.viewInsets = FakeViewPadding(bottom: keyboard);
  t.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  await t.pumpWidget(MaterialApp(theme: buildTheme(), home: page));
  await t.pump();
}

Pill _pill(WidgetTester t, String label) =>
    t.widget<Pill>(find.widgetWithText(Pill, label));

Future<void> _back(WidgetTester t) async {
  await t.binding.handlePopRoute();
  await t.pumpAndSettle();
}

void main() {
  setUp(() {
    done = 0;
    lastResult = null;
  });

  group('phone number', () {
    test('formats people really type', () {
      String? p(String s) => parseContact(ContactKind.phone, s);
      expect(p('090-1234-5678'), '09012345678');
      expect(p('090 1234 5678'), '09012345678');
      expect(p('+81 90-1234-5678'), '09012345678');
      expect(p('+819012345678'), '09012345678');
      expect(p('+81 090 1234 5678'), '09012345678');
      expect(p('０９０１２３４５６７８'), '09012345678');
      expect(p('０９０－１２３４－５６７８'), '09012345678');
      // The field shows +81 in front, so the leading 0 is often left out.
      expect(p('90 1234 5678'), '09012345678');
      expect(p('0901234567'), isNull);
      expect(p('090123456789'), isNull);
      expect(p('03-1234-5678'), isNull);
      expect(p('0120-123-456'), isNull);
      expect(p(''), isNull);
      expect(p('81'), isNull);
    });

    for (final typed in ['090-1234-5678', '+81 90-1234-5678', '０９０１２３４５６７８']) {
      testWidgets('typing $typed sends to 09012345678', (t) async {
        final auth = _Auth();
        await _show(
          t,
          ContactScreen(
            flow: _flow(auth: auth),
            kind: ContactKind.phone,
          ),
        );
        await t.enterText(find.byType(TextField), typed);
        await t.pump();
        expect(_pill(t, 'SMS でコードを送る').onPressed, isNotNull);
        await t.tap(find.text('SMS でコードを送る'));
        await t.pumpAndSettle();
        expect(auth.sent, ['09012345678']);
        expect(find.textContaining('090-****-5678'), findsOneWidget);
      });
    }

    testWidgets('letters are not accepted, a short number shows the hint', (
      t,
    ) async {
      await _show(t, ContactScreen(flow: _flow(), kind: ContactKind.phone));
      await t.enterText(find.byType(TextField), 'abc090x1234');
      await t.pump();
      expect(
        t.widget<TextField>(find.byType(TextField)).controller!.text,
        '0901234',
      );
      expect(_pill(t, 'SMS でコードを送る').onPressed, isNull);
      FocusManager.instance.primaryFocus?.unfocus();
      await t.pump();
      expect(find.text('070・080・090 から始まる 11 桁をご確認ください'), findsOneWidget);
    });
  });

  group('email', () {
    test('edge cases', () {
      String? e(String s) => parseContact(ContactKind.email, s);
      expect(e('  a@b.jp\n'), 'a@b.jp');
      expect(e('Taro.Yamada@Example.COM'), 'Taro.Yamada@Example.COM');
      expect(e('a＠b.jp'), 'a@b.jp');
      expect(e('ａｂｃ＠ｅｘａｍｐｌｅ．ｊｐ'), 'abc@example.jp');
      expect(e('a b@c.jp'), isNull);
      expect(e('a@b'), isNull);
      expect(e('a@@b.jp'), isNull);
      expect(e('@b.jp'), isNull);
      expect(e('a@b.'), isNull);
      expect(e(''), isNull);
    });

    testWidgets('the field outline follows the focus', (t) async {
      await _show(t, ContactScreen(flow: _flow(), kind: ContactKind.email));
      await t.pump();
      Color border() =>
          ((t
                              .widget<Container>(
                                find
                                    .ancestor(
                                      of: find.byType(TextField),
                                      matching: find.byType(Container),
                                    )
                                    .first,
                              )
                              .decoration!
                          as BoxDecoration)
                      .border!
                  as Border)
              .top
              .color;
      expect(border(), Tk.ink);
    });
  });

  group('send code', () {
    testWidgets('a network error shows a message and frees the button', (
      t,
    ) async {
      final auth = _Auth()..failSend = StateError('offline');
      await _show(
        t,
        ContactScreen(
          flow: _flow(auth: auth),
          kind: ContactKind.email,
        ),
      );
      await t.enterText(find.byType(TextField), 'a@b.jp');
      await t.pump();
      await t.tap(find.text('確認コードを送る'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.byType(CodeScreen), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('送信できませんでした。もう一度お試しください'), findsOneWidget);
      expect(_pill(t, '確認コードを送る').busy, isFalse);

      auth.failSend = null;
      await t.tap(find.text('確認コードを送る'));
      await t.pumpAndSettle();
      expect(find.byType(CodeScreen), findsOneWidget);
      expect(auth.sent.length, 2);
    });

    testWidgets('button and keyboard action together send once', (t) async {
      final auth = _Auth()..hold = Completer<void>();
      await _show(
        t,
        ContactScreen(
          flow: _flow(auth: auth),
          kind: ContactKind.email,
        ),
      );
      await t.enterText(find.byType(TextField), 'a@b.jp');
      await t.pump();
      await t.tap(find.text('確認コードを送る'));
      await t.pump();
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pump();
      await t.tap(find.byType(Pill), warnIfMissed: false);
      await t.pump();
      auth.hold!.complete();
      await t.pumpAndSettle();
      expect(auth.sent, ['a@b.jp']);
      expect(find.byType(CodeScreen), findsOneWidget);
      await _back(t);
      expect(find.byType(CodeScreen), findsNothing);
      expect(find.byType(ContactScreen), findsOneWidget);
    });

    testWidgets('leaving while the code is being sent does nothing later', (
      t,
    ) async {
      final auth = _Auth()..hold = Completer<void>();
      final flow = _flow(auth: auth);
      await _show(t, WelcomeScreen(flow: flow));
      await t.tap(find.text('はじめる'));
      await t.pumpAndSettle();
      await t.tap(find.text('電話番号で続ける'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), '09012345678');
      await t.pump();
      await t.tap(find.text('SMS でコードを送る'));
      await t.pump();
      await t.tap(find.text('キャンセル'));
      await t.pump(const Duration(milliseconds: 100));
      auth.hold!.complete();
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.byType(WelcomeScreen), findsOneWidget);
      expect(find.byType(CodeScreen), findsNothing);
    });
  });

  group('code', () {
    Future<_Auth> open(
      WidgetTester t, {
      ContactKind kind = ContactKind.email,
      _Auth? auth,
    }) async {
      auth ??= _Auth();
      await _show(
        t,
        CodeScreen(
          flow: _flow(auth: auth),
          kind: kind,
          target: kind == ContactKind.email ? 'a@b.jp' : '09012345678',
        ),
      );
      return auth;
    }

    String text(WidgetTester t) => t
        .widget<TextField>(find.byKey(const Key('code-field')))
        .controller!
        .text;

    testWidgets('pasted and odd input', (t) async {
      await open(t);
      final f = find.byKey(const Key('code-field'));
      await t.enterText(f, '123 456');
      expect(text(t), '123456');
      await t.pump();
      expect(_pill(t, '確認して続ける').onPressed, isNotNull);
      await t.enterText(f, '12345678');
      expect(text(t), '123456');
      await t.enterText(f, 'abc-12');
      expect(text(t), '12');
      await t.pump();
      expect(_pill(t, '確認して続ける').onPressed, isNull);
      await t.enterText(f, 'コード: 987654 です');
      expect(text(t), '987654');
      await t.enterText(f, '１２３４５６');
      expect(text(t), '123456');
      await t.pump();
      expect(_pill(t, '確認して続ける').onPressed, isNotNull);
    });

    testWidgets('resend waits 45 s, sends once and starts the wait again', (
      t,
    ) async {
      final auth = await open(t, kind: ContactKind.phone);
      await t.pump(const Duration(seconds: 44));
      expect(find.text('コードを再送する（0:01）'), findsOneWidget);
      await t.tap(find.textContaining('コードを再送する'));
      await t.pump();
      expect(auth.sent, isEmpty);
      await t.pump(const Duration(seconds: 1));
      await t.tap(find.text('コードを再送する'));
      await t.tap(find.text('コードを再送する'), warnIfMissed: false);
      await t.pump();
      await t.tap(find.textContaining('コードを再送する'), warnIfMissed: false);
      await t.pump(const Duration(milliseconds: 50));
      expect(auth.sent, ['09012345678']);
      expect(find.text('コードを再送する（0:45）'), findsOneWidget);
      // Nothing left ticking once the wait is over.
      await t.pump(const Duration(seconds: 46));
      expect(find.text('コードを再送する'), findsOneWidget);
    });

    testWidgets('resend failing says so', (t) async {
      final auth = await open(t);
      auth.failSend = StateError('offline');
      await t.pump(const Duration(seconds: 45));
      await t.tap(find.text('コードを再送する'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.text('送信できませんでした。もう一度お試しください'), findsOneWidget);
      expect(find.text('コードを再送する'), findsOneWidget);
    });

    testWidgets('a network error on verify is not called a wrong code', (
      t,
    ) async {
      final auth = await open(t);
      auth.failSignIn = TimeoutException('slow');
      await t.enterText(find.byKey(const Key('code-field')), '123456');
      await t.pump();
      await t.tap(find.text('確認して続ける'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('確認できませんでした。もう一度お試しください'), findsOneWidget);
      expect(find.textContaining('コードが違います'), findsNothing);
      // The code stays, so one tap tries again.
      expect(text(t), '123456');
      auth.failSignIn = null;
      await t.tap(find.text('確認して続ける'));
      await t.pumpAndSettle();
      expect(find.byType(GenderScreen), findsOneWidget);
    });

    testWidgets('double tap verifies once', (t) async {
      final auth = await open(t);
      await t.enterText(find.byKey(const Key('code-field')), '123456');
      await t.pump();
      await t.tap(find.text('確認して続ける'));
      await t.tap(find.text('確認して続ける'));
      await t.pump();
      await t.tap(find.byType(Pill), warnIfMissed: false);
      await t.pumpAndSettle();
      expect(auth.verified, ['123456']);
      expect(find.byType(GenderScreen), findsOneWidget);
    });

    testWidgets('changing the address mid-check, then the timer is gone', (
      t,
    ) async {
      final auth = _Auth()..hold = Completer<void>();
      final flow = _flow(auth: auth);
      await _show(t, ContactScreen(flow: flow, kind: ContactKind.email));
      await t.enterText(find.byType(TextField), 'a@b.jp');
      await t.pump();
      await t.tap(find.text('確認コードを送る'));
      await t.pump();
      auth.hold!.complete();
      await t.pumpAndSettle();
      auth.hold = Completer<void>();
      await t.enterText(find.byKey(const Key('code-field')), '123456');
      await t.pump();
      await t.tap(find.text('確認して続ける'));
      await t.pump();
      await t.tap(find.text('メールアドレスを変更する'));
      await t.pumpAndSettle();
      auth.hold!.complete();
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.byType(ContactScreen), findsOneWidget);
      expect(find.byType(GenderScreen), findsNothing);
      // The address is still there to edit.
      expect(find.text('a@b.jp'), findsOneWidget);
    });
  });

  group('social sign-in', () {
    for (final ios in [true, false]) {
      testWidgets('${ios ? 'Apple' : 'Google'}: error, then retry', (t) async {
        final auth = _Auth()..failSignIn = StateError('cancelled');
        await _show(
          t,
          LoginScreen(
            flow: _flow(auth: auth, ios: ios),
          ),
        );
        final label = ios ? 'Apple で続ける' : 'Google で続ける';
        await t.tap(find.text(label));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(find.text('ログインできませんでした。もう一度お試しください'), findsOneWidget);
        expect(_pill(t, 'メールアドレスで続ける').onPressed, isNotNull);
        auth.failSignIn = null;
        await t.tap(find.text(label));
        await t.pumpAndSettle();
        expect(find.byType(GenderScreen), findsOneWidget);
        expect(auth.social, 2);
      });
    }

    testWidgets('only one request while one is running', (t) async {
      final auth = _Auth()..hold = Completer<void>();
      await _show(t, LoginScreen(flow: _flow(auth: auth)));
      await t.tap(find.text('LINE で続ける'));
      await t.tap(find.text('LINE で続ける'));
      await t.pump();
      await t.tap(find.byType(Pill).at(1));
      await t.tap(find.text('Apple で続ける'));
      await t.tap(find.text('メールアドレスで続ける'));
      await t.pump();
      expect(auth.social, 1);
      expect(find.byType(ContactScreen), findsNothing);
      auth.hold!.complete();
      await t.pumpAndSettle();
      expect(find.byType(GenderScreen), findsOneWidget);
    });

    testWidgets('going back while signing in drops the result', (t) async {
      final auth = _Auth()..hold = Completer<void>();
      await _show(t, WelcomeScreen(flow: _flow(auth: auth)));
      await t.tap(find.text('はじめる'));
      await t.pumpAndSettle();
      await t.tap(find.text('LINE で続ける'));
      await t.pump();
      await t.tap(find.bySemanticsLabel('戻る'));
      await t.pumpAndSettle();
      auth.hold!.complete();
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.byType(WelcomeScreen), findsOneWidget);
    });
  });

  testWidgets('ようこそ has one way in', (t) async {
    await _show(t, WelcomeScreen(flow: _flow()));
    expect(find.text('はじめる'), findsOneWidget);
    expect(find.text('ログインして記録を引き継ぐ'), findsNothing);
  });

  group('double taps open one page', () {
    testWidgets('はじめる', (t) async {
      await _show(t, WelcomeScreen(flow: _flow()));
      await t.tap(find.text('はじめる'));
      await t.tap(find.text('はじめる'));
      await t.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      await _back(t);
      expect(find.byType(LoginScreen), findsNothing);
    });

    testWidgets('メール and 電話 together', (t) async {
      await _show(t, LoginScreen(flow: _flow()));
      await t.tap(find.text('メールアドレスで続ける'));
      await t.tap(find.text('電話番号で続ける'));
      await t.pumpAndSettle();
      expect(find.text('メールアドレスを\n入力してください'), findsOneWidget);
      await _back(t);
      expect(find.byType(ContactScreen), findsNothing);
    });

    testWidgets('性別', (t) async {
      final flow = _flow();
      await _show(t, GenderScreen(flow: flow));
      await t.tap(find.text('女性'));
      await t.tap(find.text('男性'));
      await t.pumpAndSettle();
      expect(flow.gender, Gender.female);
      await _back(t);
      expect(find.byType(BluetoothScreen), findsNothing);
      expect(find.byType(GenderScreen), findsOneWidget);
    });

    testWidgets('ホームへ', (t) async {
      // Like main.dart: the app shell replaces the setup.
      final flow =
          SetupFlow(
              auth: _Auth(),
              rings: _Rings(),
              onDone: (context, _) {
                done++;
                Navigator.of(context).pushAndRemoveUntil(
                  fadeRoute<void>(const Text('home')),
                  (_) => false,
                );
              },
            )
            ..account = _newUser
            ..gender = Gender.female;
      await _show(t, DoneScreen(flow: flow));
      await t.tap(find.text('ホームへ'));
      await t.tap(find.text('ホームへ'));
      await t.pumpAndSettle();
      expect(done, 1);
      expect(find.text('home'), findsOneWidget);
    });

    testWidgets('この名前にする and あとで', (t) async {
      final flow = _flow()..ring = _a1f3;
      await _show(t, NameScreen(flow: flow));
      await t.enterText(find.byType(TextField), 'ルナ');
      await t.pump();
      await t.tap(find.text('この名前にする'));
      await t.tap(find.text('あとで'));
      await t.pumpAndSettle();
      expect(flow.ringName, 'ルナ');
      await _back(t);
      expect(find.byType(NameScreen), findsOneWidget);
      expect(find.byType(ConsentScreen), findsNothing);
    });
  });

  group('bluetooth', () {
    testWidgets('あとで while the OS dialog is open does not open the search', (
      t,
    ) async {
      final rings = _Rings()..bluetooth = Completer<bool>();
      final flow = _flow(rings: rings)..account = _newUser;
      await _show(t, BluetoothScreen(flow: flow));
      await t.tap(find.text('許可する'));
      await t.pump();
      await t.tap(find.text('あとで'));
      await t.pumpAndSettle();
      expect(find.byType(ConsentScreen), findsOneWidget);
      rings.bluetooth!.complete(true);
      await t.pumpAndSettle();
      expect(find.byType(SearchScreen), findsNothing);
      expect(find.byType(ConsentScreen), findsOneWidget);
    });

    testWidgets('a failing permission request ends the spinner', (t) async {
      final rings = _Rings()..failBluetooth = StateError('no adapter');
      await _show(t, BluetoothScreen(flow: _flow(rings: rings)));
      await t.tap(find.text('許可する'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('スマホの設定で Bluetooth を許可してください'), findsOneWidget);
      rings.failBluetooth = null;
      await t.tap(find.text('許可する'));
      await t.pumpAndSettle();
      expect(find.byType(SelectScreen), findsOneWidget);
    });

    testWidgets('declined, then allowed, clears the hint', (t) async {
      final rings = _Rings()..bluetooth = (Completer<bool>()..complete(false));
      await _show(t, BluetoothScreen(flow: _flow(rings: rings)));
      await t.tap(find.text('許可する'));
      await t.pumpAndSettle();
      expect(find.text('スマホの設定で Bluetooth を許可してください'), findsOneWidget);
      rings.bluetooth = null;
      await t.tap(find.text('許可する'));
      await t.pumpAndSettle();
      await t.pump(const Duration(seconds: 3));
      await t.pumpAndSettle();
      expect(find.byType(SelectScreen), findsOneWidget);
      await _back(t);
      expect(find.byType(BluetoothScreen), findsOneWidget);
      expect(find.text('スマホの設定で Bluetooth を許可してください'), findsNothing);
    });
  });

  group('search', () {
    testWidgets('a ring seen just before the timeout is still offered', (
      t,
    ) async {
      // Like the real scan: stays open after the ring answered.
      final scan = StreamController<List<FoundRing>>();
      addTearDown(scan.close);
      final rings = _Rings(scanner: () => scan.stream);
      await _show(t, SearchScreen(flow: _flow(rings: rings)));
      await t.pump(const Duration(milliseconds: 19000));
      scan.add(const [_a1f3]);
      await t.pump(const Duration(milliseconds: 100));
      await t.pump(const Duration(milliseconds: 1000));
      await t.pumpAndSettle();
      expect(find.text('リングが\n見つかりません'), findsNothing);
      await t.pump(const Duration(seconds: 2));
      await t.pumpAndSettle();
      expect(find.byType(SelectScreen), findsOneWidget);
      expect(find.text('A1F3'), findsOneWidget);
    });

    testWidgets('a scan that breaks offers a retry, and the retry scans', (
      t,
    ) async {
      var scans = 0;
      final rings = _Rings(
        scanner: () {
          scans++;
          return scans == 1
              ? Stream.error(StateError('bluetooth off'))
              : Stream.value(const [_ring7c02]);
        },
      );
      final flow = _flow(rings: rings);
      await _show(t, SearchScreen(flow: flow));
      await t.pump(const Duration(seconds: 20));
      await t.pump();
      expect(t.takeException(), isNull);
      expect(find.text('リングが\n見つかりません'), findsOneWidget);
      await t.tap(find.text('もう一度探す'));
      await t.pump();
      expect(find.text('リングを\n探しています'), findsOneWidget);
      await t.pump(const Duration(seconds: 2));
      await t.pumpAndSettle();
      expect(scans, 2);
      expect(find.byType(SelectScreen), findsOneWidget);
    });

    testWidgets('Bluetooth off says so at once, and the retry scans', (
      t,
    ) async {
      var scans = 0;
      final rings = _Rings(
        scanner: () {
          scans++;
          return scans == 1
              ? Stream.error(const BluetoothOffException())
              : Stream.value(const [_ring7c02]);
        },
      );
      await _show(t, SearchScreen(flow: _flow(rings: rings)));
      await t.pump();
      expect(find.text('Bluetooth が\nオフです'), findsOneWidget);
      expect(find.text('もう一度探す'), findsOneWidget);
      await t.pump(const Duration(seconds: 25));
      expect(find.text('Bluetooth が\nオフです'), findsOneWidget);
      await t.tap(find.text('もう一度探す'));
      await t.pump();
      expect(find.text('リングを\n探しています'), findsOneWidget);
      await t.pump(const Duration(seconds: 2));
      await t.pumpAndSettle();
      expect(scans, 2);
      expect(find.byType(SelectScreen), findsOneWidget);
    });

    testWidgets('an empty scan that ends, twice, then あとで', (t) async {
      final rings = _Rings(scanner: () => Stream.value(const []));
      final flow = _flow(rings: rings)
        ..account = _newUser
        ..gender = Gender.male;
      await _show(t, SearchScreen(flow: flow));
      await t.pump(const Duration(seconds: 20));
      await t.pump();
      await t.tap(find.text('もう一度探す'));
      await t.pump(const Duration(seconds: 20));
      await t.pump();
      expect(find.text('リングが\n見つかりません'), findsOneWidget);
      await t.tap(find.text('あとで'));
      await t.pumpAndSettle();
      expect(find.byType(ConsentScreen), findsOneWidget);
      expect(flow.ring, isNull);
    });

    testWidgets('leaving during the scan leaves nothing running', (t) async {
      final scan = StreamController<List<FoundRing>>();
      addTearDown(scan.close);
      final flow = _flow(rings: _Rings(scanner: () => scan.stream));
      await _show(t, BluetoothScreen(flow: flow));
      await t.tap(find.text('許可する'));
      await t.pumpAndSettle();
      expect(find.byType(SearchScreen), findsOneWidget);
      await t.pump(const Duration(milliseconds: 150));
      await _back(t);
      expect(find.byType(BluetoothScreen), findsOneWidget);
      scan.add(const [_a1f3]);
      await t.pump(const Duration(seconds: 30));
      expect(t.takeException(), isNull);
      expect(find.byType(SelectScreen), findsNothing);
    });

    testWidgets('removing the page mid-scan throws nothing', (t) async {
      await _show(t, SearchScreen(flow: _flow()));
      await t.pump(const Duration(milliseconds: 150));
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 30));
      expect(t.takeException(), isNull);
    });
  });

  group('select', () {
    testWidgets('connect fails, message, then works', (t) async {
      final rings = _Rings()..failConnect = TimeoutException('no link');
      final flow = _flow(rings: rings);
      await _show(t, SelectScreen(flow: flow, rings: const [_a1f3, _ring7c02]));
      await t.tap(find.text('A1F3'));
      await t.pump();
      // The other row is locked while one connects.
      await t.tap(find.text('7C02'));
      await t.pumpAndSettle();
      expect(rings.connects, 1);
      expect(find.text('つながりませんでした。もう一度お試しください'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      rings.failConnect = null;
      await t.tap(find.text('7C02'));
      await t.pump();
      expect(find.text('つながりませんでした。もう一度お試しください'), findsNothing);
      await t.pumpAndSettle();
      expect(find.byType(NameScreen), findsOneWidget);
      expect(flow.ring!.serial, '7C02');
    });

    testWidgets('back from 名前: no spinner, another ring can be chosen', (
      t,
    ) async {
      final rings = _Rings();
      final flow = _flow(rings: rings);
      await _show(t, SelectScreen(flow: flow, rings: const [_a1f3, _ring7c02]));
      await t.tap(find.text('A1F3'));
      await t.pumpAndSettle();
      expect(find.byType(NameScreen), findsOneWidget);
      await t.binding.handlePopRoute();
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.byType(SelectScreen), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      await t.tap(find.text('7C02'));
      await t.pumpAndSettle();
      expect(rings.connects, 2);
      expect(flow.ring!.serial, '7C02');
      expect(find.byType(NameScreen), findsOneWidget);
    });

    testWidgets('leaving while connecting throws nothing', (t) async {
      await _show(t, SelectScreen(flow: _flow(), rings: const [_a1f3]));
      await t.tap(find.text('A1F3'));
      await t.pump();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));
      expect(t.takeException(), isNull);
    });
  });

  group('name', () {
    Future<SetupFlow> open(WidgetTester t) async {
      final flow = _flow()
        ..account = _newUser
        ..gender = Gender.female
        ..ring = _a1f3;
      await _show(t, NameScreen(flow: flow));
      return flow;
    }

    testWidgets('emoji count as one character each', (t) async {
      final flow = await open(t);
      await t.enterText(find.byType(TextField), '👨‍👩‍👧🌙ルナ');
      await t.pump();
      expect(find.text('4 / 10'), findsOneWidget);
      await t.tap(find.text('この名前にする'));
      await t.pumpAndSettle();
      expect(flow.ringName, '👨‍👩‍👧🌙ルナ');
    });

    testWidgets('more than 10 characters are cut at 10', (t) async {
      final flow = await open(t);
      await t.enterText(find.byType(TextField), 'あいうえおかきくけこさしす');
      await t.pump();
      expect(find.text('10 / 10'), findsOneWidget);
      await t.tap(find.text('この名前にする'));
      await t.pumpAndSettle();
      expect(flow.ringName, 'あいうえおかきくけこ');
    });

    testWidgets('only spaces is no name', (t) async {
      await open(t);
      await t.enterText(find.byType(TextField), ' 　 ');
      await t.pump();
      expect(_pill(t, 'この名前にする').onPressed, isNull);
    });

    testWidgets('spaces around a name are dropped', (t) async {
      final flow = await open(t);
      await t.enterText(find.byType(TextField), '　ルナ ');
      await t.pump();
      await t.tap(find.text('この名前にする'));
      await t.pumpAndSettle();
      expect(flow.ringName, 'ルナ');
      expect(find.text('ルナとつながりました'), findsNothing);
      await t.tap(find.text('健康データの保存と分析に同意する'));
      await t.pump();
      await t.tap(find.text('同意して保存をはじめる'));
      await t.pumpAndSettle();
      expect(find.text('ルナとつながりました'), findsOneWidget);
    });

    testWidgets('named, back, あとで: the name is gone again', (t) async {
      final flow = await open(t);
      await t.enterText(find.byType(TextField), 'ルナ');
      await t.pump();
      await t.tap(find.text('この名前にする'));
      await t.pumpAndSettle();
      await _back(t);
      expect(
        t.widget<TextField>(find.byType(TextField)).controller!.text,
        'ルナ',
      );
      await t.tap(find.text('あとで'));
      await t.pumpAndSettle();
      expect(flow.ringName, isNull);
      await t.tap(find.text('同意せずに進む'));
      await t.pumpAndSettle();
      expect(find.text('リングの準備が\nできました'), findsOneWidget);
      await t.tap(find.text('ホームへ'));
      expect(lastResult!.ringName, isNull);
      expect(lastResult!.ringSerial, 'A1F3');
      expect(lastResult!.healthConsent, isFalse);
    });
  });

  group('returning account', () {
    Future<SetupFlow> signIn(WidgetTester t, Account a, {_Rings? rings}) async {
      final flow = _flow(
        auth: _Auth(account: a),
        rings: rings,
      );
      await _show(t, LoginScreen(flow: flow));
      await t.tap(find.text('LINE で続ける'));
      await t.pumpAndSettle();
      return flow;
    }

    Future<void> toSelect(WidgetTester t) async {
      await t.tap(find.text('リングとつなぐ'));
      await t.pumpAndSettle();
      await t.tap(find.text('許可する'));
      await t.pumpAndSettle();
      await t.pump(const Duration(seconds: 3));
      await t.pumpAndSettle();
      expect(find.byType(SelectScreen), findsOneWidget);
    }

    testWidgets('same ring: name kept, import starts without asking again', (
      t,
    ) async {
      final rings = _Rings();
      final flow = await signIn(t, _returning, rings: rings);
      expect(find.byType(WelcomeBackScreen), findsOneWidget);
      expect(find.text('ルナ（A1F3）'), findsOneWidget);
      await toSelect(t);
      await t.tap(find.text('A1F3'));
      await t.pumpAndSettle();
      expect(find.byType(NameConfirmScreen), findsOneWidget);
      await t.tap(find.text('このまま使う'));
      await t.pumpAndSettle();
      expect(find.text('同意して保存をはじめる'), findsNothing);
      expect(rings.imports, 1);
      await t.tap(find.text('次へ'));
      await t.pumpAndSettle();
      await t.tap(find.text('ホームへ'));
      expect(lastResult!.ringName, 'ルナ');
      expect(lastResult!.gender, Gender.male);
      expect(lastResult!.healthConsent, isTrue);
      expect(flow.ring!.serial, 'A1F3');
    });

    testWidgets('same ring, 名前を変える, back and forth', (t) async {
      final flow = await signIn(t, _returning);
      await toSelect(t);
      await t.tap(find.text('A1F3'));
      await t.pumpAndSettle();
      await t.tap(find.text('名前を変える'));
      await t.pumpAndSettle();
      expect(find.byType(NameScreen), findsOneWidget);
      await t.enterText(find.byType(TextField), 'ソル');
      await t.pump();
      await _back(t);
      expect(find.byType(NameConfirmScreen), findsOneWidget);
      expect(find.text('このリングの名前は\n「ルナ」です'), findsOneWidget);
      await t.tap(find.text('名前を変える'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), 'ソル');
      await t.pump();
      await t.tap(find.text('この名前にする'));
      await t.pumpAndSettle();
      expect(flow.ringName, 'ソル');
      expect(find.text('ソルとつながりました'), findsOneWidget);
      await t.pumpAndSettle();
    });

    testWidgets('another ring asks for a name', (t) async {
      final flow = await signIn(t, _returning);
      await toSelect(t);
      await t.tap(find.text('7C02'));
      await t.pumpAndSettle();
      expect(find.byType(NameScreen), findsOneWidget);
      expect(find.byType(NameConfirmScreen), findsNothing);
      await t.tap(find.text('あとで'));
      await t.pumpAndSettle();
      expect(flow.ringName, isNull);
      expect(find.text('リングとつながりました'), findsOneWidget);
      await t.pumpAndSettle();
    });

    testWidgets('gender but no ring yet', (t) async {
      const a = Account(
        id: 'x',
        method: SignInMethod.line,
        returning: true,
        gender: Gender.female,
        recordDays: 0,
      );
      final flow = await signIn(t, a);
      expect(find.byType(WelcomeBackScreen), findsOneWidget);
      expect(find.text('—'), findsOneWidget);
      expect(find.text('女性'), findsOneWidget);
      expect(find.text('未同意'), findsOneWidget);
      await toSelect(t);
      await t.tap(find.text('A1F3'));
      await t.pumpAndSettle();
      expect(find.byType(NameScreen), findsOneWidget);
      await t.tap(find.text('あとで'));
      await t.pumpAndSettle();
      expect(find.text('同意して保存をはじめる'), findsOneWidget);
      expect(flow.consent, isFalse);
    });

    testWidgets('returning without gender is asked for it', (t) async {
      const a = Account(id: 'x', method: SignInMethod.line, returning: true);
      await signIn(t, a);
      expect(find.byType(GenderScreen), findsOneWidget);
    });

    testWidgets('already agreed, ring postponed: not asked again', (t) async {
      await signIn(t, _returning);
      await t.tap(find.text('リングとつなぐ'));
      await t.pumpAndSettle();
      await t.tap(find.text('あとで'));
      await t.pumpAndSettle();
      expect(find.byType(DoneScreen), findsOneWidget);
      expect(find.text('設定が\nできました'), findsOneWidget);
      await t.tap(find.text('ホームへ'));
      expect(lastResult!.healthConsent, isTrue);
      expect(lastResult!.ringSerial, isNull);
      expect(lastResult!.ringName, isNull);
    });
  });

  group('consent', () {
    testWidgets('no ring: agreeing goes on without an import', (t) async {
      final rings = _Rings();
      final flow = _flow(rings: rings)
        ..account = _newUser
        ..gender = Gender.female;
      await _show(t, ConsentScreen(flow: flow));
      expect(_pill(t, '同意して保存をはじめる').onPressed, isNull);
      await t.tap(find.text('健康データの保存と分析に同意する'));
      await t.pump();
      await t.tap(find.text('同意して保存をはじめる'));
      await t.pumpAndSettle();
      expect(find.byType(DoneScreen), findsOneWidget);
      expect(rings.imports, 0);
      expect(flow.consent, isTrue);
    });

    testWidgets('back during the import and forward again', (t) async {
      final rings = _Rings();
      final flow = _flow(rings: rings)
        ..account = _newUser
        ..gender = Gender.female
        ..ring = _a1f3;
      await _show(t, NameScreen(flow: flow));
      await t.tap(find.text('あとで'));
      await t.pumpAndSettle();
      await t.tap(find.text('健康データの保存と分析に同意する'));
      await t.pump();
      await t.tap(find.text('同意して保存をはじめる'));
      await t.pump();
      await _back(t);
      expect(find.byType(NameScreen), findsOneWidget);
      await t.pump(const Duration(seconds: 1));
      expect(t.takeException(), isNull);
      await t.tap(find.text('あとで'));
      await t.pumpAndSettle();
      expect(find.text('記録を\n同期しました'), findsOneWidget);
      await t.tap(find.text('次へ'));
      await t.pumpAndSettle();
      expect(find.byType(DoneScreen), findsOneWidget);
      await _back(t);
      await t.tap(find.text('次へ'));
      await t.pumpAndSettle();
      expect(find.byType(DoneScreen), findsOneWidget);
    });

    testWidgets('removing the page mid-import throws nothing', (t) async {
      final flow = _flow()
        ..ring = _a1f3
        ..consent = true;
      await _show(t, ConsentScreen(flow: flow));
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));
      expect(t.takeException(), isNull);
    });
  });

  group('small phone, large text', () {
    const se = Size(320, 568);
    SetupFlow full() => _flow()
      ..account = _returning
      ..gender = Gender.male
      ..ring = _a1f3
      ..ringName = 'あいうえおかきくけこ';

    final pages = <String, Widget Function(SetupFlow)>{
      'welcome': (f) => WelcomeScreen(flow: f),
      'login': (f) => LoginScreen(flow: f),
      'login android': (f) => LoginScreen(
        flow: SetupFlow(
          auth: f.auth,
          rings: f.rings,
          onDone: f.onDone,
          isIOS: false,
        ),
      ),
      'email': (f) => ContactScreen(flow: f, kind: ContactKind.email),
      'phone': (f) => ContactScreen(flow: f, kind: ContactKind.phone),
      'code email': (f) => CodeScreen(
        flow: f,
        kind: ContactKind.email,
        target: 'taro.yamada.long.address@example.co.jp',
      ),
      'code phone': (f) =>
          CodeScreen(flow: f, kind: ContactKind.phone, target: '09012345678'),
      'welcome back': (f) => WelcomeBackScreen(flow: f),
      'gender': (f) => GenderScreen(flow: f),
      'bluetooth': (f) => BluetoothScreen(flow: f),
      'select': (f) => SelectScreen(flow: f, rings: const [_a1f3, _ring7c02]),
      'name': (f) => NameScreen(flow: f),
      'name confirm': (f) => NameConfirmScreen(flow: f, name: 'あいうえおかきくけこ'),
      'consent ask': (f) => ConsentScreen(flow: f..consent = false),
      'consent import': (f) => ConsentScreen(flow: f..consent = true),
      'done': (f) => DoneScreen(flow: f),
      'done no ring': (f) => DoneScreen(flow: f..ring = null),
    };

    for (final scale in [1.0, 1.3, 1.6]) {
      for (final e in pages.entries) {
        testWidgets('${e.key} fits 320x568 at text scale $scale', (t) async {
          await _show(t, e.value(full()), size: se, scale: scale);
          await t.pump(const Duration(milliseconds: 500));
          expect(t.takeException(), isNull);
          await t.pumpWidget(const SizedBox());
          await t.pump(const Duration(seconds: 1));
        });
      }

      testWidgets('search (both states) fits 320x568 at $scale', (t) async {
        final rings = _Rings(scanner: () => const Stream.empty());
        await _show(
          t,
          SearchScreen(flow: _flow(rings: rings)),
          size: se,
          scale: scale,
        );
        expect(t.takeException(), isNull);
        await t.pump(const Duration(seconds: 20));
        await t.pump();
        expect(find.text('もう一度探す'), findsOneWidget);
        expect(t.takeException(), isNull);
      });

      for (final kind in ContactKind.values) {
        testWidgets('keyboard up: ${kind.name} entry and code at $scale', (
          t,
        ) async {
          final flow = _flow();
          await _show(
            t,
            ContactScreen(flow: flow, kind: kind),
            size: se,
            scale: scale,
            keyboard: 260,
          );
          expect(t.takeException(), isNull);
          await t.enterText(
            find.byType(TextField),
            kind == ContactKind.email ? 'a@b.jp' : '09012345678',
          );
          await t.pump();
          // The button stays above the keyboard and can be tapped.
          final send = find.byType(Pill);
          expect(t.getRect(send).bottom, lessThanOrEqualTo(568 - 260));
          await t.tap(send);
          await t.pumpAndSettle();
          expect(t.takeException(), isNull);
          expect(find.byType(CodeScreen), findsOneWidget);
          expect(
            t.getRect(find.widgetWithText(Pill, '確認して続ける')).bottom,
            lessThanOrEqualTo(568 - 260),
          );
          await t.pumpWidget(const SizedBox());
        });
      }

      testWidgets('keyboard up: name at $scale', (t) async {
        await _show(
          t,
          NameScreen(flow: full()),
          size: se,
          scale: scale,
          keyboard: 260,
        );
        expect(t.takeException(), isNull);
        expect(
          t.getRect(find.widgetWithText(Pill, 'この名前にする')).bottom,
          lessThanOrEqualTo(568 - 260),
        );
      });
    }

    testWidgets('consent shows the whole list of items on a small phone', (
      t,
    ) async {
      await _show(t, ConsentScreen(flow: _flow()), size: se);
      final p = t.renderObject<RenderParagraph>(find.text('心拍・血中酸素・HRV・睡眠・歩数'));
      expect(p.didExceedMaxLines, isFalse);
    });
  });

  testWidgets('whole flow by phone with a step back at every stage', (t) async {
    final auth = _Auth();
    final rings = _Rings();
    final flow = _flow(auth: auth, rings: rings, ios: false);
    await _show(t, flow.start());
    await t.tap(find.text('はじめる'));
    await t.pumpAndSettle();
    expect(find.text('Google で続ける'), findsOneWidget);
    await _back(t);
    expect(find.byType(WelcomeScreen), findsOneWidget);
    await t.tap(find.text('はじめる'));
    await t.pumpAndSettle();
    await t.tap(find.text('電話番号で続ける'));
    await t.pumpAndSettle();
    await t.tap(find.bySemanticsLabel('戻る'));
    await t.pumpAndSettle();
    await t.tap(find.text('メールアドレスで続ける'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'a@b.jp');
    await t.pump();
    await t.tap(find.text('確認コードを送る'));
    await t.pumpAndSettle();
    await t.tap(find.text('メールアドレスを変更する'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'c@d.jp');
    await t.pump();
    await t.tap(find.text('確認コードを送る'));
    await t.pumpAndSettle();
    expect(find.textContaining('c@d.jp'), findsOneWidget);
    expect(find.textContaining('a@b.jp'), findsNothing);
    await t.enterText(find.byKey(const Key('code-field')), '123456');
    await t.pump();
    await t.tap(find.text('確認して続ける'));
    await t.pumpAndSettle();
    expect(auth.sent, ['a@b.jp', 'c@d.jp']);
    expect(find.byType(GenderScreen), findsOneWidget);
    // Login pages are gone: nothing to go back to.
    expect(Navigator.of(t.element(find.byType(GenderScreen))).canPop(), false);

    await t.tap(find.text('女性'));
    await t.pumpAndSettle();
    await _back(t);
    await t.tap(find.text('男性'));
    await t.pumpAndSettle();
    expect(flow.gender, Gender.male);
    await t.tap(find.text('許可する'));
    await t.pumpAndSettle();
    await t.pump(const Duration(seconds: 3));
    await t.pumpAndSettle();
    expect(find.byType(SelectScreen), findsOneWidget);
    await _back(t);
    expect(find.byType(BluetoothScreen), findsOneWidget);
    await t.tap(find.text('許可する'));
    await t.pumpAndSettle();
    await t.pump(const Duration(seconds: 3));
    await t.pumpAndSettle();
    await t.tap(find.text('A1F3'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'ルナ');
    await t.pump();
    await t.tap(find.text('この名前にする'));
    await t.pumpAndSettle();
    await t.tap(find.text('健康データの保存と分析に同意する'));
    await t.pump();
    await t.tap(find.text('同意して保存をはじめる'));
    await t.pumpAndSettle();
    await t.tap(find.text('次へ'));
    await t.pumpAndSettle();
    // Not offered yet: the done page does not say it is on.
    expect(find.text('ヘルスコネクトに保存'), findsNothing);
    await t.tap(find.text('ホームへ'));
    expect(done, 1);
    expect(lastResult!.ringSerial, 'A1F3');
    expect(lastResult!.ringName, 'ルナ');
    expect(lastResult!.healthConsent, isTrue);
    expect(lastResult!.account!.method, SignInMethod.email);

    // One page of each step under 完了, no duplicates.
    var pages = 0;
    Navigator.of(t.element(find.byType(DoneScreen))).popUntil((r) {
      pages++;
      return true;
    });
    await _back(t);
    await _back(t);
    await _back(t);
    await _back(t);
    await _back(t);
    expect(find.byType(GenderScreen), findsOneWidget);
    expect(pages, 1);
  });
}
