import 'package:material_ui/material_ui.dart';

/// Root of every rebuilt page.
///
/// Paints the page colour over the whole screen, so nothing of the host's
/// surface shows below short content, and resets text tracking to the
/// prototype's (CSS `letter-spacing: normal`): the Material theme's body text
/// adds 0.25, which widens lines by 2–5% and moves line breaks.
class VPage extends StatelessWidget {
  const VPage({super.key, this.color, required this.child});

  /// Page background; none leaves painting (and sizing) to [child].
  final Color? color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final text = DefaultTextStyle.merge(
      style: const TextStyle(letterSpacing: 0),
      child: child,
    );
    final c = color;
    if (c == null) return text;
    return ColoredBox(
      color: c,
      child: SizedBox.expand(child: text),
    );
  }
}
