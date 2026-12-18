import 'package:flutter/foundation.dart';

import 'screens/onboarding/setup_services.dart';

/// Who is using the app: set by the first-run setup, changed on
/// マイページ. Kept in memory until the local store holds it.
class Profile extends ChangeNotifier {
  Profile({this.gender, this.signIn});

  Gender? gender;
  SignInMethod? signIn;

  void setGender(Gender g) {
    if (gender == g) return;
    gender = g;
    notifyListeners();
  }

  void signedIn(SignInMethod method, Gender g) {
    signIn = method;
    gender = g;
    notifyListeners();
  }
}

extension GenderText on Gender {
  String get label => switch (this) {
        Gender.female => '女性',
        Gender.male => '男性',
      };
}

extension SignInText on SignInMethod {
  String get label => switch (this) {
        SignInMethod.apple => 'Apple',
        SignInMethod.google => 'Google',
        SignInMethod.line => 'LINE',
        SignInMethod.email => 'メールアドレス',
        SignInMethod.phone => '電話番号',
      };
}
