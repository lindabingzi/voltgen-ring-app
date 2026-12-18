import 'package:material_ui/material_ui.dart';

import '../../profile.dart';
import '../../theme/tokens.dart';
import '../../widgets/sub_page.dart';

extension HealthConsentText on Profile {
  String get consentLabel => healthConsent ? '同意済み' : '未同意';
}

/// 健康データの利用: gives or takes back the consent asked at setup.
class HealthConsentScreen extends StatelessWidget {
  const HealthConsentScreen({super.key, required this.profile});
  final Profile profile;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: profile,
    builder: (context, _) => SubPage(
      title: '健康データの利用',
      children: [
        RowGroup([
          ListRow(
            key: const ValueKey('health-consent'),
            label: '保存と分析に同意',
            trailing: Switch(
              value: profile.healthConsent,
              onChanged: profile.setHealthConsent,
              activeTrackColor: Tk.ink,
              activeThumbColor: Colors.white,
              inactiveTrackColor: Tk.line,
              inactiveThumbColor: Colors.white,
              trackOutlineColor: const WidgetStatePropertyAll(
                Colors.transparent,
              ),
            ),
            onTap: () => profile.setHealthConsent(!profile.healthConsent),
          ),
        ]),
        const FootNote('同意しない場合、記録はこのスマホにだけ残ります。'),
      ],
    ),
  );
}
