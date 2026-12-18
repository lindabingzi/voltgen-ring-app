import 'package:flutter/foundation.dart';

import 'screens/onboarding/setup_services.dart';

/// Who is using the app: set by the first-run setup, changed on
/// マイページ.
class Profile extends ChangeNotifier {
  Profile({this.gender, this.signIn, this.ringName, this.setupDone = false});

  /// Restores what [toJson] wrote; unknown values count as not set.
  factory Profile.fromJson(Map<String, dynamic>? j) => Profile(
        gender: _named(Gender.values, j?['gender']),
        signIn: _named(SignInMethod.values, j?['signIn']),
        ringName: j?['ringName'] is String ? j!['ringName'] as String : null,
        setupDone: j?['setupDone'] == true,
      );

  Gender? gender;
  SignInMethod? signIn;

  /// The name she gave the ring at setup; null shows the ring's own.
  String? ringName;

  /// The first-run setup was finished on this phone.
  bool setupDone;

  Map<String, dynamic> toJson() => {
        'gender': gender?.name,
        'signIn': signIn?.name,
        'ringName': ringName,
        'setupDone': setupDone,
      };

  void setGender(Gender g) {
    if (gender == g) return;
    gender = g;
    notifyListeners();
  }

  void signedIn(SignInMethod method, Gender g, {String? ringName}) {
    signIn = method;
    gender = g;
    final n = ringName?.trim();
    if (n != null && n.isNotEmpty) this.ringName = n;
    setupDone = true;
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

T? _named<T extends Enum>(List<T> values, Object? name) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return null;
}
