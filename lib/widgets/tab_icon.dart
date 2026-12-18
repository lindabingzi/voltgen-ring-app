import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

enum TabGlyph { home, sleep, activity, me }

/// The four tab marks, drawn as plain geometry: a ring, a slim crescent,
/// one wave and a figure. Thin and grey when idle, heavier and black when
/// selected.
class TabIcon extends StatelessWidget {
  const TabIcon(this.glyph,
      {super.key, required this.selected, this.color = Tk.ink});
  final Color color;
  final TabGlyph glyph;
  final bool selected;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size.square(24),
    painter: _TabPainter(glyph, selected, color),
  );
}

class _TabPainter extends CustomPainter {
  _TabPainter(this.glyph, this.selected, this.on);
  final Color on;
  final TabGlyph glyph;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final color = selected ? on : Tk.grey2;
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = selected ? 2.4 : 1.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    switch (glyph) {
      case TabGlyph.home:
        canvas.drawCircle(const Offset(12, 12), 7.2, line);
      case TabGlyph.sleep:
        // A disc with an offset disc cut away leaves a crescent with
        // sharp tips. The cut is smaller when selected, so it reads bolder.
        final cut = selected ? 7.6 : 8.4;
        final moon = Path.combine(
          PathOperation.difference,
          Path()..addOval(
            Rect.fromCircle(center: const Offset(11, 12), radius: 8.6),
          ),
          Path()..addOval(
            Rect.fromCircle(
              center: Offset(selected ? 15.6 : 14.6, 9.4),
              radius: cut,
            ),
          ),
        );
        canvas.drawPath(moon, Paint()..color = color);
      case TabGlyph.activity:
        final p = Path()
          ..moveTo(3, 12)
          ..quadraticBezierTo(6, 4.5, 9, 12)
          ..quadraticBezierTo(12, 19.5, 15, 12)
          ..quadraticBezierTo(18, 4.5, 21, 12);
        canvas.drawPath(p, line);
      case TabGlyph.me:
        canvas.drawCircle(const Offset(12, 8.2), 3.4, line);
        canvas.drawPath(
          Path()
            ..moveTo(5.2, 19.6)
            ..cubicTo(5.2, 13.2, 18.8, 13.2, 18.8, 19.6),
          line,
        );
    }
  }

  @override
  bool shouldRepaint(_TabPainter old) =>
      old.glyph != glyph || old.selected != selected || old.on != on;
}
