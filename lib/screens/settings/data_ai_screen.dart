import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../ring/ring_device.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import '../../widgets/nav.dart';
import '../../widgets/sub_page.dart';
import '../detail/metrics.dart';
import '../sleep_range_views.dart' show SyncCount;

/// データと AI 連携: the user's data is theirs. Phase 1 offers a text
/// summary to paste into their own AI; health-store sync and the MCP
/// connection are shown as 準備中.
class DataAiScreen extends StatelessWidget {
  const DataAiScreen({super.key, required this.ring, required this.today});
  final RingDevice ring;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    // A sync that ends while the page is open is read in.
    return SyncCount(ring: ring, builder: _page);
  }

  Widget _page(BuildContext context, int synced) {
    final ios = Theme.of(context).platform == TargetPlatform.iOS;
    return FutureBuilder<List<DayMetrics>>(
      future: loadMetrics(ring, today, 30),
      builder: (context, snap) {
        final text = snap.hasData ? aiSummary(snap.data!) : '';
        return SubPage(
          title: 'データと AI 連携',
          children: [
            CardBox(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      '自分の AI に相談する',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      '直近 30 日の記録を文章にしてコピーします。',
                      style: TextStyle(fontSize: 13, color: Tk.grey1),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Tk.ground,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        snap.hasData && text.isEmpty ? 'まだ記録がありません' : text,
                        key: const ValueKey('ai-summary'),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.5,
                          color: Tk.grey1,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    PillButton(
                      'コピー',
                      onTap: () async {
                        if (text.isEmpty) {
                          if (snap.hasData) showToast(context, 'まだ記録がありません');
                          return;
                        }
                        await Clipboard.setData(ClipboardData(text: text));
                        if (context.mounted) showToast(context, 'コピーしました');
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            RowGroup([
              ListRow(
                icon: Icons.favorite_border,
                label: ios ? 'Apple ヘルスケアに保存' : 'ヘルスコネクトに保存',
                trailing: const _Soon(),
              ),
              const ListRow(
                key: ValueKey('mcp-row'),
                icon: Icons.auto_awesome_outlined,
                label: '自分の AI とつなぐ（MCP）',
                trailing: _Soon(),
              ),
            ]),
          ],
        );
      },
    );
  }
}

class _Soon extends StatelessWidget {
  const _Soon();

  @override
  Widget build(BuildContext context) =>
      const Text('準備中', style: TextStyle(fontSize: 15, color: Tk.grey2));
}

/// Plain Japanese summary of the last days, made to paste into an AI chat.
String aiSummary(List<DayMetrics> days) {
  if (days.isEmpty) return '';
  final f = days.first.day, l = days.last.day;
  final parts = <String>[];
  final sleep = average(days.map((d) => d.sleepMin));
  if (sleep != null) {
    final m = sleep.round();
    parts.add('平均睡眠 ${m ~/ 60}時間${m % 60}分');
  }
  // Bedtimes as minutes after 18:00 so that 23:50 and 0:10 sit together.
  final beds = [
    for (final d in days)
      if (d.bedtime != null)
        ((d.bedtime!.hour * 60 + d.bedtime!.minute) - 18 * 60) % (24 * 60),
  ];
  if (beds.isNotEmpty) {
    final avg = average(beds)!;
    final sd = math.sqrt(
      beds.map((b) => (b - avg) * (b - avg)).reduce((a, b) => a + b) /
          beds.length,
    );
    final t = (avg.round() + 18 * 60) % (24 * 60);
    parts.add(
      '就寝 ${t ~/ 60}:${(t % 60).toString().padLeft(2, '0')}'
      ' (±${sd.round()}分)',
    );
  }
  final rhr = average(days.map((d) => d.rhr));
  if (rhr != null) parts.add('安静時心拍数 ${rhr.round()} bpm');
  final hrv = average(days.map((d) => d.hrv));
  if (hrv != null) parts.add('HRV ${hrv.round()} ms');
  final steps = average(days.map((d) => d.steps));
  if (steps != null) parts.add('1日平均 ${grouped(steps.round())} 歩');
  if (parts.isEmpty) return '';
  return '${f.month}/${f.day}〜${l.month}/${l.day} の記録 (参考値): '
      '${parts.join('、')}。';
}
