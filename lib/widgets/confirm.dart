import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'nav.dart';

/// Asks before a running session is thrown away. True means discard.
Future<bool> confirmDiscard(BuildContext context) async {
  final yes = await showDialog<bool>(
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
            const Text(
              '記録を破棄しますか？',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: PillButton(
                    '破棄する',
                    dark: false,
                    onTap: () => Navigator.of(context).pop(true),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: PillButton(
                    '続ける',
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
  return yes ?? false;
}
