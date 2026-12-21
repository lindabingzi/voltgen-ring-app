/// Layout that follows how the browser renders the prototype's CSS.
library;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// The prototype's `0.5px` borders. Chromium rounds a border width between 0
/// and 1 CSS px up to 1 px, so it draws and lays out these hairlines 1 pt
/// wide (3 device px at 3x), not 0.5.
const double cssHairline = 1;

/// A CSS border width as Chromium draws and lays it out: below 1 px it is
/// 1 px, above it is rounded down to whole px (`1.5px dashed` is 1 px).
double cssBorder(double width) => width < 1 ? 1 : width.floorToDouble();

/// Where a CSS line box puts the baseline of text in [style].
///
/// The browser rounds the font's ascent and descent to whole px and gives
/// the top half of the leading rounded down (`line-height: 22px` on 15px
/// text: ascent 17, not Flutter's 17.56). Flutter keeps the fractions, so
/// its glyphs sit up to 0.7 pt lower than the prototype's.
class CssLine {
  const CssLine._(this.ascent, this.height, this.flutterBaseline);

  /// Baseline from the top of the line box, as the browser places it.
  final double ascent;

  /// Line box height: the line height, or the rounded ascent + descent for
  /// `line-height: normal` (a style without [TextStyle.height]).
  final double height;

  /// Baseline from the top as Flutter lays out the same style.
  final double flutterBaseline;

  /// Below the baseline.
  double get descent => height - ascent;

  /// How far to move Flutter's glyphs to sit on the browser's baseline.
  double get shift => ascent - flutterBaseline;

  static final _cache =
      <
        (
          String?,
          double,
          double?,
          FontWeight?,
          TextLeadingDistribution?,
          Object?,
        ),
        CssLine
      >{};

  /// [style] must be complete (merged with the default text style).
  factory CssLine.of(
    TextStyle style, [
    TextScaler scaler = TextScaler.noScaling,
  ]) {
    final size = scaler.scale(style.fontSize ?? 14);
    final key = (
      style.fontFamily,
      size,
      style.height,
      style.fontWeight,
      style.leadingDistribution,
      style.fontVariations?.join(),
    );
    return _cache[key] ??= _measure(style, size);
  }

  static CssLine _measure(TextStyle style, double size) {
    final font = TextStyle(
      fontFamily: style.fontFamily,
      fontFamilyFallback: style.fontFamilyFallback,
      fontSize: size,
      fontWeight: style.fontWeight,
      fontVariations: style.fontVariations,
    );
    final bare = TextPainter(
      text: TextSpan(text: 'A', style: font),
      textDirection: TextDirection.ltr,
    )..layout();
    final m = bare.computeLineMetrics().first;
    bare.dispose();
    final asc = m.ascent.roundToDouble(), desc = m.descent.roundToDouble();
    final h = style.height;
    final lineHeight = h == null ? asc + desc : h * size;
    final ascent = asc + ((lineHeight - asc - desc) / 2).floorToDouble();
    final laid = TextPainter(
      text: TextSpan(
        text: 'A',
        style: font.copyWith(
          height: lineHeight / size,
          leadingDistribution: h == null
              ? TextLeadingDistribution.even
              : style.leadingDistribution,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final base = laid.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    laid.dispose();
    return CssLine._(ascent, lineHeight, base);
  }
}

/// [Text] that sits on the baseline the prototype's CSS gives it (see
/// [CssLine]). A style without a line height gets CSS `normal`: the font's
/// rounded ascent + descent. The box keeps its Flutter size otherwise; only
/// the glyphs move, by under a point.
class CssText extends StatelessWidget {
  const CssText(
    String this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.softWrap,
  }) : span = null;

  /// Spans must share the root style's size and line height; for mixed
  /// sizes on one line use [CssInline].
  const CssText.rich(
    InlineSpan this.span, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.softWrap,
  }) : data = null;

  final String? data;
  final InlineSpan? span;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool? softWrap;

  @override
  Widget build(BuildContext context) {
    final merged = DefaultTextStyle.of(context).style.merge(style);
    final line = CssLine.of(merged, MediaQuery.textScalerOf(context));
    final s = merged.height == null
        ? (style ?? const TextStyle()).copyWith(
            height: line.height / (merged.fontSize ?? 14),
            leadingDistribution: TextLeadingDistribution.even,
          )
        : style;
    final text = data != null
        ? Text(
            data!,
            style: s,
            textAlign: textAlign,
            maxLines: maxLines,
            overflow: overflow,
            softWrap: softWrap,
          )
        : Text.rich(
            span!,
            style: s,
            textAlign: textAlign,
            maxLines: maxLines,
            overflow: overflow,
            softWrap: softWrap,
          );
    // Measured against the prototype: start-aligned text sits half the
    // tracking left; centred text already matches.
    final dx = switch (textAlign) {
      null || TextAlign.start || TextAlign.left => cssTrackingShift(merged),
      _ => 0.0,
    };
    final dy = line.shift;
    if (dy.abs() < 0.01 && dx.abs() < 0.01) return text;
    return _Shift(dx, dy, child: text);
  }
}

/// CSS puts all of `letter-spacing` after each glyph; Flutter puts half of
/// it before, so with the prototype's negative tracking (`.num`, -0.03em)
/// its glyphs sit up to 1 pt left of the browser's. Returns the move back.
double cssTrackingShift(TextStyle style) => -(style.letterSpacing ?? 0) / 2;

/// Paints its child [dx] right and [dy] lower and reports the baseline
/// there too, so rows aligned on baselines line up the moved glyphs. Layout
/// is unchanged.
class _Shift extends SingleChildRenderObjectWidget {
  const _Shift(this.dx, this.dy, {required super.child});
  final double dx, dy;

