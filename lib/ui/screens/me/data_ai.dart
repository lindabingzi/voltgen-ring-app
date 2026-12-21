import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../theme/design_tokens.g.dart';
import '../../text.dart';
import '../../widgets/me_icons.dart';
import '../../widgets/me_settings.dart';

/// データと AI 連携 (design: DataAI).
class DataAIData {
  const DataAIData({required this.summary, required this.appleHealth});

  /// The text that コピー puts on the clipboard (shown as a preview).
  final String summary;
  final bool appleHealth;
}

class DataAIView extends StatefulWidget {
  const DataAIView({
    super.key,
    required this.data,
    this.onBack,
    this.onCopied,
    this.onShare,
    this.onAppleHealth,
  });
  final DataAIData data;
  final VoidCallback? onBack;

  /// After the summary was copied to the clipboard.
  final VoidCallback? onCopied;

  /// 共有: hand the summary to the share sheet.
  final ValueChanged<String>? onShare;
  final ValueChanged<bool>? onAppleHealth;

  @override
  State<DataAIView> createState() => _DataAIViewState();
}

class _DataAIViewState extends State<DataAIView> {
  late bool _health = widget.data.appleHealth;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.data.summary));
    widget.onCopied?.call();
  }

  @override
  Widget build(BuildContext context) => MePage(
    title: 'データと AI 連携',
    onBack: widget.onBack,
    children: [
      const MeLede('あなたのデータは、あなたのものです。'),
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: DColors.cFFFFFFFF,
          borderRadius: BorderRadius.circular(DRadius.r20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('自分の AI に相談する', style: DText.s17w700.tint(DColors.cFF0A0A0C)),
            const SizedBox(height: 12),
            Text(
              '直近 30 日の睡眠・心拍・歩数を文章にまとめてコピーします。ChatGPT や Claude に貼り付けて質問できます。',
              style: DText.s14w400h21.tint(DColors.cFF6E6E73),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: DColors.cFFF5F5F7,
                borderRadius: BorderRadius.circular(DRadius.r14),
              ),
              child: Text(
                widget.data.summary,
                style: DText.s12w400h19.tint(DColors.cFF6E6E73),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: MePillButton(
                    label: 'コピー',
                    icon: MeIcon.copy,
                    background: DColors.cFF0A0A0C,
                    color: DColors.cFFFFFFFF,
                    onTap: _copy,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: MePillButton(
                    label: '共有',
                    icon: MeIcon.share,
                    background: DColors.cFFF5F5F7,
                    color: DColors.cFF0A0A0C,
                    onTap: () => widget.onShare?.call(widget.data.summary),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      MeGroup(
        items: [
          MeItem(
            'Apple ヘルスケアに保存',
            icon: MeIcon.heart,
            trailing: MeTrailing.toggle,
            on: _health,
            onToggle: (v) {
              setState(() => _health = v);
              widget.onAppleHealth?.call(v);
            },
          ),
          const MeItem(
            '自分の AI とつなぐ（MCP）',
            icon: MeIcon.link,
            dimmed: true,
            chip: '準備中',
          ),
        ],
      ),
    ],
  );
}
