import 'package:material_ui/material_ui.dart';

import '../../theme/design_tokens.g.dart';

/// Which version of a screen is shown: the default one or the female one
/// (design F*: plum colours, friendlier copy). Views put this above their
/// cards so that shared widgets can pick their colours and sizes.
class ShLook extends InheritedWidget {
  const ShLook({super.key, required this.female, required super.child});
  final bool female;

  /// True below a female view.
  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShLook>()?.female ?? false;

  @override
  bool updateShouldNotify(ShLook old) => old.female != female;
}

extension ShLookPick on BuildContext {
  /// True below a female view.
  bool get female => ShLook.of(this);

  /// [male] in default views, [female] in female views.
  T fm<T>(T male, T female) => ShLook.of(this) ? female : male;
}

/// Background of the dark hero cards: navy at CSS 160deg, plum at 155deg
/// in female views.
LinearGradient shHeroGradient(bool female) => female
    ? const LinearGradient(
        begin: Alignment(-0.42, -0.91),
        end: Alignment(0.42, 0.91),
        colors: [DFColors.cFF4C2C47, DFColors.cFF33203A],
      )
    : const LinearGradient(
        begin: Alignment(-0.34, -0.94),
        end: Alignment(0.34, 0.94),
        colors: [DColors.cFF2F4C82, DColors.cFF1C2E5C],
      );

/// The colours that only change tone between the default and the female
/// look (grey → plum).
class ShInk {
  const ShInk._({
    required this.ink,
    required this.sub,
    required this.faint,
    required this.unit,
    required this.chevron,
    required this.line,
    required this.page,
    required this.soft,
  });

  static const male = ShInk._(
    ink: DColors.cFF0A0A0C,
    sub: DColors.cFF6E6E73,
    faint: DColors.cFFA1A1A6,
    unit: DColors.cFF8E8E93,
    chevron: DColors.cFFC7C7CC,
    line: DColors.cFFE8E8ED,
    page: DColors.cFFF5F5F7,
    soft: DColors.cFFF0F0F3,
  );

  static const female = ShInk._(
    ink: DFColors.cFF33262B,
    sub: DFColors.cFF7B6A70,
    faint: DFColors.cFFA89AA0,
    unit: DFColors.cFF9A9AA2,
    chevron: DFColors.cFFD8C8CE,
    line: DFColors.cFFEFE3DE,
    page: DFColors.cFFFAF3EF,
    soft: DFColors.cFFF2E8E4,
  );

  static ShInk of(BuildContext context) => ShLook.of(context) ? female : male;

  /// Text (#0A0A0C), secondary text (#6E6E73), tertiary text (#A1A1A6),
  /// small units after numbers (#8E8E93).
  final Color ink, sub, faint, unit;

  /// Chevrons and disabled arrows (#C7C7CC), hairlines (#E8E8ED).
  final Color chevron, line;

  /// Page background (#F5F5F7), soft icon discs (#F0F0F3).
  final Color page, soft;
}
