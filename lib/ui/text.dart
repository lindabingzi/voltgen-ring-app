import 'package:flutter/rendering.dart';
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

/// Chromium's vertical metrics for the app font (Noto Sans JP: ascent 1.16em,
/// descent 0.288em). Blink rounds each to whole px and floors the half
/// leading, so a CSS inline box of [fontSize] in a [lineHeight] line puts its
/// baseline at the returned ascent (whole px below the line top).
({double ascent, double descent}) cssInlineBox(
  double fontSize,
  double lineHeight,
) {
  final a = (1.16 * fontSize).roundToDouble();
  final d = (0.288 * fontSize).roundToDouble();
  final ascent = a + ((lineHeight - a - d) / 2).floorToDouble();
  return (ascent: ascent, descent: lineHeight - ascent);
}

/// Where Flutter puts the baseline of a line of [fontSize] in [lineHeight]
/// with even leading (unrounded metrics).
double flutterBaseline(double fontSize, double lineHeight) =>
    (lineHeight - 1.448 * fontSize) / 2 + 1.16 * fontSize;

/// One piece of a [CssLine].
class CssRun {
  const CssRun(this.text, this.style, {this.padding = EdgeInsets.zero});
  final String text;

  /// Must set fontSize; height is replaced by the line's line height.
  final TextStyle style;
  final EdgeInsets padding;
}

/// One CSS line box of runs in different sizes (a number with small units):
/// every run carries the line's [lineHeight] (CSS inherits it), the box is
/// as tall as the tallest ascent plus the deepest descent over the runs, and
/// the shared baseline sits where Chromium puts it.
class CssLine extends StatelessWidget {
  const CssLine(this.runs, {super.key, required this.lineHeight});
  final List<CssRun> runs;
  final double lineHeight;

