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
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 28),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Semantics(
              container: true,
              header: true,
              child: Text(text,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w600)),
            ),
          ),
        ),
      );
}

/// A page body that fills the screen, with [Spacer]s in [child] working
/// as usual, and scrolls instead of overflowing when large text makes
/// it taller than the screen.
class FillScroll extends StatelessWidget {
  const FillScroll({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: IntrinsicHeight(child: child),
          ),
        ),
      );
}
