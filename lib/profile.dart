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
        ringName: _name(j?['ringName']),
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

  /// A new name from マイページ; null or blank goes back to the ring's own.
  void setRingName(String? name) {
    final n = _name(name);
    if (ringName == n) return;
    ringName = n;
    notifyListeners();
  }

  void signedIn(SignInMethod method, Gender g, {String? ringName}) {
    signIn = method;
    gender = g;
    // No name this time (あとで, or no ring): an earlier ring's name goes.
    this.ringName = _name(ringName);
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

/// A name with something in it, without the spaces around it.
String? _name(Object? v) {
  final n = v is String ? v.trim() : '';
  return n.isEmpty ? null : n;
}

T? _named<T extends Enum>(List<T> values, Object? name) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return null;
}
