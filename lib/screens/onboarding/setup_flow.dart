import 'package:material_ui/material_ui.dart';

import 'bluetooth_screen.dart';
import 'consent_screen.dart';
import 'done_screen.dart';
import 'gender_screen.dart';
import 'name_screen.dart';
import 'ring_steps.dart';
import 'setup_services.dart';
import 'setup_widgets.dart';
import 'welcome_back_screen.dart';
import 'welcome_screen.dart';

/// Outcome of the first-run setup, handed to the app shell.
class SetupResult {
  const SetupResult({
    required this.account,
    required this.gender,
    required this.healthConsent,
    this.ringSerial,
    this.ringName,
  });

  /// Null when the setup ran without login ([SetupFlow.login] off).
  final Account? account;
  final Gender gender;
  final bool healthConsent;

  /// Null when Bluetooth was postponed and no ring is paired yet.
  final String? ringSerial;

  /// Null when the person chose あとで (shown as 「リング」).
  final String? ringName;
}

/// Holds the answers and decides the next screen. Order:
/// ようこそ → ログイン (→ メール / 電話 → コード) → [おかえりなさい] →
/// 1 性別 → 2 Bluetooth → 3 探す → 4 選ぶ → 5 名前 → 6 同意 → 完了.
/// Returning accounts skip 性別, and 同意 when they already agreed.
class SetupFlow extends RingSteps {
  SetupFlow({
    required this.auth,
    required this.rings,
    required this.onDone,
    this.isIOS,
    this.login = true,
  });

  /// Off until there is a server to sign in to: はじめる goes straight
  /// to the first question and nothing is asked about an account.
  final bool login;

  final AuthService auth;
  @override
  final RingSetup rings;
  final void Function(BuildContext context, SetupResult result) onDone;

  /// Picks Apple (iOS) or Google (Android) on the login screen.
  /// Null = follow the running platform.
  final bool? isIOS;

  Account? account;
  Gender? gender;
  FoundRing? ring;
  @override
  String? ringName;
  bool consent = false;

  bool iosOn(BuildContext context) =>
      isIOS ?? Theme.of(context).platform == TargetPlatform.iOS;

  /// What the ring is called in copy.
  String get ringLabel => ringName ?? 'リング';

  @override
  Widget heading(int step, String title, {String? lead}) =>
      StepHeading(step, title, lead: lead);

  Widget start() => WelcomeScreen(flow: this);

  /// Back to ようこそ from anywhere in the login part.
  void cancel(BuildContext context) =>
      Navigator.of(context).popUntil((r) => r.isFirst);

  void _replaceAll(BuildContext context, Widget page) =>
      Navigator.of(context)
          .pushAndRemoveUntil(fadeRoute<void>(page), (_) => false);

  void _next(BuildContext context, Widget page) => next(context, page);

  void signedIn(BuildContext context, Account a) {
    if (!onTop(context)) return;
    account = a;
    if (a.returning) {
      gender = a.gender;
      ringName = a.ringName;
      consent = a.healthConsent;
    }
    _replaceAll(
      context,
      a.returning && a.gender != null
          ? WelcomeBackScreen(flow: this)
          : GenderScreen(flow: this),
    );
  }

  /// はじめる with [login] off.
  void startWithoutLogin(BuildContext context) {
    if (!onTop(context)) return;
    account = null;
    _next(context, GenderScreen(flow: this));
  }

  void reconnect(BuildContext context) =>
      _next(context, BluetoothScreen(flow: this));

  void chooseGender(BuildContext context, Gender g) {
    if (!onTop(context)) return;
    gender = g;
    _next(context, BluetoothScreen(flow: this));
  }

  /// Bluetooth postponed: no ring now, go straight to the consent step.
  @override
  void skipRing(BuildContext context) {
    if (!onTop(context)) return;
    ring = null;
    _toConsent(context);
  }

  @override
  void connected(BuildContext context, FoundRing r) {
    if (!onTop(context)) return;
    ring = r;
    final a = account;
    final known = a != null && a.ringSerial == r.serial && a.ringName != null;
    _next(
      context,
      known
          ? NameConfirmScreen(flow: this, name: a.ringName!)
          : NameScreen(flow: this),
    );
  }

  @override
  void named(BuildContext context, String? name) {
    if (!onTop(context)) return;
    ringName = (name == null || name.trim().isEmpty) ? null : name.trim();
    _toConsent(context);
  }

  /// Already agreed and no ring to import from: nothing to ask.
  void _toConsent(BuildContext context) => _next(
    context,
    consent && ring == null
        ? DoneScreen(flow: this)
        : ConsentScreen(flow: this),
  );

  void consentDecided(BuildContext context, bool agreed) {
    if (!onTop(context)) return;
    consent = agreed;
    _next(context, DoneScreen(flow: this));
  }

  void finish(BuildContext context) {
    if (!onTop(context)) return;
    onDone(
      context,
      SetupResult(
        account: account,
        gender: gender!,
        healthConsent: consent,
        ringSerial: ring?.serial,
        ringName: ring == null ? null : ringName,
      ),
    );
  }
}
