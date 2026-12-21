import 'package:material_ui/material_ui.dart';

import '../../../theme/design_tokens.g.dart';
import '../../css.dart';
import '../../text.dart' hide CssText, CssLine, CssRun;
import '../../widgets/me_icons.dart';
import '../../widgets/me_settings.dart';
import '../../widgets/tab_bar.dart';

/// What マイページ shows (design: Me).
class MeData {
  const MeData({
    required this.ringName,
    required this.ringId,
    required this.status,
    required this.battery,
    required this.batteryLeft,
    required this.account,
    required this.gender,
    this.connected = true,
    this.cycleDay,
  });

  /// ルナ, A1F3
  final String ringName, ringId;

  /// 接続中 ・ 3分前に同期
  final String status;
  final int battery;

  /// あと約 4 日
  final String batteryLeft;

  /// 未ログイン, 男性
  final String account, gender;
  final bool connected;

  /// 11 日目: shown as the 生理周期 row (female only).
  final String? cycleDay;
}

/// The マイページ tab (design: Me, female: FMe).
class MeView extends StatelessWidget {
  const MeView({
    super.key,
    required this.data,
    this.female = false,
    this.onOpen,
    this.onTab,
  });
  final MeData data;
  final bool female;

  /// Called with the design screen to go to (Ring, Monitoring, Cycle,
  /// NotifySettings, DataAI, Login, Gender, Help).
  final ValueChanged<String>? onOpen;
  final ValueChanged<VTab>? onTab;

  @override
  Widget build(BuildContext context) {
    void open(String s) => onOpen?.call(s);
    const gap = SizedBox(height: 12);
    final cycleDay = data.cycleDay;
    return MeLookScope(
      female: female,
      child: MeTextReset(
        child: ColoredBox(
          color: female ? MeLook.female.background : MeLook.male.background,
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 62, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _RingCard(data: data, onTap: () => open('Ring')),
                      gap,
                      MeGroup(
                        items: [
                          MeItem(
                            '健康モニタリング',
                            icon: MeIcon.heart,
                            trailing: MeTrailing.chevron,
                            onTap: () => open('Monitoring'),
                          ),
                          if (cycleDay != null)
                            MeItem(
                              '生理周期',
                              icon: MeIcon.cycle,
                              iconAccent: true,
                              value: cycleDay,
                              trailing: MeTrailing.chevron,
                              onTap: () => open('Cycle'),
                            ),
                          MeItem(
                            '通知',
                            icon: MeIcon.bell,
                            trailing: MeTrailing.chevron,
                            onTap: () => open('NotifySettings'),
                          ),
                          MeItem(
                            '${data.ringName}の操作',
                            icon: MeIcon.hand,
                            trailing: MeTrailing.chevron,
                            onTap: () => open('Ring'),
                          ),
                        ],
                      ),
                      gap,
                      MeGroup(
                        items: [
                          MeItem(
                            'データと AI 連携',
                            icon: MeIcon.sparkle,
                            trailing: MeTrailing.chevron,
                            onTap: () => open('DataAI'),
                          ),
                          MeItem(
                            'アカウント',
                            icon: MeIcon.person,
                            value: data.account,
                            trailing: MeTrailing.chevron,
                            onTap: () => open('Login'),
                          ),
                          MeItem(
                            '性別',
                            icon: MeIcon.idCard,
                            value: data.gender,
                            trailing: MeTrailing.chevron,
                            onTap: () => open('Gender'),
                          ),
                        ],
                      ),
                      gap,
                      MeGroup(
                        items: [
                          MeItem(
                            'ヘルプ・お問い合わせ',
                            icon: MeIcon.info,
                            trailing: MeTrailing.chevron,
                            onTap: () => open('Help'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              VTabBar(current: VTab.me, female: female, onTap: onTab ?? (_) {}),
            ],
          ),
        ),
      ),
    );
  }
}

class _RingCard extends StatelessWidget {
  const _RingCard({required this.data, this.onTap});
  final MeData data;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final look = MeLook.of(context);
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          decoration: BoxDecoration(
            color: DColors.cFFFFFFFF,
            borderRadius: BorderRadius.circular(DRadius.r20),
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: look.badge,
                  borderRadius: BorderRadius.circular(DRadius.r26),
                ),
                child: MeIconView(MeIcon.ring, size: 28, color: look.ink),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CssText.rich(
                      TextSpan(
                        text: data.ringName,
                        children: [
                          const WidgetSpan(child: SizedBox(width: 8)),
                          TextSpan(
                            text: data.ringId,
                            style: DText.s13w500.tint(look.faint),
                          ),
                        ],
                      ),
                      style: DText.s17w600.tint(look.ink),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: data.connected ? look.dot : look.chevron,
                            borderRadius: BorderRadius.circular(DRadius.r4),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: CssText(
                            data.status,
                            style: DText.s13w400.tint(look.dim),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  CssText(
                    '${data.battery}%',
                    style: DText.s20w600.numeric.tint(look.ink),
                  ),
                  const SizedBox(height: 2),
                  CssText(
                    data.batteryLeft,
                    style: DText.s12w400.tint(look.faint),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
