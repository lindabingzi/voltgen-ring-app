import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

class Chevron extends StatelessWidget {
  const Chevron({super.key, this.color = Tk.grey3});
  final Color color;

  @override
  Widget build(BuildContext context) =>
      Icon(Icons.chevron_right, size: 20, color: color);
}

/// White rounded card that clips its children.
class CardBox extends StatelessWidget {
  const CardBox({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(Tk.rCard),
        child: ColoredBox(color: Tk.card, child: child),
      );
}

/// Date shown as the title of a tab root page.
class TabDate extends StatelessWidget {
  const TabDate(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 0, 12),
        child: SizedBox(
          height: 28,
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(text,
                style:
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          ),
        ),
      );
}
