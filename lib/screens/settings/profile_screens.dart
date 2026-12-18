import 'package:material_ui/material_ui.dart';

import '../../profile.dart';
import '../../theme/tokens.dart';
import '../../widgets/sub_page.dart';
import '../onboarding/setup_services.dart';

/// 性別: changes the look and whether the cycle card shows.
class GenderSettingScreen extends StatelessWidget {
  const GenderSettingScreen({super.key, required this.profile});
  final Profile profile;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: profile,
        builder: (context, _) => SubPage(
          title: '性別',
          children: [
            RowGroup([
              for (final g in Gender.values)
                ListRow(
                  key: ValueKey('gender-${g.name}'),
                  label: g.label,
                  trailing: SizedBox(
                    width: 22,
                    child: g == profile.gender
                        ? const Icon(Icons.check, size: 20, color: Tk.ink)
                        : null,
                  ),
                  onTap: () => profile.setGender(g),
                ),
            ]),
          ],
        ),
      );
}

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key, required this.profile});
  final Profile profile;

  @override
  Widget build(BuildContext context) => SubPage(
        title: 'アカウント',
        children: [
          RowGroup([
            ListRow(
              label: 'ログイン方法',
              trailing: Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Text(profile.signIn?.label ?? '未ログイン',
                    style: const TextStyle(fontSize: 15, color: Tk.grey1)),
              ),
            ),
          ]),
        ],
      );
}
