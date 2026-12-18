import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import '../../widgets/sub_page.dart';

/// Where questions go. One place to change it.
const supportEmail = 'support@voltgen.jp';

/// Opens the phone's mail app. False when there is none.
typedef OpenMail = Future<bool> Function(Uri mail);

Future<bool> _launch(Uri mail) async {
  try {
    return await launchUrl(mail);
  } catch (_) {
    return false;
  }
}

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key, this.openMail = _launch});

  final OpenMail openMail;

  static const steps = [
    'Bluetooth がオンか確認する',
    'リングを充電ケースに 3 秒戻す',
    'スマホから 1m 以内に置く',
    'アプリを再起動する',
  ];

  static final mail = Uri(
    scheme: 'mailto',
    path: supportEmail,
    query: 'subject=${Uri.encodeComponent('VOLTGEN アプリのお問い合わせ')}',
  );

  Future<void> _contact(BuildContext context) async {
    if (await openMail(mail)) return;
    // No mail app: hand her the address instead.
    await Clipboard.setData(const ClipboardData(text: supportEmail));
    if (context.mounted) showToast(context, 'メールアドレスをコピーしました');
  }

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
        const GroupLabel('お問い合わせ'),
        RowGroup([
          ListRow(
            key: const ValueKey('help-mail'),
            label: 'メールで問い合わせる',
            sub: supportEmail,
            trailing: const Chevron(),
            onTap: () => _contact(context),
          ),
        ]),
      ],
    );
  }
}
