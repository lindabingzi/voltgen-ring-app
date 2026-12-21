import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app/feedback.dart';
import '../app/routes.dart';
import '../profile.dart';
import '../ui/screens/onb/login.dart';
import '../ui/screens/onb/setup.dart' as onb;
import '../ui/screens/onb/signup.dart';
import '../ui/screens/onb/welcome.dart';
import '../ui/screens/onb/welcome_back.dart';
import 'pair_pages.dart';
import 'setup_services.dart';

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

/// Holds the answers and decides the next screen (design: UfSetup):
/// Main → OnbLogin (→ SignupMail / SignupPhone → コード) → [WelcomeBack]
/// → OnbGender → Onb2 Bluetooth → Onb3 探す → Onb4 選ぶ → OnbName
/// (RingNameHas for a ring the account knows) → Onb5 同意 → Onb6 完了.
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

  @override
  bool get female => gender == Gender.female;

  bool iosOn(BuildContext context) =>
      isIOS ?? Theme.of(context).platform == TargetPlatform.iOS;

  /// What the ring is called in copy.
  String get ringLabel => ringName ?? 'リング';

  Widget start() => WelcomePage(flow: this);

  /// Back to ようこそ from anywhere in the login part.
  void cancel(BuildContext context) =>
      Navigator.of(context).popUntil((r) => r.isFirst);

  void _replaceAll(BuildContext context, Widget page) => Navigator.of(
    context,
  ).pushAndRemoveUntil(fadeRoute<void>(page), (_) => false);

  /// はじめる on ようこそ.
  void begin(BuildContext context) {
    if (!onTop(context)) return;
    if (login) {
      next(context, LoginPage(flow: this));
    } else {
      account = null;
      next(context, GenderPage(flow: this));
    }
  }

  void signedIn(BuildContext context, Account a) {
    account = a;
    if (a.returning) {
      gender = a.gender;
      ringName = a.ringName;
      consent = a.healthConsent;
    }
    _replaceAll(
      context,
      a.returning && a.gender != null
          ? WelcomeBackPage(flow: this)
          : GenderPage(flow: this),
    );
  }

  void reconnect(BuildContext context) =>
      next(context, BluetoothPage(flow: this));

  void chooseGender(BuildContext context, Gender g) {
    if (!onTop(context)) return;
    gender = g;
    next(context, BluetoothPage(flow: this));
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
    next(
      context,
      known
          ? KnownRingPage(flow: this, name: a.ringName!)
          : NamePage(flow: this),
    );
  }

  @override
  void named(BuildContext context, String? name) {
    if (!onTop(context)) return;
    ringName = (name == null || name.trim().isEmpty) ? null : name.trim();
    _toConsent(context);
  }

  /// Already agreed and no ring to import from: nothing to ask.
  void _toConsent(BuildContext context) => next(
    context,
    consent && ring == null ? DonePage(flow: this) : ConsentPage(flow: this),
  );

  void consentDecided(BuildContext context, bool agreed) {
    if (!onTop(context)) return;
    consent = agreed;
    next(context, DonePage(flow: this));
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

/// ようこそ (design: Main).
class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key, required this.flow});
  final SetupFlow flow;

  @override
  Widget build(BuildContext context) =>
      WelcomeView(onOpen: (_) => flow.begin(context));
}

/// Signs in with [run]; a failure is said and the page stays.
Future<Account?> _signIn(
  BuildContext context,
  Future<Account> Function() run, {
  String failed = 'ログインできませんでした。もう一度お試しください',
}) async {
  try {
    return await run();
  } on AuthException catch (e) {
    if (context.mounted) showToast(context, e.message);
  } catch (_) {
    if (context.mounted) showToast(context, failed);
  }
  return null;
}

/// The sign-in buttons and the mail / phone pages, for the setup and for
/// マイページ (design: OnbLogin, Login).
class LoginSteps {
  LoginSteps({
    required this.auth,
    required this.onAccount,
    this.onCancel,
  });
  final AuthService auth;
  final void Function(BuildContext context, Account a) onAccount;

  /// ✕ on the mail / phone pages; back by default.
  final void Function(BuildContext context)? onCancel;
  bool _busy = false;

