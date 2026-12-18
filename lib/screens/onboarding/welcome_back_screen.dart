import 'package:material_ui/material_ui.dart';

import '../../theme/tokens.dart';
import 'setup_flow.dart';
import 'setup_services.dart';
import 'setup_widgets.dart';

/// おかえりなさい: the account already exists. Show what carried over,
/// then reconnect the ring on this phone.
class WelcomeBackScreen extends StatelessWidget {
  const WelcomeBackScreen({super.key, required this.flow});
  final SetupFlow flow;

  @override
  Widget build(BuildContext context) {
    final a = flow.account!;
    final ring = a.ringName == null
        ? (a.ringSerial ?? '—')
        : '${a.ringName}（${a.ringSerial}）';
    return SetupPage(
      actions: [Pill('リングとつなぐ', onPressed: () => flow.reconnect(context))],
      children: [
        const SizedBox(height: 24),
        const Align(
          alignment: Alignment.centerLeft,
          child: RingMark(size: 56, fill: Tk.card),
        ),
        const Heading('おかえりなさい', lead: 'これまでの記録と設定を引き継ぎました。'),
        const SizedBox(height: 24),
        InfoRows([
          ('記録', '${a.recordDays} 日分'),
          ('前回のリング', ring),
          ('性別', a.gender == Gender.female ? '女性' : '男性'),
          ('健康データの利用', a.healthConsent ? '同意済み' : '未同意'),
        ]),
        const SizedBox(height: 14),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            'このスマホでも、リングとつなぎ直してください。',
            style: TextStyle(fontSize: 13, height: 19 / 13, color: Tk.grey1),
          ),
        ),
        const Spacer(),
      ],
    );
  }
}
