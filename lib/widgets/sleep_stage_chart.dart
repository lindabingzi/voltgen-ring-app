import 'package:material_ui/material_ui.dart';

import '../ring/models.dart';
import '../theme/look.dart';
import '../theme/tokens.dart';

/// Four hairline lanes with slim glowing capsules, joined by thin
/// connectors. Reveals left to right once.
class SleepStageChart extends StatelessWidget {
  const SleepStageChart({super.key, required this.night, this.height = 113});
  final SleepNight night;
  final double height;

  static const labels = ['覚醒', 'レム', '浅い', '深い'];
  static const colors = [
    Tk.sleepAwake,
    Tk.sleepRem,
    Tk.sleepLight,
    Tk.sleepDeep,
  ];

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    var deep = 0;
    for (final s in night.segments) {
      if (s.stage == SleepStage.deep) deep += s.minutes;
    }
    String clock(DateTime t) =>
        '${t.hour}:${t.minute.toString().padLeft(2, '0')}';
    // One short line with the key number; the lane names are not read.
    return Semantics(
      container: true,
      label: '眠りの流れのグラフ、${clock(night.bedtime)} – '
          '${clock(night.wakeTime)}、深い睡眠 '
          '${deep >= 60 ? '${deep ~/ 60} 時間 ${deep % 60} 分' : '$deep 分'}',
      excludeSemantics: true,
      child: SizedBox(
        height: height,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 42,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final l in labels)
                    SizedBox(
                      height: 20,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        // The lanes do not grow: large text shrinks to
                        // the lane.
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(l,
                              style: TextStyle(
                                  fontSize: 11,
                                  height: 1,
                                  fontWeight: FontWeight.w500,
                                  color: Look.of(context).onHeroSub)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: reduce ? 1 : 0, end: 1),
                duration: const Duration(milliseconds: 1100),
                curve: const Cubic(.4, 0, .2, 1),
                builder: (_, t, _) => CustomPaint(
                  painter: _StagePainter(night, t, Look.of(context)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StagePainter extends CustomPainter {
  _StagePainter(this.night, this.reveal, this.look);
  final Look look;
  final SleepNight night;
  final double reveal;

  @override
  void paint(Canvas canvas, Size size) {
    final span = night.spanMinutes;
    if (span == 0) return;
    double laneY(SleepStage s) => 10 + s.index * (size.height - 20) / 3;
    double x(int m) => m / span * size.width;

    final hair = Paint()
      ..color = look.heroHair
      ..strokeWidth = 1;
    for (final s in SleepStage.values) {
      canvas.drawLine(Offset(0, laneY(s)), Offset(size.width, laneY(s)), hair);
    }

    canvas.save();
    canvas.clipRect(Rect.fromLTRB(-20, -20, size.width * reveal, size.height + 20));

    final link = Paint()
      ..color = look.heroLink
      ..strokeWidth = 1;
    for (var i = 1; i < night.segments.length; i++) {
      final a = night.segments[i - 1], b = night.segments[i];
      if (a.stage == b.stage) continue;
      final cx = x(b.startMin) - .4;
      canvas.drawLine(Offset(cx, laneY(a.stage)), Offset(cx, laneY(b.stage)), link);
    }

    for (final pass in [true, false]) {
      for (final s in night.segments) {
        final w = (x(s.minutes) - .8).clamp(4.0, double.infinity);
        final r = RRect.fromRectAndRadius(
            Rect.fromLTWH(x(s.startMin), laneY(s.stage) - 5, w, 10),
            const Radius.circular(5));
        final c = SleepStageChart.colors[s.stage.index];
        final p = Paint()..color = pass ? c.withValues(alpha: look.heroGlow) : c;
        if (pass) p.maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
        canvas.drawRRect(r, p);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_StagePainter old) =>
      old.reveal != reveal || old.night != night || old.look != look;
}
