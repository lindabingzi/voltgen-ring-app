import 'package:material_ui/material_ui.dart';

import '../../../theme/design_tokens.g.dart';
import '../../text.dart';
import '../../widgets/onb_parts.dart';

/// What was found in the account (design: WelcomeBack).
class WelcomeBackData {
  const WelcomeBackData({
    required this.days,
    required this.ringName,
    required this.serial,
    required this.gender,
    required this.consent,
  });
  final int days;
  final String ringName, serial, gender;

  /// 健康データの同意 (済み).
  final String consent;
}

/// Space of the prototype's two 「プロトタイプ用」 shortcuts (named / unnamed
/// ring) above the button; the app takes the branch from the ring itself.
const _prototypeLinksSpace = DSpace.s48;

class WelcomeBackView extends StatelessWidget {
  const WelcomeBackView({
    super.key,
    required this.data,
    this.female = false,
    this.onConnect,
  });
  final WelcomeBackData data;

  /// Plum colours and the friendly copy (design FWelcomeBack).
  final bool female;

  /// リングとつなぐ.
  final VoidCallback? onConnect;

  @override
  Widget build(BuildContext context) {
    final value = DText.s15w600;
    final f = female;
    final look = OnbLook.pick(f);
    return look.scope(
      OnbPage(
        padding: const EdgeInsets.fromLTRB(20, 62, 20, 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: DSpace.s40),
            const Align(alignment: Alignment.centerLeft, child: OnbCheckDisc()),
            const SizedBox(height: DSpace.s26),
            const CssText('おかえりなさい', style: DText.s28w700h36),
            const SizedBox(height: DSpace.s14),
            CssText(
              f
                  ? 'アカウントが見つかったよ。\nこれまでの記録と設定を引き継いだよ。'
                  : 'アカウントが見つかりました。\nこれまでの記録と設定を引き継ぎました。',
              style: DText.s15w400h23.tint(look.dim),
            ),
            const SizedBox(height: DSpace.s26),
            OnbFactsCard(
              rows: [
                (
                  '記録',
                  CssText.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '${data.days}',
                          style: const TextStyle(
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        const TextSpan(text: ' 日分'),
                      ],
                    ),
                    style: value,
                  ),
                ),
                (
                  '前回のリング',
                  CssText('${data.ringName}（${data.serial}）', style: value),
                ),
                ('性別', CssText(data.gender, style: value)),
                ('健康データの同意', CssText(data.consent, style: value)),
              ],
            ),
            const SizedBox(height: DSpace.s18),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: DSpace.s4),
              child: CssText(
                f
                    ? 'このスマホで使うには、リングとつなぎ直してね。\n同じリングなら、名前もそのまま使えるよ。'
                    : 'このスマホで使うには、リングとつなぎ直してください。同じリングなら、名前もそのまま使えます。',
                style: DText.s13w400h20.tint(look.dim),
              ),
            ),
            const SizedBox(height: DSpace.s12),
            const Spacer(),
            const SizedBox(height: _prototypeLinksSpace),
            OnbPill('リングとつなぐ', onTap: onConnect),
          ],
        ),
      ),
    );
  }
}
