import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/tokens.dart';
import 'contact_screen.dart';
import 'setup_flow.dart';
import 'setup_services.dart';
import 'setup_widgets.dart';

/// 090-****-5678 style, so the full number is not on screen.
String maskPhone(String d) =>
    d.length == 11 ? '${d.substring(0, 3)}-****-${d.substring(7)}' : d;

/// 届いたコードを入力: six boxes over one hidden field, resend after 45 s.
class CodeScreen extends StatefulWidget {
  const CodeScreen({
    super.key,
    required this.flow,
    required this.kind,
    required this.target,
  });

  final SetupFlow flow;
  final ContactKind kind;
  final String target;

  @override
  State<CodeScreen> createState() => _CodeScreenState();
}

class _CodeScreenState extends State<CodeScreen> {
  static const _wait = 45;
  final _code = TextEditingController();
  final _focus = FocusNode();
  Timer? _timer;
  int _left = _wait;
  bool _checking = false;
  bool _resending = false;
  String? _error;

  bool get _mail => widget.kind == ContactKind.email;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _left = _wait;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      setState(() => _left--);
      if (_left <= 0) t.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _resend() async {
    if (_resending) return;
    _resending = true;
    final auth = widget.flow.auth;
    try {
      await (_mail
          ? auth.sendEmailCode(widget.target)
          : auth.sendSmsCode(widget.target));
      if (mounted) {
        setState(() {
          _error = null;
          _startTimer();
        });
      }
    } catch (_) {
      if (mounted) setState(() => _error = '送信できませんでした。もう一度お試しください');
    } finally {
      _resending = false;
    }
  }

  Future<void> _verify() async {
    if (_checking) return;
    setState(() {
      _checking = true;
      _error = null;
    });
    final auth = widget.flow.auth;
    try {
      final a = await (_mail
          ? auth.verifyEmailCode(widget.target, _code.text)
          : auth.verifySmsCode(widget.target, _code.text));
      if (mounted) widget.flow.signedIn(context, a);
    } on AuthException {
      if (!mounted) return;
      setState(() {
        _checking = false;
        _error = 'コードが違います。もう一度ご確認ください';
        _code.clear();
      });
      _focus.requestFocus();
    } catch (_) {
      // No network or a slow server: the code may well be right, keep it.
      if (!mounted) return;
      setState(() {
        _checking = false;
        _error = '確認できませんでした。もう一度お試しください';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final code = _code.text;
    final shown = _mail ? widget.target : maskPhone(widget.target);
    return SetupPage(
      top: TopBar(onCancel: () => widget.flow.cancel(context)),
      actions: [
        Pill(
          '確認して続ける',
          busy: _checking,
          onPressed: code.length == 6 ? _verify : null,
        ),
        FootNote(
          _mail
              ? '届かないときは、迷惑メールフォルダもご確認ください。\nコードの有効期限は 10 分です。'
              : 'コードの有効期限は 10 分です。',
        ),
      ],
      children: [
        Heading(
          '届いたコードを\n入力してください',
          eyebrow: _mail ? 'メールアドレスで続ける' : '電話番号で続ける',
          lead: _mail
              ? '$shown に\n6 桁のコードを送りました。'
              : '$shown に\nSMS で 6 桁のコードを送りました。',
        ),
        const SizedBox(height: 28),
        GestureDetector(
          onTap: _focus.requestFocus,
          // The text field below is what screen readers focus and type
          // into; the boxes only draw its digits.
          excludeFromSemantics: true,
          child: Stack(
            children: [
              ExcludeSemantics(
                child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var i = 0; i < 6; i++)
                    Flexible(
                      child: _Box(
                        i < code.length ? code[i] : '',
                        active:
                            _focus.hasFocus &&
                            (i == code.length || (i == 5 && code.length == 6)),
                        error: _error != null,
                      ),
                    ),
                ],
              ),
              ),
              Positioned.fill(
                // Invisible, but still in the semantics tree: VoiceOver
                // and TalkBack can focus it and type the code.
                child: Opacity(
                  opacity: 0,
                  alwaysIncludeSemantics: true,
                  child: Semantics(
                    label: '確認コード 6 桁',
                    child: TextField(
                    key: const Key('code-field'),
                    controller: _code,
                    focusNode: _focus,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    inputFormatters: [
                      const HalfWidthFormatter(),
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(6),
                    ],
                    showCursor: false,
                    enableInteractiveSelection: false,
                    onChanged: (_) => setState(() => _error = null),
                    decoration: const InputDecoration(border: InputBorder.none),
                  ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: Tk.alert),
            ),
          ),
        const SizedBox(height: 8),
        _left > 0
            ? ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Center(
                  child: Text(
                    'コードを再送する（0:${_left.toString().padLeft(2, '0')}）',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 15, color: Tk.grey2),
                  ),
                ),
              )
            : QuietButton('コードを再送する', color: Tk.ink, onPressed: _resend),
        QuietButton(
          _mail ? 'メールアドレスを変更する' : '電話番号を変更する',
          color: Tk.ink,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        const Spacer(),
      ],
    );
  }
}

class _Box extends StatelessWidget {
  const _Box(this.digit, {required this.active, required this.error});
  final String digit;
  final bool active;
  final bool error;

  @override
  Widget build(BuildContext context) => Container(
    // Up to 48 wide; six of them still fit a 320 pt screen.
    constraints: const BoxConstraints(maxWidth: 48, minHeight: 58),
    decoration: BoxDecoration(
      color: Tk.card,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(
        color: error ? Tk.alert : (active ? Tk.ink : Colors.transparent),
        width: 2,
      ),
    ),
    alignment: Alignment.center,
    child: Text(
      digit,
      style: const TextStyle(
        fontSize: 26,
        fontWeight: FontWeight.w600,
        fontFeatures: [FontFeature.tabularFigures()],
        color: Tk.ink,
      ),
    ),
  );
}
