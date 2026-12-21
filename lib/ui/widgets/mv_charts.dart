import 'package:material_ui/material_ui.dart';

import '../../theme/design_tokens.g.dart';
import '../text.dart';
import 'mv_parts.dart';

/// Draws [text] in SVG fashion: [x] is the anchor, [baseline] the y of the
/// alphabetic baseline.
void mvSvgText(
  Canvas canvas,
  String text,
  double x,
  double baseline,
  TextStyle style, {
  TextAlign anchor = TextAlign.left,
}) {
  final tp = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
  )..layout();
  final b = tp.computeDistanceToActualBaseline(TextBaseline.alphabetic);
  final dx = switch (anchor) {
    TextAlign.center => x - tp.width / 2,
    TextAlign.right => x - tp.width,
    _ => x,
  };
  tp.paint(canvas, Offset(dx, baseline - b));
}

TextStyle _axis(TextStyle base, Color c) =>
    base.merge(mvNum(DText.s11w400)).copyWith(color: c, height: 1);

Path _polyline(List<Offset> pts) {
  final p = Path()..moveTo(pts.first.dx, pts.first.dy);
  for (final o in pts.skip(1)) {
    p.lineTo(o.dx, o.dy);
  }
  return p;
}

final _hrStroke = Paint()
  ..color = DColors.cFFE5484D
  ..style = PaintingStyle.stroke
  ..strokeWidth = 2
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

/// Heart rate over a recorded exercise (design: SportRecDone, viewBox 318x160).
class MvHeartChart extends StatelessWidget {
  const MvHeartChart({
    super.key,
    required this.samples,
    required this.minutes,
    this.ticks = const [100, 120, 140],
  });

  /// Heart rate every 5 seconds.
  final List<double> samples;
  final int minutes;
  final List<int> ticks;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$minutes 分間の心拍数の変化',
    child: AspectRatio(
      aspectRatio: 318 / 160,
      child: CssSnap(
        child: CustomPaint(
          painter: _HeartPainter(
            samples,
            minutes,
            ticks,
            DefaultTextStyle.of(context).style,
            MvLook.of(context),
          ),
        ),
      ),
    ),
  );
}

class _HeartPainter extends CustomPainter {
  _HeartPainter(this.samples, this.minutes, this.ticks, this.base, this.look);
  final TextStyle base;
  final MvLook look;
  final List<double> samples;
  final int minutes;
  final List<int> ticks;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 318;
    canvas.scale(s);
    // Prototype scale: 100 bpm at 95.1, 140 bpm at 25.4.
    double y(double bpm) => 95.1 - (bpm - 100) * (95.1 - 25.4) / 40;
    final grid = Paint()
      ..color = look.line
      ..strokeWidth = 1;
    final label = _axis(base, look.faint);
    for (final t in ticks) {
      final yy = (y(t.toDouble()) * 10).roundToDouble() / 10;
      canvas.drawLine(Offset(28, yy), Offset(318, yy), grid);
      mvSvgText(canvas, '$t', 22, yy + 4, label, anchor: TextAlign.right);
    }
    if (samples.length > 1) {
      final step = 290 / (samples.length - 1);
      canvas.drawPath(
        _polyline([
          for (final (i, b) in samples.indexed) Offset(28 + i * step, y(b)),
        ]),
        _hrStroke,
      );
    }
    for (var m = 0; minutes > 0 && m <= minutes; m += 5) {
      final x = 28 + 290 * m / minutes;
      final last = m + 5 > minutes;
      mvSvgText(
        canvas,
        last ? '$m 分' : '$m',
        x,
        152,
        label,
        anchor: m == 0
            ? TextAlign.left
            : last
            ? TextAlign.right
            : TextAlign.center,
      );
    }
  }

  @override
  bool shouldRepaint(_HeartPainter old) =>
      old.samples != samples || old.minutes != minutes || old.look != look;
}

/// Heart rate of an interval walk with the fast stretches shaded and the
/// two targets dashed (design: IwSummary, viewBox 302x140).
class MvIntervalHeartChart extends StatelessWidget {
  const MvIntervalHeartChart({
    super.key,
    required this.samples,
    required this.sets,
    required this.fastTarget,
    required this.slowTarget,
  });

