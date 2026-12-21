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

  /// For text fields, which merge the theme's bodyLarge (0.5 tracking)
  /// rather than the page's default text style: CSS has none.
  TextStyle get field => copyWith(letterSpacing: letterSpacing ?? 0);
}

const _cjkClose = '、。，．」』）〕】';
const _cjkOpen = '「『（〔【';

/// The text as a span with Chromium's default `text-spacing-trim`: a
/// fullwidth closing mark followed by punctuation (、「 」（ 」。) and an
/// opening mark after an opening mark are set half-width, using the font's
/// `halt` feature. Flutter sets every mark full-width, so such lines come out
/// about 6px wider per pair and can break a character earlier.
TextSpan cjkTrimmed(String text, {TextStyle? style}) {
  final spans = <InlineSpan>[];
  final buf = StringBuffer();
  const halt = TextStyle(fontFeatures: [FontFeature('halt')]);
  for (var i = 0; i < text.length; i++) {
    final c = text[i];
    final next = i + 1 < text.length ? text[i + 1] : '';
    final prev = i > 0 ? text[i - 1] : '';
    final trim =
        (_cjkClose.contains(c) &&
            next.isNotEmpty &&
            (_cjkClose + _cjkOpen).contains(next)) ||
        (_cjkOpen.contains(c) && prev.isNotEmpty && _cjkOpen.contains(prev));
    if (trim) {
      if (buf.isNotEmpty) {
        spans.add(TextSpan(text: buf.toString()));
        buf.clear();
      }
      spans.add(TextSpan(text: c, style: halt));
    } else {
      buf.write(c);
    }
  }
  if (buf.isNotEmpty) spans.add(TextSpan(text: buf.toString()));
  return TextSpan(style: style, children: spans);
}
