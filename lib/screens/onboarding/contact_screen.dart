import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/tokens.dart';
import 'code_screen.dart';
import 'setup_flow.dart';
import 'setup_widgets.dart';

enum ContactKind { email, phone }

final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
final _mobile = RegExp(r'^0[789]0\d{8}$');

/// Normalised value, or null when it is not a valid address / number.
String? parseContact(ContactKind k, String raw) {
  if (k == ContactKind.email) {
    final v = raw.trim();
    return _email.hasMatch(v) ? v : null;
  }
  final d = raw.replaceAll(RegExp(r'\D'), '');
  return _mobile.hasMatch(d) ? d : null;
}

/// メールアドレス / 電話番号で続ける: one field, then a code is sent.
class ContactScreen extends StatefulWidget {
  const ContactScreen({super.key, required this.flow, required this.kind});
  final SetupFlow flow;
  final ContactKind kind;

  @override
  State<ContactScreen> createState() => _ContactScreenState();
}

class _ContactScreenState extends State<ContactScreen> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  bool _touched = false;
  bool _sending = false;

  bool get _mail => widget.kind == ContactKind.email;
  String? get _value => parseContact(widget.kind, _text.text);

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus && _text.text.isNotEmpty) {
        setState(() => _touched = true);
      }
    });
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final v = _value;
    if (v == null) return;
    setState(() => _sending = true);
    final auth = widget.flow.auth;
    await (_mail ? auth.sendEmailCode(v) : auth.sendSmsCode(v));
    if (!mounted) return;
    setState(() => _sending = false);
    Navigator.of(context).push(
      pushRoute<void>(
        CodeScreen(flow: widget.flow, kind: widget.kind, target: v),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ok = _value != null;
    final showErr = _touched && !ok;
    return SetupPage(
      top: TopBar(onCancel: () => widget.flow.cancel(context)),
      actions: [
        Pill(
          _mail ? '確認コードを送る' : 'SMS でコードを送る',
          busy: _sending,
          onPressed: ok ? _send : null,
        ),
        FootNote(_mail ? '登録済みのアドレスなら、そのままログインします。' : '登録済みの番号なら、そのままログインします。'),
      ],
      children: [
        Heading(
          _mail ? 'メールアドレスを\n入力してください' : '電話番号を\n入力してください',
          eyebrow: _mail ? 'メールアドレスで続ける' : '電話番号で続ける',
          lead: _mail
              ? 'パスワードは不要です。\n届いた 6 桁のコードで確認します。'
              : 'パスワードは不要です。\nSMS で 6 桁のコードを送ります。',
        ),
        const SizedBox(height: 28),
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            _mail ? 'メールアドレス' : '携帯電話番号',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Tk.grey1,
            ),
          ),
        ),
        Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Tk.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _focus.hasFocus ? Tk.ink : Colors.transparent,
              width: 2,
            ),
          ),
          child: Row(
            children: [
              if (!_mail) ...[
                const Text(
                  '+81',
                  style: TextStyle(fontSize: 17, color: Tk.grey1),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: TextField(
                  controller: _text,
                  focusNode: _focus,
                  autofocus: true,
                  keyboardType: _mail
                      ? TextInputType.emailAddress
                      : TextInputType.phone,
                  autofillHints: [
                    _mail
                        ? AutofillHints.email
                        : AutofillHints.telephoneNumberNational,
                  ],
                  inputFormatters: _mail
                      ? null
                      : [
                          FilteringTextInputFormatter.allow(RegExp(r'[\d -]')),
                          LengthLimitingTextInputFormatter(13),
                        ],
                  autocorrect: false,
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => _send(),
                  style: const TextStyle(fontSize: 17, color: Tk.ink),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    isCollapsed: true,
                    hintText: _mail ? 'name@example.com' : '090 1234 5678',
                    hintStyle: const TextStyle(color: Tk.grey3),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (showErr)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text(
              _mail ? 'メールアドレスの形式をご確認ください' : '070・080・090 から始まる 11 桁をご確認ください',
              style: const TextStyle(fontSize: 13, color: Tk.alert),
            ),
          ),
        const Spacer(),
      ],
    );
  }
}