  Future<void> provider(BuildContext context, OnbProvider p) async {
    if (_busy || !onTop(context)) return;
    if (p == OnbProvider.mail || p == OnbProvider.phone) {
      final ch = p == OnbProvider.mail ? OnbChannel.mail : OnbChannel.phone;
      await Navigator.of(
        context,
      ).push(fadeRoute<void>(ContactPage(steps: this, channel: ch)));
      return;
    }
    _busy = true;
    final a = await _signIn(context, switch (p) {
      OnbProvider.apple => auth.signInWithApple,
      OnbProvider.google => auth.signInWithGoogle,
      _ => auth.signInWithLine,
    });
    _busy = false;
    if (a != null && context.mounted) onAccount(context, a);
  }

  void cancel(BuildContext context) =>
      onCancel != null ? onCancel!(context) : Navigator.of(context).maybePop();
}

/// ログイン (design: OnbLogin).
class LoginPage extends StatelessWidget {
  LoginPage({super.key, required this.flow});
  final SetupFlow flow;
  late final _steps = LoginSteps(
    auth: flow.auth,
    onAccount: flow.signedIn,
    onCancel: flow.cancel,
  );

  @override
  Widget build(BuildContext context) => OnbLoginView(
    android: !flow.iosOn(context),
    onBack: () => Navigator.of(context).maybePop(),
    onProvider: (p) => _steps.provider(context, p),
  );
}

/// The digits of a phone number as typed (090-1234-5678 → 09012345678).
String _digits(String s) => s.replaceAll(RegExp(r'[^0-9]'), '');

/// メールアドレス / 電話番号を入力 (design: SignupMail, SignupPhone).
class ContactPage extends StatefulWidget {
  const ContactPage({super.key, required this.steps, required this.channel});
  final LoginSteps steps;
  final OnbChannel channel;

  @override
  State<ContactPage> createState() => _ContactPageState();
}

class _ContactPageState extends State<ContactPage> {
  bool _busy = false;

  bool get _mail => widget.channel == OnbChannel.mail;

  Future<void> _send(String v) async {
    if (_busy) return;
    _busy = true;
    final id = _mail ? v.trim() : _digits(v);
    try {
      await (_mail
          ? widget.steps.auth.sendEmailCode(id)
          : widget.steps.auth.sendSmsCode(id));
      if (mounted && onTop(context)) {
        await Navigator.of(context).push(
          fadeRoute<void>(
            CodePage(steps: widget.steps, channel: widget.channel, id: id),
          ),
        );
      }
    } catch (_) {
      if (mounted) showToast(context, '送信できませんでした。もう一度お試しください');
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) => SignupContactView(
    channel: widget.channel,
    onBack: () => Navigator.of(context).maybePop(),
    onCancel: () => widget.steps.cancel(context),
    onSubmit: _send,
  );
}

/// 届いたコードを入力 (design: SignupMailCode, SignupPhoneCode).
class CodePage extends StatefulWidget {
  const CodePage({
    super.key,
    required this.steps,
    required this.channel,
    required this.id,
  });
  final LoginSteps steps;
  final OnbChannel channel;

  /// The address, or the phone number as digits.
  final String id;

  @override
  State<CodePage> createState() => _CodePageState();
}

class _CodePageState extends State<CodePage> {
  static const _wait = 45;
  int _left = _wait;
  Timer? _timer;
  bool _busy = false;

  bool get _mail => widget.channel == OnbChannel.mail;

  @override
  void initState() {
    super.initState();
    _count();
  }

  void _count() {
    _timer?.cancel();
    _left = _wait;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _left--);
      if (_left <= 0) t.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _shown {
    if (_mail) return widget.id;
    final d = widget.id;
    return d.length == 11
        ? '${d.substring(0, 3)}-****-${d.substring(7)}'
        : d;
  }

  Future<void> _resend() async {
    if (_left > 0) return;
    try {
      await (_mail
          ? widget.steps.auth.sendEmailCode(widget.id)
          : widget.steps.auth.sendSmsCode(widget.id));
      if (mounted) setState(_count);
    } catch (_) {
      if (mounted) showToast(context, '送信できませんでした。もう一度お試しください');
    }
  }

  Future<void> _verify(String code) async {
    if (_busy) return;
    _busy = true;
    final auth = widget.steps.auth;
    final a = await _signIn(
      context,
      () => _mail
          ? auth.verifyEmailCode(widget.id, code)
          : auth.verifySmsCode(widget.id, code),
      failed: '確認できませんでした。もう一度お試しください',
    );
    _busy = false;
    if (a != null && mounted) widget.steps.onAccount(context, a);
  }

