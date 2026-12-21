import 'package:flutter/foundation.dart';

import 'setup/setup_services.dart';

/// Who is using the app: set by the first-run setup, changed on
/// マイページ.
class Profile extends ChangeNotifier {
  Profile({
    this.gender,
    this.signIn,
    this.ringName,
    this.ringSerial,
    this.setupDone = false,
    this.healthConsent = false,
  });

  /// Restores what [toJson] wrote; unknown values count as not set.
  factory Profile.fromJson(Map<String, dynamic>? j) => Profile(
        gender: _named(Gender.values, j?['gender']),
        signIn: _named(SignInMethod.values, j?['signIn']),
        ringName: _name(j?['ringName']),
        ringSerial: _name(j?['ringSerial']),
        setupDone: j?['setupDone'] == true,
        healthConsent: j?['healthConsent'] == true,
      );

  Gender? gender;
  SignInMethod? signIn;

  /// The name she gave the ring at setup; null shows the ring's own.
  String? ringName;

  /// The 4 characters engraved in the paired ring, when known.
  String? ringSerial;

  /// The first-run setup was finished on this phone.
  bool setupDone;

  /// She agreed to 健康データの保存と分析. Changed on マイページ.
  bool healthConsent;

  Map<String, dynamic> toJson() => {
        'gender': gender?.name,
        'signIn': signIn?.name,
        'ringName': ringName,
        'ringSerial': ringSerial,
        'setupDone': setupDone,
        'healthConsent': healthConsent,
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

  /// A ring was paired (or let go: null) outside the setup.
  void setRing(String? serial, {String? name}) {
    ringSerial = _name(serial);
    ringName = _name(name);
    notifyListeners();
  }

  /// Signed in from マイページ.
  void setSignIn(SignInMethod m) {
    signIn = m;
    notifyListeners();
  }

  void setHealthConsent(bool agreed) {
    if (healthConsent == agreed) return;
    healthConsent = agreed;
    notifyListeners();
  }

  void signedIn(
    SignInMethod? method,
    Gender g, {
    String? ringName,
    String? ringSerial,
    bool healthConsent = false,
  }) {
    signIn = method;
    gender = g;
    // No name this time (あとで, or no ring): an earlier ring's name goes.
    this.ringName = _name(ringName);
    this.ringSerial = _name(ringSerial);
    this.healthConsent = healthConsent;
    setupDone = true;
    notifyListeners();
  }

  /// ログアウト: the setup runs again. The ring is unpaired with it, so
  /// its name goes; everything else stays.
  void signOut() {
    signIn = null;
    ringName = null;
    ringSerial = null;
    setupDone = false;
    notifyListeners();
  }

  /// Takes every value of [other], e.g. back after a delete that failed.
  void restore(Profile other) {
    gender = other.gender;
    signIn = other.signIn;
    ringName = other.ringName;
    ringSerial = other.ringSerial;
    setupDone = other.setupDone;
    healthConsent = other.healthConsent;
    notifyListeners();
  }

  /// アカウントを削除: as on a first launch.
  void clear() {
    gender = null;
    signIn = null;
    ringName = null;
    ringSerial = null;
    setupDone = false;
    healthConsent = false;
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