  @override
  _RenderShift createRenderObject(BuildContext context) => _RenderShift(dx, dy);

  @override
  void updateRenderObject(BuildContext context, _RenderShift renderObject) =>
      renderObject
        ..dx = dx
        ..dy = dy;
}

class _RenderShift extends RenderProxyBox {
  _RenderShift(this._dx, this._dy);
  double _dx, _dy;
  set dx(double v) {
    if (v == _dx) return;
    _dx = v;
    markNeedsPaint();
  }

  set dy(double v) {
    if (v == _dy) return;
    _dy = v;
    markNeedsLayout();
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) {
    final b = super.computeDistanceToActualBaseline(baseline);
    return b == null ? null : b + _dy;
  }

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final b = child?.getDryBaseline(constraints, baseline);
    return b == null ? null : b + _dy;
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      super.paint(context, offset.translate(_dx, _dy));

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintOffset(
        offset: Offset(_dx, _dy),
        position: position,
        hitTest: (result, transformed) =>
            super.hitTestChildren(result, position: transformed),
      );

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) =>
      transform.translateByDouble(_dx, _dy, 0, 1);
}

/// One line of runs in different sizes (7時間12分, 38分), laid out as a CSS
/// line box: each run is as tall as its own line height, its baseline at
/// its rounded ascent plus half the leading ([CssLine]), and the line is
/// the highest part above the shared baseline plus the deepest below it.
class CssInline extends StatelessWidget {
  const CssInline(this.runs, {super.key});
  final List<CssRun> runs;

  // Too narrow (large text on a small phone): clipped at the end, as one
  // line of text with maxLines 1 is.
  @override
  Widget build(BuildContext context) => UnconstrainedBox(
    constrainedAxis: Axis.vertical,
    alignment: AlignmentDirectional.centerStart,
    clipBehavior: Clip.hardEdge,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: runs,
    ),
  );
}

/// A run of [CssInline]; [padding] is its horizontal margin.
class CssRun extends StatelessWidget {
  const CssRun(this.text, {super.key, required this.style, this.padding});
  final String text;
  final TextStyle style;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    final merged = DefaultTextStyle.of(context).style.merge(style);
    final line = CssLine.of(merged, MediaQuery.textScalerOf(context));
    final size = merged.fontSize ?? 14;
    Widget run = SizedBox(
      height: line.height,
      child: Baseline(
        baseline: line.ascent,
        baselineType: TextBaseline.alphabetic,
        child: _Shift(
          cssTrackingShift(merged),
          0,
          child: Text(
            // An empty Text has no line metrics; a zero-width space does.
            text.isEmpty ? '\u200b' : text,
            maxLines: 1,
            softWrap: false,
            style: style.copyWith(
              height: line.height / size,
              leadingDistribution: TextLeadingDistribution.even,
            ),
          ),
        ),
      ),
    );
    final p = padding;
    if (p != null) run = Padding(padding: p, child: run);
    return run;
  }
}

/// CSS `line-height: normal` for a token that has a line height: the style
/// without it ([CssText] then uses the font's rounded ascent + descent).
extension CssNormal on TextStyle {
  TextStyle get lineNormal => TextStyle(
    inherit: inherit,
    color: color,
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: fontSize,
    fontWeight: fontWeight,
    fontStyle: fontStyle,
    fontVariations: fontVariations,
    fontFeatures: fontFeatures,
    letterSpacing: letterSpacing,
    wordSpacing: wordSpacing,
    textBaseline: textBaseline,
    leadingDistribution: leadingDistribution,
    decoration: decoration,
    decorationColor: decorationColor,
  );
}
