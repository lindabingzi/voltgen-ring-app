import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Going one level down: a light slide from the right, 0.34s.
Route<T> pushRoute<T>(Widget page) => PageRouteBuilder<T>(
  transitionDuration: Tk.push,
  reverseTransitionDuration: Tk.push,
  pageBuilder: (_, _, _) => page,
  transitionsBuilder: (context, a, _, child) {
    // Reduced motion: the page is simply there, no slide or fade.
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final c = CurvedAnimation(parent: a, curve: Tk.pushCurve);
    return FadeTransition(
      opacity: c,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(.06, 0),
          end: Offset.zero,
        ).animate(c),
        child: child,
      ),
    );
  },
);

/// Full-screen flows (workout, breathing) fade in, 0.3s.
Route<T> fadeRoute<T>(Widget page) => PageRouteBuilder<T>(
  transitionDuration: const Duration(milliseconds: 300),
  reverseTransitionDuration: const Duration(milliseconds: 300),
  pageBuilder: (_, _, _) => page,
  transitionsBuilder: (context, a, _, child) =>
      MediaQuery.disableAnimationsOf(context)
          ? child
          : FadeTransition(opacity: a, child: child),
);

/// Opens a session (walk, breathing) from its start page. A session
/// that ends replaces itself with its result; the start page then goes
/// too, so 閉じる on the result leaves the flow, as after 運動を記録.
/// Left early with back, the start page stays.
Future<void> openSession(BuildContext context, Widget session) async {
  final nav = Navigator.of(context);
  final start = ModalRoute.of(context);
  await nav.push<void>(fadeRoute<void>(session));
  if (start != null && start.isActive && !start.isCurrent && !start.isFirst) {
    nav.removeRoute(start);
  }
}

class BackCircle extends StatelessWidget {
  const BackCircle({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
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
              color: Tk.card,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.chevron_left, size: 22, color: Tk.ink),
          ),
        ),
      ),
    ),
  );
}

class PillButton extends StatelessWidget {
  const PillButton(
    this.label, {
    super.key,
    required this.onTap,
    this.dark = true,
    this.labelColor,
  });
  final String label;
  final VoidCallback onTap;
  final bool dark;

  /// Overrides the label colour, such as [Tk.destructive].
  final Color? labelColor;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        height: 52,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: dark ? Tk.ink : Tk.card,
          borderRadius: BorderRadius.circular(26),
        ),
        // Shrinks instead of breaking with large text, as [Pill] does.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            maxLines: 1,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: labelColor ?? (dark ? Colors.white : Tk.ink),
            ),
          ),
        ),
      ),
    ),
  );
}
