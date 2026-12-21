import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme/design_tokens.g.dart';
import '../ui/css.dart';
import '../ui/text.dart' show VText;
import '../ui/widgets/me_settings.dart';

/// A short line at the bottom of the screen for 3 seconds.
void showToast(BuildContext context, String text) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (context) => Positioned(
      left: 24,
      right: 24,
      bottom: 120,
      child: IgnorePointer(
        child: Semantics(
          liveRegion: true,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            decoration: BoxDecoration(
              color: DColors.cFF0A0A0C,
              borderRadius: BorderRadius.circular(DRadius.r20),
            ),
            child: CssText(
              text,
              textAlign: TextAlign.center,
              style: DText.s14w600.tint(DColors.cFFFFFFFF),
            ),
          ),
        ),
      ),
    ),
  );
  overlay.insert(entry);
  Timer(const Duration(seconds: 3), () {
    if (entry.mounted) entry.remove();
  });
}

/// Asks before something that cannot be taken back. True means [yes].
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  String? note,
  required String yes,
  String no = 'キャンセル',
  bool destructive = false,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => Dialog(
      backgroundColor: DColors.cFFFFFFFF,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(DRadius.r20),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CssText(
              title,
              textAlign: TextAlign.center,
              style: DText.s17w700.tint(DColors.cFF0A0A0C),
            ),
            if (note != null) ...[
              const SizedBox(height: 8),
              CssText(
                note,
                textAlign: TextAlign.center,
                style: DText.s13w400h20.tint(DColors.cFF6E6E73),
              ),
            ],
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: MePillButton(
                    label: yes,
                    background: DColors.cFFF5F5F7,
                    color: destructive ? DColors.cFFD92D20 : DColors.cFF0A0A0C,
                    onTap: () => Navigator.of(context).pop(true),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: MePillButton(
                    label: no,
                    background: DColors.cFF0A0A0C,
                    color: DColors.cFFFFFFFF,
                    onTap: () => Navigator.of(context).pop(false),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  return ok ?? false;
}

Future<bool> confirmDiscard(BuildContext context) =>
    confirmAction(context, title: '記録を破棄しますか？', yes: '破棄する', no: '続ける');

Future<bool> confirmForget(BuildContext context) =>
    confirmAction(context, title: 'リングを外しますか？', yes: '外す');
