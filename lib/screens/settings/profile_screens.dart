import 'package:material_ui/material_ui.dart';

import '../../profile.dart';
import '../../theme/tokens.dart';
import '../../widgets/confirm.dart';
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

/// アカウント: how she signed in, ログアウト and アカウントを削除. Sign-in is
/// local for now, so the account is what this phone keeps.
class AccountScreen extends StatefulWidget {
  const AccountScreen({
    super.key,
    required this.profile,
    this.onSignOut,
    this.onDelete,
  });
  final Profile profile;

  /// Done by the app, which shows the setup again afterwards. [onDelete]
  /// throws when something could not be removed.
  final Future<void> Function()? onSignOut, onDelete;

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  bool _busy = false;

  Future<void> _signOut() async {
    if (_busy) return;
    final yes = await confirmAction(
      context,
      title: 'ログアウトしますか？',
      note: 'リングとの接続を解除します。\n記録はこのスマホに残ります。',
      yes: 'ログアウト',
    );
    if (yes) await _run(widget.onSignOut, 'ログアウトできませんでした');
  }

  Future<void> _delete() async {
    if (_busy) return;
    final yes = await confirmAction(
      context,
      title: 'アカウントを削除しますか？',
      note: '記録と設定をすべて消します。\n元に戻せません。',
      yes: '削除する',
      destructive: true,
    );
    if (yes) await _run(widget.onDelete, '削除できませんでした');
  }

  Future<void> _run(Future<void> Function()? action, String failed) async {
    if (_busy || action == null) return;
    _busy = true;
    try {
      await action();
    } catch (e) {
      debugPrint('account: $e');
      if (mounted) showToast(context, failed);
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) => SubPage(
        title: 'アカウント',
        children: [
          RowGroup([
            ListRow(
              label: 'ログイン方法',
              trailing: Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Text(widget.profile.signIn?.label ?? '未ログイン',
                    style: const TextStyle(fontSize: 15, color: Tk.grey1)),
              ),
            ),
          ]),
          const SizedBox(height: 12),
          RowGroup([
            ListRow(
              key: const ValueKey('sign-out'),
              label: 'ログアウト',
              trailing: const ValueChevron(null),
              onTap: _signOut,
            ),
            ListRow(
              key: const ValueKey('delete-account'),
              label: 'アカウントを削除',
              trailing: const ValueChevron(null),
              onTap: _delete,
            ),
          ]),
        ],
      );
}
