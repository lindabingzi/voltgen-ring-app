import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'nav.dart';

/// Asks before a running session is thrown away. True means discard.
Future<bool> confirmDiscard(BuildContext context) =>
    confirmAction(context, title: '記録を破棄しますか？', yes: '破棄する', no: '続ける');

/// Asks before the ring is unpaired. True means unpair.
Future<bool> confirmForget(BuildContext context) =>
    confirmAction(context, title: 'リングを外しますか？', yes: '外す');

/// Asks before something that cannot be taken back. True means [yes].
/// [note] is one short line on what happens. [destructive] paints [yes]
/// in [Tk.destructive]: only for erasing the account.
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
      backgroundColor: Tk.card,
      // Two five-character buttons side by side on a small phone.
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Tk.rCard),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            if (note != null) ...[
              const SizedBox(height: 8),
              Text(
                note,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: Tk.grey1,
                ),
              ),
            ],
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: PillButton(
                    yes,
                    dark: false,
                    labelColor: destructive ? Tk.destructive : null,
                    onTap: () => Navigator.of(context).pop(true),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: PillButton(
                    no,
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