  @override
  Widget build(BuildContext context) => SignupCodeView(
    channel: widget.channel,
    sentTo: _shown,
    resendSeconds: _left,
    onBack: () => Navigator.of(context).maybePop(),
    onCancel: () => widget.steps.cancel(context),
    onResend: _resend,
    onChangeContact: () => Navigator.of(context).maybePop(),
    onSubmit: _verify,
  );
}

/// おかえりなさい (design: WelcomeBack).
class WelcomeBackPage extends StatelessWidget {
  const WelcomeBackPage({super.key, required this.flow});
  final SetupFlow flow;

  @override
  Widget build(BuildContext context) {
    final a = flow.account!;
    return WelcomeBackView(
      data: WelcomeBackData(
        days: a.recordDays,
        ringName: a.ringName ?? 'リング',
        serial: a.ringSerial ?? '',
        gender: a.gender?.label ?? '未設定',
        consent: a.healthConsent ? '済み' : '未',
      ),
      female: flow.female,
      onConnect: () => flow.reconnect(context),
    );
  }
}

/// 1 性別 (design: OnbGender).
class GenderPage extends StatelessWidget {
  const GenderPage({super.key, required this.flow});
  final SetupFlow flow;

  @override
  Widget build(BuildContext context) => onb.OnbGenderView(
    selected: switch (flow.gender) {
      Gender.female => onb.OnbGender.female,
      Gender.male => onb.OnbGender.male,
      null => null,
    },
    onSelect: (g) => flow.chooseGender(
      context,
      g == onb.OnbGender.female ? Gender.female : Gender.male,
    ),
  );
}

/// The ring the account already named (design: RingNameHas).
class KnownRingPage extends StatelessWidget {
  const KnownRingPage({super.key, required this.flow, required this.name});
  final SetupFlow flow;
  final String name;

  @override
  Widget build(BuildContext context) => onb.RingNameView(
    data: onb.RingNameData(serial: flow.ring?.serial ?? '', name: name),
    female: flow.female,
    onKeep: () => flow.named(context, name),
    onRename: () => flow.next(context, NamePage(flow: flow)),
    onLater: () => flow.named(context, null),
  );
}

/// 6 健康データの保存と分析, then the first sync (design: Onb5).
class ConsentPage extends StatefulWidget {
  const ConsentPage({super.key, required this.flow});
  final SetupFlow flow;

  @override
  State<ConsentPage> createState() => _ConsentPageState();
}

class _ConsentPageState extends State<ConsentPage> {
  StreamSubscription<double>? _sub;
  double? _progress;
  bool _failed = false;

  bool get _hasRing => widget.flow.ring != null;

  /// The setup can go on when the import ended, either way: a failed
  /// import is picked up by the next sync.
  bool get _done => (_progress ?? 0) >= 1 || _failed;

  @override
  void initState() {
    super.initState();
    if (widget.flow.consent && _hasRing) _import();
  }

  void _import() {
    _progress = 0;
    _sub = widget.flow.rings.importHistory().listen(
      (p) => setState(() => _progress = p),
      onDone: () {
        if (!_failed && mounted) setState(() => _progress = 1);
      },
      onError: (Object _) {
        if (mounted) setState(() => _failed = true);
      },
      cancelOnError: true,
    );
  }

  void _start() {
    if (!_hasRing) {
      widget.flow.consentDecided(context, true);
      return;
    }
    widget.flow.consent = true;
    setState(_import);
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = _progress;
    return onb.OnbConsentView(
      ringName: widget.flow.ringLabel,
      female: widget.flow.female,
      sync: p == null
          ? null
          : onb.OnbSyncData(percent: (p * 100).round(), days: 7),
      onStart: _start,
      onSkip: () => widget.flow.consentDecided(context, false),
      onNext: () {
        if (_done) widget.flow.consentDecided(context, true);
      },
    );
  }
}

/// 準備ができました (design: Onb6).
class DonePage extends StatelessWidget {
  const DonePage({super.key, required this.flow});
  final SetupFlow flow;

  @override
  Widget build(BuildContext context) => onb.OnbDoneView(
    data: onb.OnbDoneData(
      ringName: flow.ring == null ? 'リング' : flow.ringLabel,
      // Saving to the phone's health store is not there yet.
      settings: [
        (flow.female ? '心拍・血中酸素の自動記録' : '心拍・血中酸素の自動測定', 'オン'),
      ],
    ),
    female: flow.female,
    onHome: () => flow.finish(context),
  );
}
