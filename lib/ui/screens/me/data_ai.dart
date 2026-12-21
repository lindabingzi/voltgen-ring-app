import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../theme/design_tokens.g.dart';
import '../../css.dart';
import '../../text.dart' hide CssText, CssLine, CssRun;
import '../../widgets/me_icons.dart';
import '../../widgets/me_settings.dart';

/// データと AI 連携 (design: DataAI).
class DataAIData {
  const DataAIData({
    required this.summary,
    required this.appleHealth,
    this.includeCycle,
  });

  /// The text that コピー puts on the clipboard (shown as a preview).
  final String summary;
  final bool appleHealth;

  /// 生理周期も含める (female only; null hides the switch).
  final bool? includeCycle;
}

class DataAIView extends StatefulWidget {
  const DataAIView({
    super.key,
    required this.data,
    this.female = false,
    this.onBack,
    this.onCopied,
    this.onShare,
    this.onAppleHealth,
    this.onIncludeCycle,
  });
  final DataAIData data;

  /// Plum colours and friendly copy (design: FDataAI).
  final bool female;
  final VoidCallback? onBack;

  /// After the summary was copied to the clipboard.
  final VoidCallback? onCopied;

  /// 共有: hand the summary to the share sheet.
  final ValueChanged<String>? onShare;
  final ValueChanged<bool>? onAppleHealth;
  final ValueChanged<bool>? onIncludeCycle;

  @override
  State<DataAIView> createState() => _DataAIViewState();
}

class _DataAIViewState extends State<DataAIView> {
  late bool _health = widget.data.appleHealth;
  late bool? _cycle = widget.data.includeCycle;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.data.summary));
    widget.onCopied?.call();
  }

  Widget _cycleRow(MeLook look, bool on) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CssText('生理周期も含める', style: DText.s15w600h21.css.tint(look.ink)),
              const SizedBox(height: 2),
              CssText(
                'オフのあいだは、周期の記録は入らないよ',
                style: DText.s13w400h18.css.tint(look.dim),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        MeSwitch(
          value: on,
          label: '生理周期も含める',
          onChanged: (v) {
            setState(() => _cycle = v);
            widget.onIncludeCycle?.call(v);
          },
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final f = widget.female;
    final look = f ? MeLook.female : MeLook.male;
    final cycle = _cycle;
    return MePage(
      title: 'データと AI 連携',
      female: f,
      onBack: widget.onBack,
      children: [
        MeLede(f ? 'あなたのデータは、あなたのものだよ。' : 'あなたのデータは、あなたのものです。'),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: DColors.cFFFFFFFF,
            borderRadius: BorderRadius.circular(DRadius.r20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CssText('自分の AI に相談する', style: DText.s17w700.tint(look.ink)),
              const SizedBox(height: 12),
              CssText(
                f
                    ? '直近 30 日の眠り・心拍・歩数を文章にまとめてコピーするよ。ChatGPT や Claude に貼り付けて質問できるよ。'
                    : '直近 30 日の睡眠・心拍・歩数を文章にまとめてコピーします。ChatGPT や Claude に貼り付けて質問できます。',
                style: DText.s14w400h21.tint(look.dim),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: look.soft,
                  borderRadius: BorderRadius.circular(DRadius.r14),
                ),
                // A preview: two lines, as the design; コピー takes it all.
                child: CssText(
                  widget.data.summary,
                  style: DText.s12w400h19.tint(look.dim),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (cycle != null) ...[
                const SizedBox(height: 12),
                _cycleRow(look, cycle),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: MePillButton(
                      label: 'コピー',
                      icon: MeIcon.copy,
                      background: look.primary,
                      color: DColors.cFFFFFFFF,
                      onTap: _copy,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: MePillButton(
                      label: '共有',
                      icon: MeIcon.share,
                      background: look.soft,
                      color: look.ink,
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
}
