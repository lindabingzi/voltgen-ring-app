import 'package:material_ui/material_ui.dart';

import '../../../theme/design_tokens.g.dart';
import '../../widgets/me_icons.dart';
import '../../widgets/me_settings.dart';

/// つながらないとき (design: Help, FHelp).
class HelpView extends StatelessWidget {
  const HelpView({
    super.key,
    required this.ringName,
    this.female = false,
    this.onBack,
    this.onContact,
  });
  final String ringName;

  /// Plum colours and friendly copy (design: FHelp).
  final bool female;
  final VoidCallback? onBack;

  /// お問い合わせ
  final VoidCallback? onContact;

  @override
  Widget build(BuildContext context) => MePage(
    title: 'つながらないとき',
    female: female,
    onBack: onBack,
    children: [
      MeLede(female ? 'あわてなくて大丈夫。\n上から順に試してみてね。' : '上から順に試してください。'),
      MeGroup(
        items: [
          const MeItem('Bluetooth がオンか確認する', icon: MeIcon.bluetooth),
          MeItem('$ringNameを充電ケースに 3 秒戻す', icon: MeIcon.battery),
          const MeItem('スマホから 1m 以内に置く', icon: MeIcon.ringRow),
          const MeItem('アプリを再起動する', icon: MeIcon.refresh),
        ],
      ),
      MeNote(
        female
            ? '$ringNameは約 7 日分の記録を覚えているよ。\nその間につながれば、記録はなくならないよ。'
            : '$ringNameは約 7 日分の記録を覚えています。その間につながれば、記録は失われません。',
        strong: true,
      ),
      const Spacer(),
      MePillButton(
        label: 'お問い合わせ',
        background: DColors.cFFFFFFFF,
        color: female ? MeLook.female.ink : MeLook.male.ink,
        onTap: onContact,
      ),
    ],
  );
}
