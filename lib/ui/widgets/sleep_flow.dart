import 'package:material_ui/material_ui.dart';

import '../../theme/design_tokens.g.dart';
import 'sh_look.dart';

enum FlowStage { awake, rem, light, deep }

/// One stretch of the night, as fractions (0..1) of the time in bed.
class FlowPart {
  const FlowPart(this.stage, this.from, this.to);
  final FlowStage stage;
  final double from, to;
}

/// The night as four lanes (覚醒・レム・浅い・深い) with glowing pills and
/// gradient connectors, as drawn by the prototype's home sleep card.
class SleepFlowChart extends StatelessWidget {
  const SleepFlowChart({super.key, required this.parts, this.height = 113});
  final List<FlowPart> parts;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: CustomPaint(
      painter: _FlowPainter(parts, context.female ? _female : _male),
      size: Size.infinite,
    ),
  );
}

const _male = {
  FlowStage.awake: DColors.cFFF7C6A5,
  FlowStage.rem: DColors.cFF64D2FF,
  FlowStage.light: DColors.cFF9C98FF,
  FlowStage.deep: DColors.cFF6E6AF0,
};
const _female = {
  FlowStage.awake: DFColors.cFFF7C6A5,
  FlowStage.rem: DFColors.cFFB9A0E6,
  FlowStage.light: DFColors.cFFF2A3B3,
  FlowStage.deep: DFColors.cFFC2679E,
};

class _FlowPainter extends CustomPainter {
  _FlowPainter(this.parts, this._color);
  final List<FlowPart> parts;
  final Map<FlowStage, Color> _color;

  // Prototype geometry: viewBox 280 x 113, lanes at y 10 / 41 / 72 / 103.
  static const _lane = {
    FlowStage.awake: 10.0,
    FlowStage.rem: 41.0,
    FlowStage.light: 72.0,
    FlowStage.deep: 103.0,
  };

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 280, sy = size.height / 113;
    final grid = Paint()
      ..color = DColors.c0FFFFFFF
      ..strokeWidth = 1;
    for (final y in _lane.values) {
      canvas.drawLine(Offset(0, y * sy), Offset(size.width, y * sy), grid);
    }
    final joins = Path();
    for (var i = 1; i < parts.length; i++) {
      final x = parts[i].from * 280 * sx;
      joins
        ..moveTo(x, _lane[parts[i - 1].stage]! * sy)
        ..lineTo(x, _lane[parts[i].stage]! * sy);
    }
    canvas.drawPath(
      joins,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _color[FlowStage.awake]!,
            _color[FlowStage.rem]!,
            _color[FlowStage.light]!,
            _color[FlowStage.deep]!,
          ].map((c) => c.withValues(alpha: 0.5)).toList(),
          stops: const [0, .34, .67, 1],
        ).createShader(Rect.fromLTRB(0, 10 * sy, size.width, 103 * sy)),
    );
    RRect pill(FlowPart p) {
      final x0 = p.from * 280 + (p.from == 0 ? 0 : 0.4);
      final x1 = p.to * 280 - 0.4;
      final y = _lane[p.stage]! - 5;
      final rx = ((x1 - x0) / 2).clamp(0.0, 5.0);
      return RRect.fromLTRBR(
        x0 * sx,
        y * sy,
        x1 * sx,
        (y + 10) * sy,
        Radius.elliptical(rx * sx, 5 * sy),
      );
    }

    for (final p in parts) {
      canvas.drawRRect(
        pill(p),
        Paint()
          ..color = _color[p.stage]!.withValues(alpha: 0.7)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }
    for (final p in parts) {
      canvas.drawRRect(pill(p), Paint()..color = _color[p.stage]!);
    }
  }

  @override
  bool shouldRepaint(_FlowPainter old) =>
      old.parts != parts || old._color != _color;
}