  @override
  Widget build(BuildContext context) {
    var ascent = 0.0, descent = 0.0, flutterAscent = 0.0;
    for (final r in runs) {
      final f = r.style.fontSize!;
      final b = cssInlineBox(f, lineHeight);
      if (b.ascent > ascent) ascent = b.ascent;
      if (b.descent > descent) descent = b.descent;
      final fb = flutterBaseline(f, lineHeight);
      if (fb > flutterAscent) flutterAscent = fb;
    }
    return _LineBox(
      height: ascent + descent,
      shift: ascent - flutterAscent,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          for (final r in runs)
            Padding(
              padding: r.padding,
              child: _CssSnap(
                shift: 0,
                dx: -(r.style.letterSpacing ?? 0) / 2,
                snap: false,
                child: Text(
                  r.text,
                  maxLines: 1,
                  softWrap: false,
                  style: r.style.copyWith(
                    height: lineHeight / r.style.fontSize!,
                    leadingDistribution: TextLeadingDistribution.even,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Sizes to the child's width and [height]; paints the child [shift] lower.
class _LineBox extends SingleChildRenderObjectWidget {
  const _LineBox({required this.height, required this.shift, super.child});
  final double height, shift;

  @override
  _RenderLineBox createRenderObject(BuildContext context) =>
      _RenderLineBox(height, shift);

  @override
  void updateRenderObject(BuildContext context, _RenderLineBox renderObject) =>
      renderObject
        ..lineHeight = height
        ..shift = shift;
}

class _RenderLineBox extends RenderShiftedBox with _Snaps {
  _RenderLineBox(this._height, this._shift) : super(null);
  double _height, _shift;
  set lineHeight(double v) {
    if (v == _height) return;
    _height = v;
    markNeedsLayout();
  }

  set shift(double v) {
    if (v == _shift) return;
    _shift = v;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    final c = child!;
    // One line, as CSS `white-space: nowrap`: wider than the room, it runs
    // over (as a one-line Text does) rather than failing the layout.
    c.layout(const BoxConstraints(), parentUsesSize: true);
    size = constraints.constrain(Size(c.size.width, _height));
    // Taller than the room (a line box in a shorter flex row): centred, as
    // the prototype's rows align their items.
    (c.parentData! as BoxParentData).offset = Offset(
      0,
      _shift + (size.height - _height) / 2,
    );
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) {
    final b = child!.getDistanceToActualBaseline(baseline);
    return b == null
        ? null
        : b + (child!.parentData! as BoxParentData).offset.dy;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    // Chromium paints a line at a whole px: its top is rounded.
    final y = localToGlobal(Offset.zero).dy + (size.height - _height) / 2;
    final snap = (y + 0.5).floorToDouble() - y;
    final o = (child!.parentData! as BoxParentData).offset;
    final base = offset - _ancestorSnap(this);
    snapShift = Offset(0, snap);
    context.paintChild(child!, base + o + snapShift);
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      child!.getMinIntrinsicWidth(double.infinity);

  @override
  double computeMaxIntrinsicWidth(double height) =>
      child!.getMaxIntrinsicWidth(double.infinity);

  @override
  double computeMinIntrinsicHeight(double width) => _height;

  @override
  double computeMaxIntrinsicHeight(double width) => _height;
}

/// How far Flutter's baseline of a line of [style] (merged, with fontSize)
/// sits from Chromium's, and the style with CSS `line-height: normal`
/// (Chromium's rounded ascent + descent) made explicit.
({double shift, TextStyle style}) cssBaseline(TextStyle style) {
  final f = style.fontSize ?? 14;
  final h = style.height;
  if (h == null) {
    // line-height: normal is the rounded ascent + descent, no leading.
    final normal = (1.16 * f).roundToDouble() + (0.288 * f).roundToDouble();
    final s = style.copyWith(
      height: normal / f,
      leadingDistribution: TextLeadingDistribution.even,
    );
    return (
      shift: cssInlineBox(f, normal).ascent - flutterBaseline(f, normal),
      style: s,
    );
  }
  final lh = h * f;
  final flutter = style.leadingDistribution == TextLeadingDistribution.even
      ? flutterBaseline(f, lh)
      : 1.16 / 1.448 * lh;
  return (shift: cssInlineBox(f, lh).ascent - flutter, style: style);
}

/// [Text] whose glyphs sit where Chromium draws them: Blink rounds the
/// font's ascent and descent to whole px and floors the half leading, so a
/// line's baseline lies up to 0.8px above Flutter's. The layout box is the
/// same; only the painting moves. Styles without a height get CSS
/// `line-height: normal`.
class CssText extends StatelessWidget {
  const CssText(
    String this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.softWrap,
    this.semanticsLabel,
  }) : textSpan = null;

  const CssText.rich(
    InlineSpan this.textSpan, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.softWrap,
    this.semanticsLabel,
  }) : data = null;

  final String? data;
  final InlineSpan? textSpan;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool? softWrap;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final merged = DefaultTextStyle.of(context).style.merge(style);
    final css = cssBaseline(merged);
    final s = merged.height == null ? css.style : style;
    final text = textSpan == null
        ? Text(
            data!,
            style: s,
            textAlign: textAlign,
            maxLines: maxLines,
            overflow: overflow,
            softWrap: softWrap,
            semanticsLabel: semanticsLabel,
          )
        : Text.rich(
            textSpan!,
            style: s,
            textAlign: textAlign,
            maxLines: maxLines,
            overflow: overflow,
            softWrap: softWrap,
            semanticsLabel: semanticsLabel,
          );
    // Flutter puts half the letter spacing before each glyph, CSS all of it
    // after: the glyphs move by half of it.
    return _CssSnap(
      shift: css.shift,
      dx: -(merged.letterSpacing ?? 0) / 2,
      child: text,
    );
  }
}

/// Paints [child] [shift] lower, with its top on a whole px as Chromium
/// paints text (it rounds a line's position to whole CSS px).
class _CssSnap extends SingleChildRenderObjectWidget {
  const _CssSnap({
    required this.shift,
    this.dx = 0,
    this.snap = true,
    super.child,
  });
  final double shift, dx;

  /// Round the top to a whole px (off inside a [CssLine], which does it).
  final bool snap;

  @override
  _RenderCssSnap createRenderObject(BuildContext context) =>
      _RenderCssSnap(shift, dx, snap);

  @override
  void updateRenderObject(BuildContext context, _RenderCssSnap renderObject) =>
      renderObject
        ..shift = shift
        ..dx = dx
        ..snap = snap;
}

class _RenderCssSnap extends RenderProxyBox with _Snaps {
  _RenderCssSnap(this._shift, this._dx, this._snap);
  double _shift, _dx;
  bool _snap;
  set snap(bool v) {
    if (v == _snap) return;
    _snap = v;
    markNeedsPaint();
  }

  set dx(double v) {
    if (v == _dx) return;
    _dx = v;
    markNeedsPaint();
  }

  set shift(double v) {
    if (v == _shift) return;
    _shift = v;
    markNeedsLayout();
  }

  /// Where Chromium has the baseline, so rows aligned by baseline (CSS
  /// `align-items: baseline`) line up as in the prototype.
  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) {
    final b = child?.getDistanceToActualBaseline(baseline);
    return b == null ? null : b + _shift;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final c = child;
    if (c == null) return;
    var snap = 0.0, base = offset;
    if (_snap) {
      final y = localToGlobal(Offset.zero).dy;
      snap = (y + 0.5).floorToDouble() - y;
      base -= _ancestorSnap(this);
    }
    snapShift = Offset(0, snap);
    context.paintChild(c, base + Offset(_dx, _shift + snap));
  }
}

/// Width of the prototype's `0.5px` borders as Chromium lays out and draws
/// them: a border under 1px is rounded up to 1px.
const cssThinBorder = 1.0;

/// A filled bar of [height] (e.g. the prototype's `height: 0.5px` divider)
/// painted as Chromium does: its edges rounded to whole px, so a 0.5px
/// divider is drawn 1px tall while the layout keeps 0.5px.
class CssBar extends LeafRenderObjectWidget {
  const CssBar({super.key, this.width, this.height, required this.color});

  /// Null: as wide / tall as the room.
  final double? width, height;
  final Color color;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      RenderCssBar(width, height, color);

  @override
  void updateRenderObject(BuildContext context, RenderCssBar renderObject) =>
      renderObject
        ..barWidth = width
        ..barHeight = height
        ..color = color;
}

/// Render object of [CssBar].
class RenderCssBar extends RenderBox with _Snaps {
  RenderCssBar(this._width, this._height, this._color);
  double? _width, _height;
  Color _color;
  set barWidth(double? v) {
    if (v == _width) return;
    _width = v;
    markNeedsLayout();
  }

  set barHeight(double? v) {
    if (v == _height) return;
    _height = v;
    markNeedsLayout();
  }

  set color(Color v) {
    if (v == _color) return;
    _color = v;
    markNeedsPaint();
  }

  @override
  void performLayout() => size = constraints.constrain(
    Size(_width ?? constraints.maxWidth, _height ?? constraints.maxHeight),
  );

  @override
  double computeMinIntrinsicWidth(double height) => _width ?? 0;

  @override
  double computeMaxIntrinsicWidth(double height) => _width ?? 0;

  @override
  double computeMinIntrinsicHeight(double width) => _height ?? 0;

  @override
  double computeMaxIntrinsicHeight(double width) => _height ?? 0;

  @override
  void paint(PaintingContext context, Offset offset) {
    final g = localToGlobal(Offset.zero);
    double r(double v) => (v + 0.5).floorToDouble();
    final top = r(g.dy) - g.dy, bottom = r(g.dy + size.height) - g.dy;
    final left = r(g.dx) - g.dx, right = r(g.dx + size.width) - g.dx;
    context.canvas.drawRect(
      Rect.fromLTRB(
        left,
        top,
        right,
        bottom,
      ).shift(offset - _ancestorSnap(this)),
      Paint()..color = _color,
    );
  }
}

/// Paints [child] with its top-left corner on a whole px, as Chromium paints
/// boxes (it rounds a box's edges to whole CSS px); the layout stays put.
class CssSnap extends SingleChildRenderObjectWidget {
  const CssSnap({super.key, super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderBoxSnap();
}

class _RenderBoxSnap extends RenderProxyBox with _Snaps {
  @override
  void paint(PaintingContext context, Offset offset) {
    final c = child;
    if (c == null) return;
    final g = localToGlobal(Offset.zero);
    double r(double v) => (v + 0.5).floorToDouble() - v;
    snapShift = Offset(r(g.dx), r(g.dy));
    context.paintChild(c, offset - _ancestorSnap(this) + snapShift);
  }
}

/// A render object that moves its child to whole px when painting.
mixin _Snaps on RenderObject {
  /// The move applied in the last paint.
  Offset snapShift = Offset.zero;
}

/// The moves of the snapping ancestors: Chromium rounds each box and line by
/// its own layout position, so a snapped descendant takes them back out.
Offset _ancestorSnap(RenderObject r) {
  var s = Offset.zero;
  for (var p = r.parent; p != null; p = p.parent) {
    if (p is _Snaps) s += p.snapShift;
  }
  return s;
}
