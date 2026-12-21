// Sign-in and setup screens (group onb), keyed by design screen name.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voltgen_ring/ui/screens/onb/login.dart';
import 'package:voltgen_ring/ui/screens/onb/setup.dart';
import 'package:voltgen_ring/ui/screens/onb/signup.dart';
import 'package:voltgen_ring/ui/screens/onb/welcome.dart';
import 'package:voltgen_ring/ui/screens/onb/welcome_back.dart';

import '../ui/onb_fixtures.dart';
import 'screens.dart';

/// Images the onb screens load.
const onbAssets = [AssetImage('assets/ring-spin.jpg')];

Future<void> _settle(WidgetTester t) async {
  // The design draws a still caret in the name field.
  EditableText.debugDeterministicCursor = true;
  addTearDown(() => EditableText.debugDeterministicCursor = false);
  final ctx = t.element(find.byType(MaterialApp));
  for (final p in onbAssets) {
    await t.runAsync(() => precacheImage(p, ctx));
  }
  await t.pump();
  for (var i = 0; i < 8; i++) {
    await t.pump(const Duration(milliseconds: 250));
  }
}

Widget _host(Widget child) =>
    MaterialApp(debugShowCheckedModeBanner: false, home: Scaffold(body: child));

PixelScreen _s(Widget Function() b) =>
    PixelScreen(() => _host(b()), settle: _settle);

final onbScreens = <String, PixelScreen>{
  'Main': _s(() => const WelcomeView()),
  'OnbLogin': _s(() => const OnbLoginView()),
  'Login': _s(() => const OnbLoginView(fromMe: true)),
  'SignupMail': _s(() => const SignupContactView(channel: OnbChannel.mail)),
  'SignupPhone': _s(() => const SignupContactView(channel: OnbChannel.phone)),
  'SignupMailCode': _s(
    () => const SignupCodeView(
      channel: OnbChannel.mail,
      sentTo: 'name@example.com',
      resendSeconds: 45,
    ),
  ),
  'SignupPhoneCode': _s(
    () => const SignupCodeView(
      channel: OnbChannel.phone,
      sentTo: '090-****-5678',
      resendSeconds: 45,
    ),
  ),
  'WelcomeBack': _s(() => const WelcomeBackView(data: onbWelcomeBackFixture)),
  'OnbGender': _s(() => const OnbGenderView()),
  'Onb2': _s(() => const OnbBluetoothView()),
  'Onb3': _s(() => const OnbSearchView(animate: false)),
  'Onb4': _s(() => const OnbPickRingView(rings: onbFoundRingsFixture)),
  'OnbName': _s(() => const OnbNameView(initial: onbRingName, autofocus: true)),
  'Onb5': _s(() => const OnbConsentView(ringName: onbRingName)),
  'Onb6': _s(() => const OnbDoneView(data: onbDoneFixture)),
  'RingNameHas': _s(() => const RingNameView(data: onbRingNameHasFixture)),
  'RingNameNone': _s(() => const RingNameView(data: onbRingNameNoneFixture)),
  // Female (plum) screens.
  'FWelcomeBack': _s(
    () => const WelcomeBackView(data: onbFWelcomeBackFixture, female: true),
  ),
  'FLogin': _s(() => const OnbLoginView(fromMe: true, female: true)),
  'FOnb2': _s(() => const OnbBluetoothView(female: true)),
  'FOnb3': _s(() => const OnbSearchView(female: true, animate: false)),
  'FOnb4': _s(
    () => const OnbPickRingView(rings: onbFoundRingsFixture, female: true),
  ),
  'FOnbName': _s(
    () =>
        const OnbNameView(initial: onbRingName, autofocus: true, female: true),
  ),
  'FOnb5': _s(() => const OnbConsentView(ringName: onbRingName, female: true)),
  'FOnb6': _s(() => const OnbDoneView(data: onbFDoneFixture, female: true)),
  'FRingNameHas': _s(
    () => const RingNameView(data: onbRingNameHasFixture, female: true),
  ),
  'FRingNameNone': _s(
    () => const RingNameView(data: onbRingNameNoneFixture, female: true),
  ),
};
