import 'package:material_ui/material_ui.dart';

import '../../theme/tokens.dart';
import 'setup_flow.dart';
import 'setup_widgets.dart';

/// 完了: one instruction for tonight, then ホーム.
class DoneScreen extends StatelessWidget {
  const DoneScreen({super.key, required this.flow});
  final SetupFlow flow;

  @override
  Widget build(BuildContext context) {
    final paired = flow.ring != null;
    final name = flow.ringLabel;
    return SetupPage(
      actions: [Pill('ホームへ', onPressed: () => flow.finish(context))],
      children: [
        const SizedBox(height: 40),
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: Tk.ink,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check, color: Colors.white, size: 28),
          ),
        ),
        Heading(
          paired ? '$nameの準備が\nできました' : '設定が\nできました',
          lead: paired
              ? '今夜は$nameをつけたまま眠ってください。\n明日の朝、眠りをお伝えします。'
              : 'リングはマイページからつなげます。',
        ),
        if (paired) ...[
          const SizedBox(height: 24),
          // Saving to the phone's health store is not there yet (see
          // データと AI 連携): only what is really on is listed.
          const InfoRows([('心拍・血中酸素の自動測定', 'オン')]),
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 10, 4, 0),
            child: Text(
              'あとからマイページで変更できます',
              style: TextStyle(fontSize: 13, color: Tk.grey2),
            ),
          ),
        ],
        const Spacer(),
      ],
    );
  }
}
