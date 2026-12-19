import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voltgen_ring/screens/onboarding/gender_screen.dart';
import 'package:voltgen_ring/screens/onboarding/login_screen.dart';
import 'package:voltgen_ring/screens/onboarding/setup_flow.dart';
import 'package:voltgen_ring/screens/onboarding/setup_services.dart';

void main() {
  SetupFlow flow({required bool login}) => SetupFlow(
    auth: FakeAuthService(),
    rings: FakeRingSetup(),
    login: login,
    onDone: (_, _) {},
  );

  testWidgets('without login, はじめる goes straight to the first question', (
    t,
  ) async {
    final f = flow(login: false);
    await t.pumpWidget(MaterialApp(home: f.start()));
    await t.tap(find.text('はじめる'));
    await t.pumpAndSettle();
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.byType(GenderScreen), findsOneWidget);
    expect(f.account, isNull);
  });

  testWidgets('with login, はじめる asks how to sign in', (t) async {
    await t.pumpWidget(MaterialApp(home: flow(login: true).start()));
    await t.tap(find.text('はじめる'));
    await t.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });
}
