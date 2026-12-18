import 'package:material_ui/material_ui.dart';

import '../../theme/tokens.dart';
import '../../widgets/nav.dart';
import '../../widgets/sub_page.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  static const steps = [
    'Bluetooth がオンか確認する',
    'リングを充電ケースに 3 秒戻す',
    'スマホから 1m 以内に置く',
    'アプリを再起動する',
  ];

  @override
  Widget build(BuildContext context) {
    return SubPage(
      title: 'ヘルプ',
      children: [
        const GroupLabel('つながらないとき'),
        RowGroup([
          for (var i = 0; i < steps.length; i++)
            ListRow(
              lead: Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: Tk.ground,
                  shape: BoxShape.circle,
                ),
                child: FittedBox(
                  child: Text(
                    '${i + 1}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              label: steps[i],
            ),
        ]),
        const FootNote('リングは数日分の記録を覚えています。その間につながれば、記録は失われません。'),
        const SizedBox(height: 28),
        PillButton('お問い合わせ', onTap: () => showToast(context, 'お問い合わせ窓口は準備中です')),
      ],
    );
  }
}
