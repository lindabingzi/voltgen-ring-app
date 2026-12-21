import 'package:material_ui/material_ui.dart';

import '../../../theme/design_tokens.g.dart';
import '../../css.dart';
import '../../text.dart' hide CssText, CssLine, CssRun;
import '../../widgets/me_icons.dart';
import '../../widgets/me_settings.dart';

/// The ring's settings (design: Ring; the device is リング).
class RingData {
  const RingData({
    required this.name,
    required this.battery,
    required this.size,
    required this.firmware,
    required this.firmwareStatus,
    required this.gestures,
    required this.remoteShutter,
    required this.quietHours,
  });
  final String name;
  final int battery;

  /// Null when the ring does not say (shown —).
  final int? size;
  final String firmware;

  /// 最新です
  final String firmwareStatus;
  final bool gestures, remoteShutter;

  /// 23:00–7:00
  final String quietHours;
}

class RingView extends StatefulWidget {
  const RingView({
    super.key,
    required this.data,
    this.female = false,
    this.onBack,
    this.onOpen,
    this.onFind,
    this.onUnpair,
    this.onToggle,
  });
  final RingData data;

  /// Plum colours (design: FRing).
  final bool female;
  final VoidCallback? onBack;

  /// Called with the design screen to go to (OnbName, QuietHours).
  final ValueChanged<String>? onOpen;

  /// 光らせる: make the ring blink.
  final VoidCallback? onFind;

  /// ペアリングを解除
  final VoidCallback? onUnpair;

  /// A switch changed: ('gestures' | 'remoteShutter', value).
  final void Function(String key, bool value)? onToggle;

  @override
  State<RingView> createState() => _RingViewState();
}

class _RingViewState extends State<RingView> {
  late bool _gestures = widget.data.gestures;
  late bool _shutter = widget.data.remoteShutter;

  Widget _stat(MeLook look, String label, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      CssText(label, style: DText.s12w600.tint(look.dim)),
      const SizedBox(height: 4),
      CssText(
        value,
        maxLines: 1,
        style: DText.s22w600.numeric
            .copyWith(letterSpacing: -0.22)
            .tint(look.ink),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final look = widget.female ? MeLook.female : MeLook.male;
    return MePage(
      title: d.name,
      female: widget.female,
      onBack: widget.onBack,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: DColors.cFFFFFFFF,
            borderRadius: BorderRadius.circular(DRadius.r20),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _stat(look, 'バッテリー', '${d.battery}%')),
              const SizedBox(width: 8),
              Expanded(child: _stat(look, 'サイズ', d.size?.toString() ?? '—')),
              const SizedBox(width: 8),
              Expanded(child: _stat(look, 'ファームウェア', d.firmware)),
            ],
          ),
        ),
        MeGroup(
          items: [
            MeItem('ファームウェア更新', icon: MeIcon.refresh, value: d.firmwareStatus),
            MeItem(
              '${d.name}を探す',
              icon: MeIcon.ringRow,
              value: '光らせる',
              onTap: widget.onFind,
            ),
            MeItem(
              '名前',
              icon: MeIcon.pencil,
              value: d.name,
              trailing: MeTrailing.chevron,
              onTap: () => widget.onOpen?.call('OnbName'),
            ),
          ],
        ),
        MeGroup(
          items: [
            MeItem(
              'ジェスチャー操作',
              subtitle: '${d.name}をタップして音楽・カメラを操作',
              trailing: MeTrailing.toggle,
              on: _gestures,
              onToggle: (v) {
                setState(() => _gestures = v);
                widget.onToggle?.call('gestures', v);
              },
            ),
            MeItem(
              'リモート撮影',
              subtitle: 'タップでシャッターを切る',
              trailing: MeTrailing.toggle,
              on: _shutter,
              onToggle: (v) {
                setState(() => _shutter = v);
                widget.onToggle?.call('remoteShutter', v);
              },
            ),
            MeItem(
              'おやすみモード',
              value: d.quietHours,
              trailing: MeTrailing.chevron,
              onTap: () => widget.onOpen?.call('QuietHours'),
            ),
          ],
        ),
        MePillButton(
          label: 'ペアリングを解除',
          background: DColors.cFFFFFFFF,
          color: DColors.cFFD92D20,
          onTap: widget.onUnpair,
        ),
      ],
    );
  }
}
