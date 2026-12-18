import 'package:material_ui/material_ui.dart';

import '../../theme/tokens.dart';

/// Building blocks shared by every setup screen, so all steps keep one
/// layout: header at the top, actions pinned to the bottom.

const _h1 = TextStyle(
  fontSize: 28,
  height: 36 / 28,
  fontWeight: FontWeight.w700,
  color: Tk.ink,
);
const _lead = TextStyle(fontSize: 15, height: 23 / 15, color: Tk.grey1);

/// False once another page covers [context]'s page. Checked before a push
/// so that a second tap, or a slow answer, cannot open a page twice.
bool onTop(BuildContext context) => ModalRoute.of(context)?.isCurrent ?? true;

/// Push for sub-pages (login, code entry): slide in from the right.
Route<T> pushRoute<T>(Widget page) => PageRouteBuilder<T>(
  transitionDuration: Tk.push,
  reverseTransitionDuration: Tk.push,
  pageBuilder: (_, _, _) => page,
  transitionsBuilder: (_, a, _, child) {
    final t = CurvedAnimation(parent: a, curve: Tk.pushCurve);
    return FadeTransition(
      opacity: t,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(.06, 0),
          end: Offset.zero,
        ).animate(t),
        child: child,
      ),
    );
  },
);

/// Fade for the full-screen setup steps.
Route<T> fadeRoute<T>(Widget page) => PageRouteBuilder<T>(
  transitionDuration: Tk.flowFade,
  reverseTransitionDuration: Tk.flowFade,
  pageBuilder: (_, _, _) => page,
  transitionsBuilder: (_, a, _, child) =>
      FadeTransition(opacity: a, child: child),
);

class SetupPage extends StatelessWidget {
  const SetupPage({
    super.key,
    required this.children,
    this.actions = const [],
    this.top,
    this.dark = false,
  });

  final Widget? top;
  final List<Widget> children;
  final List<Widget> actions;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: dark ? Colors.black : Tk.ground,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ?top,
              Expanded(
                child: LayoutBuilder(
                  builder: (_, c) => SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: c.maxHeight),
                      child: IntrinsicHeight(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: children,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              ...actions,
            ],
          ),
        ),
      ),
    );
  }
}

