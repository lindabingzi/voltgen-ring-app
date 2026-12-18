import 'package:material_ui/material_ui.dart';

import '../../theme/tokens.dart';
import 'contact_screen.dart';
import 'setup_flow.dart';
import 'setup_services.dart';
import 'setup_widgets.dart';

/// ログイン: four ways in. Apple on iPhone, Google on Android, then LINE,
/// email and phone. Email and phone need no password: a 6-digit code.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.flow});
  final SetupFlow flow;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  SignInMethod? _busy;
  String? _error;

  Future<void> _social(SignInMethod m) async {
    if (_busy != null) return;
    final auth = widget.flow.auth;
    setState(() {
      _busy = m;
      _error = null;
    });
    try {
      final a = await switch (m) {
        SignInMethod.apple => auth.signInWithApple(),
        SignInMethod.google => auth.signInWithGoogle(),
        _ => auth.signInWithLine(),
      };
      if (mounted) widget.flow.signedIn(context, a);
    } catch (_) {
      // Wrong account, cancelled sheet or no network: all can be retried.
      if (mounted) {
        setState(() {
          _busy = null;
          _error = 'ログインできませんでした。もう一度お試しください';
        });
      }
    }
  }

  void _contact(ContactKind k) {
    if (!onTop(context)) return;
    Navigator.of(
      context,
    ).push(pushRoute<void>(ContactScreen(flow: widget.flow, kind: k)));
  }

  @override
  Widget build(BuildContext context) {
    final ios = widget.flow.iosOn(context);
    final first = ios ? SignInMethod.apple : SignInMethod.google;
    final locked = _busy != null;
    return SetupPage(
      top: const TopBar(),
      actions: [
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: Tk.alert),
            ),
          ),
        Pill(
          ios ? 'Apple で続ける' : 'Google で続ける',
          style: ios ? PillStyle.dark : PillStyle.outline,
          icon: Icon(ios ? Icons.apple : Icons.g_mobiledata),
          busy: _busy == first,
          onPressed: locked && _busy != first ? null : () => _social(first),
        ),
        const SizedBox(height: 10),
        Pill(
          'LINE で続ける',
          style: PillStyle.line,
          icon: const Icon(Icons.chat_bubble),
          busy: _busy == SignInMethod.line,
          onPressed: locked && _busy != SignInMethod.line
              ? null
              : () => _social(SignInMethod.line),
        ),
        const SizedBox(height: 10),
        Pill(
          'メールアドレスで続ける',
          style: PillStyle.outline,
          icon: const Icon(Icons.mail_outline),
          onPressed: locked ? null : () => _contact(ContactKind.email),
        ),
        const SizedBox(height: 10),
        Pill(
          '電話番号で続ける',
          style: PillStyle.outline,
          icon: const Icon(Icons.phone_iphone),
          onPressed: locked ? null : () => _contact(ContactKind.phone),
        ),
        const FootNote('続けると、利用規約とプライバシーポリシーに同意したことになります。'),
      ],
      children: const [Heading('ログイン', lead: '記録を保存して、機種変更しても引き継げます。')],
    );
  }
}
