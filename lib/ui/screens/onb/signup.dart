import 'package:material_ui/material_ui.dart';

import '../../../theme/design_tokens.g.dart';
import '../../text.dart';
import '../../widgets/onb_parts.dart';

/// Where the sign-in code goes.
enum OnbChannel { mail, phone }

/// Space the prototype's 「プロトタイプ用」 shortcut takes under the code
/// screens' buttons (10 gap + 32 link). The shortcut itself is not in the app;
/// the server decides whether the account already exists.
const _prototypeLinkSpace = DSpace.s42;

bool onbMailOk(String v) =>
    RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v.trim());

bool onbPhoneOk(String v) =>
    RegExp(r'^0[789]0\d{8}$').hasMatch(v.replaceAll(RegExp(r'\D'), ''));

/// Enter a mail address or phone number (design: SignupMail, SignupPhone).
class SignupContactView extends StatefulWidget {
  const SignupContactView({
    super.key,
    required this.channel,
    this.initial = '',
    this.onBack,
    this.onCancel,
    this.onSubmit,
  });
  final OnbChannel channel;
  final String initial;
  final VoidCallback? onBack, onCancel;

  /// Called with the address or number when the code is to be sent.
  final ValueChanged<String>? onSubmit;

  @override
  State<SignupContactView> createState() => _SignupContactViewState();
}

class _SignupContactViewState extends State<SignupContactView> {
  late final _c = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mail = widget.channel == OnbChannel.mail;
    final v = _c.text;
    final ok = mail ? onbMailOk(v) : onbPhoneOk(v);
    final showErr = v.length > 5 && !ok;
    return OnbPage(
      color: DColors.cFFF5F5F7,
      padding: const EdgeInsets.fromLTRB(20, 56, 20, 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OnbAuthBar(
            onBack: widget.onBack,
            trailing: OnbCancel(onTap: widget.onCancel),
          ),
          const SizedBox(height: DSpace.s18),
          OnbAuthTitle(
            eyebrow: mail ? 'メールアドレスで続ける' : '電話番号で続ける',
            title: mail ? 'メールアドレスを\n入力してください' : '電話番号を\n入力してください',
            lead: mail
                ? 'パスワードは不要です。\n届いた 6 桁のコードで確認します。'
                : 'パスワードは不要です。\nSMS で 6 桁のコードを送ります。',
          ),
          const SizedBox(height: DSpace.s28),
          OnbField(
            label: mail ? 'メールアドレス' : '携帯電話番号',
            controller: _c,
            hint: mail ? 'name@example.com' : '090 1234 5678',
            keyboardType: mail
                ? TextInputType.emailAddress
                : TextInputType.phone,
            autofill: mail
                ? AutofillHints.email
                : AutofillHints.telephoneNumberNational,
            prefix: mail ? null : '+81',
            error: showErr
                ? (mail
                      ? 'メールアドレスの形式をご確認ください'
                      : '携帯電話番号（070・080・090 から始まる 11 桁）をご確認ください')
                : null,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: DSpace.s24),
          const Spacer(),
          OnbPill(
            mail ? '確認コードを送る' : 'SMS でコードを送る',
            enabled: ok,
            onTap: () => widget.onSubmit?.call(v.trim()),
          ),
          const SizedBox(height: DSpace.s10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: DSpace.s4),
            child: CssText(
              mail ? '登録済みのアドレスなら、そのままログインします。' : '登録済みの番号なら、そのままログインします。',
              textAlign: TextAlign.center,
              style: DText.s12w400h18.tint(DColors.cFF6E6E73),
            ),
          ),
        ],
      ),
    );
  }
}

/// Enter the 6-digit code (design: SignupMailCode, SignupPhoneCode).
class SignupCodeView extends StatefulWidget {
  const SignupCodeView({
    super.key,
    required this.channel,
    required this.sentTo,
    required this.resendSeconds,
    this.onBack,
    this.onCancel,
    this.onResend,
    this.onChangeContact,
    this.onSubmit,
  });
  final OnbChannel channel;

  /// The address, or the masked number (090-****-5678).
  final String sentTo;

  /// Seconds until the code can be sent again; the caller counts down.
  final int resendSeconds;
  final VoidCallback? onBack, onCancel, onResend, onChangeContact;

  /// Called with the 6 digits.
  final ValueChanged<String>? onSubmit;

  @override
  State<SignupCodeView> createState() => _SignupCodeViewState();
}

class _SignupCodeViewState extends State<SignupCodeView> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mail = widget.channel == OnbChannel.mail;
    final ok = _c.text.length == 6;
    final s = widget.resendSeconds;
    final grey = DText.s15w400.tint(DColors.cFF8E8E93);
    return OnbPage(
      color: DColors.cFFF5F5F7,
      padding: const EdgeInsets.fromLTRB(20, 56, 20, 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OnbAuthBar(
            onBack: widget.onBack,
            trailing: OnbCancel(onTap: widget.onCancel),
          ),
          const SizedBox(height: DSpace.s18),
          OnbAuthTitle(
            eyebrow: mail ? 'メールアドレスで続ける' : '電話番号で続ける',
            title: '届いたコードを\n入力してください',
            lead: mail
                ? '${widget.sentTo} に\n6 桁のコードを送りました。'
                : '${widget.sentTo} に\nSMS で 6 桁のコードを送りました。',
          ),
          const SizedBox(height: DSpace.s32),
          OnbCodeBoxes(controller: _c, onChanged: (_) => setState(() {})),
          const SizedBox(height: DSpace.s20),
          if (s > 0)
            Container(
              constraints: const BoxConstraints(minHeight: 44),
              alignment: Alignment.center,
              child: CssText.rich(
                TextSpan(
                  children: [
                    const TextSpan(text: 'コードを再送する（'),
                    TextSpan(
                      text: '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}',
                      style: const TextStyle(
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const TextSpan(text: '）'),
                  ],
                ),
                textAlign: TextAlign.center,
                style: grey,
              ),
            )
          else
            OnbTextLink(
              'コードを再送する',
              color: DColors.cFF0A0A0C,
              onTap: widget.onResend,
            ),
          const SizedBox(height: DSpace.s4),
          OnbTextLink(
            mail ? 'メールアドレスを変更する' : '電話番号を変更する',
            color: DColors.cFF0A0A0C,
            underline: true,
            onTap: widget.onChangeContact,
          ),
          const SizedBox(height: DSpace.s24),
          const Spacer(),
          OnbPill(
            '確認して続ける',
            enabled: ok,
            onTap: () => widget.onSubmit?.call(_c.text),
          ),
          const SizedBox(height: DSpace.s10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: DSpace.s4),
            child: CssText(
              mail
                  ? '届かないときは、迷惑メールフォルダもご確認ください。\nコードの有効期限は 10 分です。'
                  : 'コードの有効期限は 10 分です。',
              textAlign: TextAlign.center,
              style: DText.s12w400h18.tint(DColors.cFF6E6E73),
            ),
          ),
          const SizedBox(height: _prototypeLinkSpace),
        ],
      ),
    );
  }
}
