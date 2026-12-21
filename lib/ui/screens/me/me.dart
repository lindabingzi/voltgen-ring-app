import 'package:material_ui/material_ui.dart';

import '../../../theme/design_tokens.g.dart';
import '../../text.dart';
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
}

/// The マイページ tab (design: Me).
class MeView extends StatelessWidget {
  const MeView({super.key, required this.data, this.onOpen, this.onTab});
  final MeData data;

  /// Called with the design screen to go to (Ring, Monitoring,
  /// NotifySettings, DataAI, Login, Gender, Help).
  final ValueChanged<String>? onOpen;
  final ValueChanged<VTab>? onTab;

  @override
  Widget build(BuildContext context) {
    void open(String s) => onOpen?.call(s);
    const gap = SizedBox(height: 12);
    return MeTextReset(
      child: ColoredBox(
        color: DColors.cFFF5F5F7,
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
            VTabBar(current: VTab.me, onTap: onTab ?? (_) {}),
          ],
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
  Widget build(BuildContext context) => Semantics(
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
                color: DColors.cFFF5F5F7,
                borderRadius: BorderRadius.circular(DRadius.r26),
              ),
              child: const MeIconView(
                MeIcon.ring,
                size: 28,
                color: DColors.cFF0A0A0C,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      text: data.ringName,
                      children: [
                        const WidgetSpan(child: SizedBox(width: 8)),
                        TextSpan(
                          text: data.ringId,
                          style: DText.s13w500.tint(DColors.cFFA1A1A6),
                        ),
                      ],
                    ),
                    style: DText.s17w600.tint(DColors.cFF0A0A0C),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: data.connected
                              ? DColors.cFF0A0A0C
                              : DColors.cFFC7C7CC,
                          borderRadius: BorderRadius.circular(DRadius.r4),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          data.status,
                          style: DText.s13w400.tint(DColors.cFF6E6E73),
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
                Text(
                  '${data.battery}%',
                  style: DText.s20w600.numeric.tint(DColors.cFF0A0A0C),
                ),
                const SizedBox(height: 2),
                Text(
                  data.batteryLeft,
                  style: DText.s12w400.tint(DColors.cFFA1A1A6),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