  /// Heart rate every 5 seconds over the whole walk.
  final List<double> samples;
  final int sets, fastTarget, slowTarget;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '${sets * 6} 分間の心拍数の変化',
    child: AspectRatio(
      aspectRatio: 302 / 140,
      child: CssSnap(
        child: CustomPaint(
          painter: _IntervalPainter(
            samples,
            sets,
            fastTarget,
            slowTarget,
            DefaultTextStyle.of(context).style,
            MvLook.of(context),
          ),
        ),
      ),
    ),
  );
}

class _IntervalPainter extends CustomPainter {
  _IntervalPainter(
    this.samples,
    this.sets,
    this.fast,
    this.slow,
    this.base,
    this.look,
  );
  final TextStyle base;
  final MvLook look;
  final List<double> samples;
  final int sets, fast, slow;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 302;
    canvas.scale(s);
    // Prototype scale: 90 bpm at 79.1, 114 bpm at 35.2.
    double y(double bpm) => 79.1 - (bpm - 90) * (79.1 - 35.2) / 24;
    final half = 302 / (sets * 2);
    final band = Paint()..color = look.fastTint;
    for (var i = 0; i < sets; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(1 + i * half * 2, 6, half - 2, 106),
          const Radius.circular(6),
        ),
        band,
      );
    }
    final dash = Paint()
      ..color = look.ink.withValues(alpha: 0.3)
      ..strokeWidth = 1
      ..strokeCap = StrokeCap.round;
    final label = _axis(base, look.dim);
    for (final t in [fast, slow]) {
      final yy = (y(t.toDouble()) * 10).roundToDouble() / 10;
      for (double x = 0; x < 302; x += 6) {
        canvas.drawLine(Offset(x, yy), Offset(x + 2, yy), dash);
      }
      mvSvgText(canvas, '$t', 302, yy - 5, label, anchor: TextAlign.right);
    }
    if (samples.length > 1) {
      final step = 302 / (samples.length - 1);
      canvas.drawPath(
        _polyline([
          for (final (i, b) in samples.indexed) Offset(i * step, y(b)),
        ]),
        _hrStroke,
      );
    }
    final total = sets * 6;
    mvSvgText(canvas, '0', 0, 134, label);
    mvSvgText(
      canvas,
      '${total ~/ 2}',
      151,
      134,
      label,
      anchor: TextAlign.center,
    );
    mvSvgText(canvas, '$total 分', 302, 134, label, anchor: TextAlign.right);
  }

  @override
  bool shouldRepaint(_IntervalPainter old) =>
      old.samples != samples || old.look != look;
}

/// Calories of every 3 minutes, fast green and slow grey (viewBox 302x88).
class MvKcalBars extends StatelessWidget {
  const MvKcalBars({super.key, required this.kcal});

  /// Alternating fast, slow, fast, ...
  final List<int> kcal;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '3 分ごとの消費カロリー',
    child: AspectRatio(
      aspectRatio: 302 / 88,
      child: CssSnap(
        child: CustomPaint(
          painter: _KcalPainter(
            kcal,
            DefaultTextStyle.of(context).style,
            MvLook.of(context),
          ),
        ),
      ),
    ),
  );
}

class _KcalPainter extends CustomPainter {
  _KcalPainter(this.kcal, this.base, this.look);
  final TextStyle base;
  final MvLook look;
  final List<int> kcal;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 302);
    final step = 302 / kcal.length;
    final label = _axis(base, look.dim);
    for (final (i, k) in kcal.indexed) {
      final h = k * 3.4;
      final x = 1 + i * step;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, 70 - h, step - 2, h),
          const Radius.circular(6),
        ),
        Paint()..color = i.isEven ? look.fast : look.slowBar,
      );
      mvSvgText(
        canvas,
        '$k',
        x + (step - 2) / 2,
        85,
        label,
        anchor: TextAlign.center,
      );
    }
  }

  @override
  bool shouldRepaint(_KcalPainter old) => old.kcal != kcal || old.look != look;
}
