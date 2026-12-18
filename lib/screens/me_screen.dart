import 'package:material_ui/material_ui.dart';

import '../ring/models.dart';
import '../ring/ring_device.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import '../widgets/sub_page.dart';
import 'settings/data_ai_screen.dart';
import 'settings/health_consent_screen.dart';
import 'settings/help_screen.dart';
import 'settings/monitoring_screen.dart';
import 'settings/notify_screen.dart';
import 'settings/settings_state.dart';
import '../profile.dart';
import 'settings/profile_screens.dart';
import 'settings/ring_manage_screen.dart';
import 'onboarding/setup_services.dart';
import 'home_screen.dart' show jpDate;

/// マイページ: the date as title, as on every tab, then the ring card.
/// Everything that is not a daily highlight lives one level below here.
final _guest = Profile();

class MeScreen extends StatelessWidget {
  const MeScreen({
    super.key,
    required this.ring,
    this.today,
    this.settings,
    this.profile,
    this.onSignOut,
    this.onDelete,
    this.ringSetup,
    this.onForget,
    this.boundId,
  });
  final Profile? profile;

  /// Pairing outside the first-run setup; null where it is not available.
  final RingSetup? ringSetup;

  /// Unpairs the ring at the device level.
  final Future<void> Function()? onForget;

  /// The bound ring's id, asked by リング; null where there is no binding.
  final Future<String?> Function()? boundId;

  /// ログアウト and アカウントを削除, done by the app.
  final Future<void> Function()? onSignOut, onDelete;
  final RingDevice ring;
  final DateTime? today;
  final AppSettings? settings;

  @override
  Widget build(BuildContext context) {
    final st = settings ?? appSettings;
    final who = profile ?? _guest;
    void go(Widget page) => pushSub(context, page);
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          TabDate(jpDate(today ?? DateTime.now())),
          StreamBuilder<RingStatus>(
            stream: ring.status,
            builder: (_, s) => _RingCard(s.data, name: who.ringName),
          ),
          const SizedBox(height: 12),
          _Group([
            _Item(Icons.favorite_border, '健康モニタリング',
                onTap: () => go(MonitoringScreen(settings: st))),
            _Item(Icons.notifications_none, '通知',
                onTap: () => go(NotifyScreen(settings: st))),
            _Item(Icons.radio_button_unchecked, 'リング',
                onTap: () => go(RingManageScreen(
                    ring: ring,
                    profile: who,
                    setup: ringSetup,
                    onForget: onForget,
                    boundId: boundId))),
          ]),
          const SizedBox(height: 12),
          _Group([
            _Item(Icons.auto_awesome_outlined, 'データと AI 連携',
                onTap: () => go(DataAiScreen(
                    ring: ring, today: today ?? DateTime.now()))),
            ListenableBuilder(
              listenable: who,
              builder: (_, _) => _Item(
                  Icons.verified_user_outlined, '健康データの利用',
                  value: who.consentLabel,
                  onTap: () => go(HealthConsentScreen(profile: who))),
            ),
            ListenableBuilder(
              listenable: who,
              builder: (_, _) => _Item(Icons.person_outline, 'アカウント',
                  value: who.signIn?.label ?? '未ログイン',
                  onTap: () => go(AccountScreen(
                      profile: who,
                      onSignOut: onSignOut,
                      onDelete: onDelete))),
            ),
            ListenableBuilder(
              listenable: who,
              builder: (_, _) => _Item(Icons.badge_outlined, '性別',
                  value: who.gender?.label ?? '未設定',
                  onTap: () => go(GenderSettingScreen(profile: who))),
            ),
          ]),
          const SizedBox(height: 12),
          _Group([
            _Item(Icons.info_outline, 'ヘルプ',
                onTap: () => go(const HelpScreen())),
          ]),
        ],
      ),
    );
  }
}

class _RingCard extends StatelessWidget {
  const _RingCard(this.status, {this.name});
  final RingStatus? status;

  /// The name given at setup.
  final String? name;

  @override
  Widget build(BuildContext context) {
    final s = status;
    final linked = s != null && s.link != RingLink.disconnected;
    return CardBox(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                  color: Tk.ground, shape: BoxShape.circle),
              child: Center(
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Tk.ink, width: 2.4),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Unnamed: 「リング」, as on the done screen. The ring's
                  // own advertised name is a model code, not hers.
                  Text(name ?? 'リング',
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(linked ? '接続中' : '未接続',
                      style: const TextStyle(fontSize: 13, color: Tk.grey1)),
                ],
              ),
            ),
            if (s?.batteryPercent != null)
              Text('${s!.batteryPercent}%',
                  semanticsLabel: 'バッテリー ${s.batteryPercent}%',
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group(this.items);
  final List<Widget> items;

  @override
  Widget build(BuildContext context) => CardBox(
        child: Column(children: [
          for (var i = 0; i < items.length; i++)
            DecoratedBox(
              decoration: BoxDecoration(
                border: i == 0
                    ? null
                    : const Border(
                        top: BorderSide(color: Tk.line, width: .5)),
              ),
              child: items[i],
            ),
        ]),
      );
}

class _Item extends StatelessWidget {
  const _Item(this.icon, this.label, {this.value, this.onTap});

  final IconData icon;
  final String label;
  final String? value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: onTap != null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: _row(),
        ),
      );

  static const _labelStyle = TextStyle(fontSize: 16);

  /// Everything in a row but the two texts.
  static const _fixed = 18.0 + 22 + 14 + 4 + 20 + 12;

  // The row grows with large text instead of cutting it. The label
  // keeps one line while there is room; the value gives way first, but
  // never below 45 % of the text width, and ends in an ellipsis.
  Widget _row() => LayoutBuilder(
        builder: (context, box) {
          var valueMax = 0.0;
          if (value != null) {
            final label = TextPainter(
              text: TextSpan(
                  text: this.label,
                  style:
                      DefaultTextStyle.of(context).style.merge(_labelStyle)),
              textDirection: Directionality.of(context),
              textScaler: MediaQuery.textScalerOf(context),
              maxLines: 1,
            )..layout();
            final free = (box.maxWidth - _fixed).clamp(0.0, double.infinity);
            valueMax = (free - label.width).clamp(free * .45, free);
            label.dispose();
          }
          return ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 54),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(children: [
                const SizedBox(width: 18),
                Icon(icon, size: 22, color: Tk.ink),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: _labelStyle),
                ),
                if (value != null)
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: valueMax),
                      child: Text(value!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              const TextStyle(fontSize: 15, color: Tk.grey1)),
                    ),
                const SizedBox(width: 4),
                const Chevron(),
                const SizedBox(width: 12),
              ]),
            ),
          );
        },
      );
}