/// Six thin bars plus "n / 6" above the title.
class StepBar extends StatelessWidget {
  const StepBar(this.step, {super.key, this.total = 6});
  final int step;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'ステップ $step / $total',
      child: Row(
        children: [
          for (var i = 1; i <= total; i++) ...[
            if (i > 1) const SizedBox(width: 6),
            Expanded(
              child: Container(
                height: 3,
                decoration: BoxDecoration(
                  color: i <= step ? Tk.ink : Tk.line,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Title block. [eyebrow] is the small grey line above (step or method).
class Heading extends StatelessWidget {
  const Heading(
    this.title, {
    super.key,
    this.lead,
    this.eyebrow,
    this.readEyebrow = true,
  });
  final String title;
  final String? lead;
  final String? eyebrow;

  /// False when the eyebrow repeats what is read already (the step).
  final bool readEyebrow;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (eyebrow != null) ...[
            ExcludeSemantics(
              excluding: !readEyebrow,
              child: Text(
                eyebrow!,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Tk.grey2,
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          Semantics(header: true, child: Text(title, style: _h1)),
          if (lead != null) ...[
            const SizedBox(height: 10),
            Text(lead!, style: _lead),
          ],
        ],
      ),
    );
  }
}

class StepHeading extends StatelessWidget {
  const StepHeading(
    this.step,
    this.title, {
    super.key,
    this.lead,
    this.total = 6,
  });
  final int step;
  final int total;
  final String title;
  final String? lead;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      StepBar(step, total: total),
      // The bar says 「ステップ 2 / 6」; the grey 「2 / 6」 is not read again.
      Heading(title, lead: lead, eyebrow: '$step / $total', readEyebrow: false),
    ],
  );
}

enum PillStyle { dark, light, outline, line }

/// 52px capsule. [onPressed] null = disabled (30% opacity).
class Pill extends StatelessWidget {
  const Pill(
    this.label, {
    super.key,
    required this.onPressed,
    this.style = PillStyle.dark,
    this.icon,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final PillStyle style;
  final Widget? icon;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (style) {
      PillStyle.dark => (Tk.ink, Colors.white),
      PillStyle.light => (Colors.white, Tk.ink),
      PillStyle.outline => (Colors.white, Tk.ink),
      PillStyle.line => (Tk.lineGreen, Colors.white),
    };
    final enabled = onPressed != null && !busy;
    return Semantics(
      button: true,
      enabled: enabled,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? onPressed : null,
        child: AnimatedOpacity(
          duration: Tk.motion(context, Tk.tabFade),
          opacity: onPressed == null ? .3 : 1,
          child: Container(
            height: 52,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(26),
              border: style == PillStyle.outline
                  ? Border.all(color: Tk.grey3, width: 1)
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (busy)
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: fg),
                  )
                else ...[
                  if (icon != null) ...[
                    IconTheme(
                      data: IconThemeData(color: fg, size: 20),
                      child: icon!,
                    ),
                    const SizedBox(width: 10),
                  ],
                  // Shrinks instead of overflowing with large text on a
                  // narrow phone.
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: fg,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 44px text button under a pill ("あとで", "同意せずに進む").
class QuietButton extends StatelessWidget {
  const QuietButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.color = Tk.grey1,
  });
  final String label;
  final VoidCallback? onPressed;
  final Color color;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onPressed,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Center(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: color,
            ),
          ),
        ),
      ),
    ),
  );
}

/// Round white back button plus an optional キャンセル on the right.
class TopBar extends StatelessWidget {
  const TopBar({super.key, this.onCancel});
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: Row(
        children: [
          Semantics(
            button: true,
            label: '戻る',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(context).maybePop(),
              // 44 pt to touch around the 36 pt circle.
              child: SizedBox(
                width: 44,
                height: 44,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.chevron_left,
                      size: 22,
                      color: Tk.ink,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const Spacer(),
          if (onCancel != null) QuietButton('キャンセル', onPressed: onCancel),
        ],
      ),
    );
  }
}

/// Small centred grey note under the actions.
class FootNote extends StatelessWidget {
  const FootNote(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 12, height: 18 / 12, color: Tk.grey1),
    ),
  );
}

/// White card holding label / value rows of equal height. A row grows
/// only when its text does not fit one line (narrow phone, large text):
/// nothing is cut off.
class InfoRows extends StatelessWidget {
  const InfoRows(this.rows, {super.key});
  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      decoration: BoxDecoration(
        color: Tk.card,
        borderRadius: BorderRadius.circular(Tk.rCard),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++)
            Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 50),
              padding: const EdgeInsets.symmetric(vertical: 8),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                border: i == 0
                    ? null
                    : const Border(top: BorderSide(color: Tk.line, width: .5)),
              ),
              // The value moves under the label when both do not fit.
              // Read as one: 「記録 289 日分」.
              child: MergeSemantics(
                child: SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 2,
                  children: [
                    Text(
                      rows[i].$1,
                      style: const TextStyle(fontSize: 15, color: Tk.ink),
                    ),
                    Text(
                      rows[i].$2,
                      style: const TextStyle(fontSize: 15, color: Tk.grey1),
                    ),
                  ],
                ),
              ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Circle with the outline of a ring, used on several steps.
class RingMark extends StatelessWidget {
  const RingMark({super.key, this.size = 44, this.fill = Tk.ground});
  final double size;
  final Color fill;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: fill, shape: BoxShape.circle),
    child: Center(
      child: Container(
        width: size * .45,
        height: size * .45,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Tk.ink, width: size / 18),
        ),
      ),
    ),
  );
}
