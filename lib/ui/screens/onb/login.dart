import 'package:material_ui/material_ui.dart';

import '../../../theme/design_tokens.g.dart';
import '../../widgets/onb_parts.dart';

/// How the user signs in.
enum OnbProvider { apple, google, line, mail, phone }

/// Sign-in choices: first launch (design: OnbLogin) or saving the records
/// later from マイページ (design: Login).
class OnbLoginView extends StatelessWidget {
  const OnbLoginView({
    super.key,
    this.fromMe = false,
    this.android = false,
    this.female = false,
    this.onBack,
    this.onProvider,
    this.onOpen,
  });

  /// true for design Login (opened from マイページ).
  final bool fromMe;

  /// Android shows Google instead of Apple.
  final bool android;

  /// Plum colours and the friendly copy (design FLogin).
  final bool female;
  final VoidCallback? onBack;
  final ValueChanged<OnbProvider>? onProvider;

  /// Called with 'Terms' or 'Privacy'.
  final ValueChanged<String>? onOpen;

  @override
  Widget build(BuildContext context) {
    void tap(OnbProvider p) => onProvider?.call(p);
    final look = OnbLook.pick(female);
    return look.scope(
      OnbPage(
        padding: const EdgeInsets.fromLTRB(20, 56, 20, 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OnbAuthBar(onBack: onBack),
            const SizedBox(height: DSpace.s18),
            OnbAuthTitle(
              top: fromMe ? DSpace.s16 : DSpace.s4,
              title: fromMe ? '記録をクラウドに\n保存する' : 'ログイン',
              lead: switch ((fromMe, female)) {
                (true, false) => '機種変更しても記録を引き継げます。',
                (true, true) => '機種変更しても、記録を引き継げるよ。',
                (false, _) => '記録を保存して、機種変更しても引き継げます。',
              },
            ),
            const SizedBox(height: DSpace.s12),
            const Expanded(child: SizedBox(height: DSpace.s4)),
            const SizedBox(height: DSpace.s12),
            if (android)
              OnbPill(
                'Google で続ける',
                tone: OnbPillTone.outline,
                // FLogin keeps Google's button in the default colours.
                ink: DColors.cFF0A0A0C,
                outlineColor: DColors.cFFD1D1D6,
                icon: OnbSvg.view(OnbSvg.google, 20),
                onTap: () => tap(OnbProvider.google),
              )
            else
              OnbPill(
                'Apple で続ける',
                tone: OnbPillTone.black,
                icon: OnbSvg.view(OnbSvg.apple, 20, DColors.cFFFFFFFF),
                onTap: () => tap(OnbProvider.apple),
              ),
            const SizedBox(height: DSpace.s10),
            OnbPill(
              'LINE で続ける',
              tone: OnbPillTone.line,
              icon: OnbSvg.view(OnbSvg.line, 22),
              onTap: () => tap(OnbProvider.line),
            ),
            const SizedBox(height: DSpace.s10),
            OnbPill(
              'メールアドレスで続ける',
              tone: OnbPillTone.outline,
              icon: OnbSvg.view(OnbSvg.mail, 20, look.ink),
              onTap: () => tap(OnbProvider.mail),
            ),
            const SizedBox(height: DSpace.s10),
            OnbPill(
              '電話番号で続ける',
              tone: OnbPillTone.outline,
              icon: OnbSvg.view(OnbSvg.phone, 20, look.ink),
              onTap: () => tap(OnbProvider.phone),
            ),
            const SizedBox(height: DSpace.s16),
            OnbTerms(onOpen: onOpen),
          ],
        ),
      ),
    );
  }
}
