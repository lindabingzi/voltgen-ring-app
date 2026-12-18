import 'package:material_ui/material_ui.dart';

import '../ring/models.dart';
import '../theme/tokens.dart';
import 'common.dart';

String _clock(DateTime t) => '${t.hour}:${t.minute.toString().padLeft(2, '0')}';

/// Segment [i] as a screen reader says it: 「深い睡眠 38 分、0:00 – 0:38」.
String _say(SleepNight n, int i) {
  final s = n.segments[i];
  final from = n.bedtime.add(Duration(minutes: s.startMin));
  final to = from.add(Duration(minutes: s.minutes));
  return '${SleepFlowCard.names[s.stage.index]} ${s.minutes} 分、'
      '${_clock(from)} – ${_clock(to)}';
}

/// 「ひと晩の流れ」: the same slim capsules as the home chart, on white,
/// and scrubbable. Touching the chart selects the stage under the finger.
class SleepFlowCard extends StatefulWidget {
  const SleepFlowCard({super.key, required this.night});
  final SleepNight night;

  static const names = ['覚醒', 'レム睡眠', '浅い睡眠', '深い睡眠'];
  static const colors = [
    Tk.sleepAwake,
    Tk.sleepRem,
    Tk.sleepLight,
    Tk.sleepDeep,
  ];

  @override
  State<SleepFlowCard> createState() => _SleepFlowCardState();
}

class _SleepFlowCardState extends State<SleepFlowCard> {
  int _sel = 1;
  bool _held = false;

  void _pick(Offset local, double width) {
    final n = widget.night;
    final m = (local.dx / width * n.spanMinutes)
        .clamp(0, n.spanMinutes - 0.01);
    final i = n.segments
        .indexWhere((s) => m >= s.startMin && m < s.startMin + s.minutes);
    if (i >= 0 && (i != _sel || !_held)) {
      setState(() {
        _sel = i;
        _held = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.night;
    if (n.segments.isEmpty) return const SizedBox.shrink();
    final sel = _sel.clamp(0, n.segments.length - 1);
    final s = n.segments[sel];
    final from = n.bedtime.add(Duration(minutes: s.startMin));
    final to = from.add(Duration(minutes: s.minutes));
    return Semantics(
      container: true,
      child: CardBox(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('ひと晩の流れ',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Tk.grey1)),
            const SizedBox(height: 10),
            // Read as the chart's value below, not twice.
            ExcludeSemantics(
              // Large text: the time span moves to its own line instead
              // of shrinking out of sight.
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                            color: SleepFlowCard.colors[s.stage.index],
                            shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(SleepFlowCard.names[s.stage.index],
                            style: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w600)),
                      ),
                      const SizedBox(width: 8),
                      Text('${s.minutes}',
                          style: const TextStyle(
                              fontSize: 34,
                              height: 40 / 34,
                              fontWeight: FontWeight.w600)),
                      const Text(' 分',
                          style: TextStyle(fontSize: 14, color: Tk.grey2)),
                    ],
                  ),
                  Text('${_clock(from)} – ${_clock(to)}',
                      style: const TextStyle(fontSize: 13, color: Tk.grey1)),
                ],
              ),
            ),
            const SizedBox(height: 10),
            // Screen readers step through the stages with swipe up and
            // down, as a finger scrubs the chart.
            Semantics(
              container: true,
              label: 'ひと晩の流れのグラフ、'
                  '${_clock(n.bedtime)} – ${_clock(n.wakeTime)}',
              value: _say(n, sel),
              increasedValue:
                  sel < n.segments.length - 1 ? _say(n, sel + 1) : null,
              decreasedValue: sel > 0 ? _say(n, sel - 1) : null,
              onIncrease: sel < n.segments.length - 1
                  ? () => setState(() => _sel = sel + 1)
                  : null,
              onDecrease: sel > 0 ? () => setState(() => _sel = sel - 1) : null,
              child: SizedBox(
              height: 120,
              child: LayoutBuilder(builder: (context, box) {
                return GestureDetector(
                  key: const ValueKey('sleep-flow-scrub'),
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragDown: (d) => _pick(d.localPosition, box.maxWidth),
                  onHorizontalDragUpdate: (d) => _pick(d.localPosition, box.maxWidth),
                  onHorizontalDragEnd: (_) => setState(() => _held = false),
                  onHorizontalDragCancel: () => setState(() => _held = false),
                  child: CustomPaint(
                    size: Size(box.maxWidth, 120),
                    painter: _FlowPainter(n, sel, _held),
                  ),
                );
              }),
              ),
            ),
            const SizedBox(height: 8),
            ExcludeSemantics(
              child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final t in [n.bedtime, n.wakeTime])
                  Text(_clock(t),
                      style:
                          const TextStyle(fontSize: 11, color: Tk.grey2)),
              ],
            ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class _FlowPainter extends CustomPainter {
  _FlowPainter(this.night, this.sel, this.held);
  final SleepNight night;
  final int sel;
  final bool held;

  @override
  void paint(Canvas canvas, Size size) {
    final span = night.spanMinutes;
    if (span == 0) return;
    double laneY(SleepStage s) => 15.0 + s.index * 30;
    double x(num m) => m / span * size.width;

    final hair = Paint()
      ..color = Tk.line
      ..strokeWidth = 1;
    for (final s in SleepStage.values) {
      canvas.drawLine(Offset(0, laneY(s)), Offset(size.width, laneY(s)), hair);
    }
    final link = Paint()
      ..color = Tk.grey3.withValues(alpha: held ? .3 : 1)
      ..strokeWidth = 1;
    for (var i = 1; i < night.segments.length; i++) {
      final a = night.segments[i - 1], b = night.segments[i];
      final cx = x(b.startMin) - .4;
      canvas.drawLine(
          Offset(cx, laneY(a.stage)), Offset(cx, laneY(b.stage)), link);
    }
    for (var i = 0; i < night.segments.length; i++) {
      final s = night.segments[i];
      final h = i == sel ? 14.0 : 10.0;
      final w = (x(s.minutes) - .8).clamp(1.6, double.infinity);
      final c = SleepFlowCard.colors[s.stage.index];
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(x(s.startMin), laneY(s.stage) - h / 2, w, h),
              const Radius.circular(7)),
          Paint()..color = c.withValues(alpha: held && i != sel ? .28 : 1));
    }
    if (held) {
      final s = night.segments[sel];
      final cx = x(s.startMin + s.minutes / 2);
      canvas.drawLine(
          Offset(cx, -4),
          Offset(cx, size.height + 4),
          Paint()
            ..color = Tk.ink.withValues(alpha: .6)
            ..strokeWidth = 1.5);
    }
  }

  @override
  bool shouldRepaint(_FlowPainter old) =>
      old.sel != sel || old.held != held || old.night != night;
}
