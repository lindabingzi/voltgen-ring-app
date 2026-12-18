import 'package:material_ui/material_ui.dart';

import '../ring/models.dart';
import '../ring/ring_device.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';

/// マイページ has no title: it starts with the ring card. Everything that
/// is not a daily highlight lives one level below here.
class MeScreen extends StatelessWidget {
  const MeScreen({super.key, required this.ring});
  final RingDevice ring;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          StreamBuilder<RingStatus>(
            stream: ring.status,
            builder: (_, s) => _RingCard(s.data),
          ),
          const SizedBox(height: 12),
          const _Group([
            _Item(Icons.favorite_border, '健康モニタリング'),
            _Item(Icons.notifications_none, '通知'),
            _Item(Icons.touch_app_outlined, 'リングの操作'),
          ]),
          const SizedBox(height: 12),
          const _Group([
            _Item(Icons.auto_awesome_outlined, 'データと AI 連携'),
            _Item(Icons.person_outline, 'アカウント', value: '未ログイン'),
            _Item(Icons.badge_outlined, '性別'),
          ]),
          const SizedBox(height: 12),
          const _Group([_Item(Icons.info_outline, 'ヘルプ・お問い合わせ')]),
        ],
      ),
    );
  }
}

class _RingCard extends StatelessWidget {
  const _RingCard(this.status);
  final RingStatus? status;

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
                  Text(s?.name ?? 'VOLTGEN スマートリング',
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
  final List<_Item> items;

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
  const _Item(this.icon, this.label, {this.value});
  final IconData icon;
  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 54,
        child: Row(children: [
          const SizedBox(width: 18),
          Icon(icon, size: 22, color: Tk.ink),
          const SizedBox(width: 14),
          Expanded(child: Text(label, style: const TextStyle(fontSize: 16))),
          if (value != null)
            Text(value!,
                style: const TextStyle(fontSize: 15, color: Tk.grey1)),
          const SizedBox(width: 4),
          const Chevron(),
          const SizedBox(width: 12),
        ]),
      );
}
