import 'package:material_ui/material_ui.dart';

/// Text helpers that mirror the prototype's CSS.
extension VText on TextStyle {
  /// The prototype's `.num` class: tabular figures and -0.03em tracking.
  TextStyle get numeric => copyWith(
    letterSpacing: -0.03 * (fontSize ?? 14),
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  /// CSS places extra line height evenly above and below the glyphs.
  TextStyle get css =>
      copyWith(leadingDistribution: TextLeadingDistribution.even);

  TextStyle tint(Color c) => copyWith(color: c);
}
