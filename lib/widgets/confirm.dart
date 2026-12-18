import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'nav.dart';

/// Asks before a running session is thrown away. True means discard.
Future<bool> confirmDiscard(BuildContext context) =>
    _confirm(context, '記録を破棄しますか？', yes: '破棄する', no: '続ける');

/// Asks before the ring is unpaired. True means unpair.
Future<bool> confirmForget(BuildContext context) =>
    _confirm(context, 'リングを外しますか？', yes: '外す', no: 'やめる');

Future<bool> _confirm(
  BuildContext context,
  String title, {
  required String yes,
  required String no,
}) async {
  final answer = await showDialog<bool>(
    context: context,
    builder: (context) => Dialog(
      backgroundColor: Tk.card,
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
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: PillButton(
                    yes,
                    dark: false,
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
  return answer ?? false;
}
