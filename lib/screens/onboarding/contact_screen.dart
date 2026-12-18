import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/tokens.dart';
import 'code_screen.dart';
import 'setup_flow.dart';
import 'setup_widgets.dart';

enum ContactKind { email, phone }

final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
final _mobile = RegExp(r'^0[789]0\d{8}$');

/// Full-width letters, digits and signs (０ ＠ ． －) as typed with a
/// Japanese keyboard, turned into the plain ones.
String toHalfWidth(String s) => String.fromCharCodes([
  for (final c in s.runes) c >= 0xFF01 && c <= 0xFF5E ? c - 0xFEE0 : c,
]);

/// Applies [toHalfWidth] while typing. One character stays one character,
/// so the cursor does not move.
class HalfWidthFormatter extends TextInputFormatter {
  const HalfWidthFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => newValue.copyWith(text: toHalfWidth(newValue.text));
}

/// Normalised value, or null when it is not a valid address / number.
/// A phone number may come as 090-1234-5678, +81 90 1234 5678 or, after
/// the +81 shown in the field, without its leading 0.
String? parseContact(ContactKind k, String raw) {
  if (k == ContactKind.email) {
    final v = toHalfWidth(raw).trim();
    return _email.hasMatch(v) ? v : null;
  }
  var d = toHalfWidth(raw).replaceAll(RegExp(r'\D'), '');
  if (d.length > 11 && d.startsWith('81')) d = d.substring(2);
  if (d.length == 10 && !d.startsWith('0')) d = '0$d';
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
  bool _failed = false;

  bool get _mail => widget.kind == ContactKind.email;
  String? get _value => parseContact(widget.kind, _text.text);

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      // Also redraws the outline, which follows the focus.
      setState(() {
        if (!_focus.hasFocus && _text.text.isNotEmpty) _touched = true;
      });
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
    if (v == null || _sending) return;
    setState(() {
      _sending = true;
      _failed = false;
    });
    final auth = widget.flow.auth;
    var sent = true;
    try {
      await (_mail ? auth.sendEmailCode(v) : auth.sendSmsCode(v));
    } catch (_) {
      sent = false;
    }
    if (!mounted) return;
    setState(() {
      _sending = false;
      _failed = !sent;
    });
    if (!sent || !onTop(context)) return;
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
                          const HalfWidthFormatter(),
                          FilteringTextInputFormatter.allow(RegExp(r'[\d +-]')),
                          // +81 090-1234-5678
                          LengthLimitingTextInputFormatter(17),
                        ],
                  autocorrect: false,
                  onChanged: (_) => setState(() => _failed = false),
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
        if (showErr || _failed)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text(
              _failed
                  ? '送信できませんでした。もう一度お試しください'
                  : _mail
                  ? 'メールアドレスの形式をご確認ください'
                  : '070・080・090 から始まる 11 桁をご確認ください',
              style: const TextStyle(fontSize: 13, color: Tk.alert),
            ),
          ),
        const Spacer(),
      ],
    );
  }
}
