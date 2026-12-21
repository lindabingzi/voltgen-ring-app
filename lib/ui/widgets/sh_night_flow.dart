import 'package:material_ui/material_ui.dart';

import '../../theme/design_tokens.g.dart';
import '../css.dart';
import '../text.dart' hide CssText, CssLine, CssRun;
import 'sh_look.dart';
import 'sleep_cards.dart';

// Copy of NightFlowCard (sleep_cards.dart) whose hour marks can be given:
// the prototype's KirokuLow marks 2:00, 4:00, 6:00, which NightFlowCard's
// "an hour clear of bed and wake" rule drops. Unify later.

String _clock(int bedMinute, int m) {
  final t = (bedMinute + m) % 1440;
  return '${t ~/ 60}:${(t % 60).toString().padLeft(2, '0')}';
}

/// The night as four lanes; tap or drag to read one stretch
/// (design: Kiroku 「ひと晩の流れ」).
class ShNightFlowCard extends StatefulWidget {
  const ShNightFlowCard({
    super.key,
    required this.blocks,
    required this.total,
    required this.bedMinute,
    this.initial = 1,
    this.ticks,
  });
  final List<StageBlock> blocks;

  /// Length of the night in minutes, and bedtime as minutes after midnight.
  final int total, bedMinute;
  final int initial;

  /// Hour marks as minutes after midnight; by default every other hour,
  /// an hour clear of bed and wake.
  final List<int>? ticks;

  @override
  State<ShNightFlowCard> createState() => _ShNightFlowCardState();
}

class _ShNightFlowCardState extends State<ShNightFlowCard> {
  late int sel = widget.initial.clamp(0, widget.blocks.length - 1);
  bool held = false;

  int _pick(double dx, double width) {
    final m = (dx / width * widget.total).clamp(0, widget.total - 0.01);
    final i = widget.blocks.indexWhere(
      (b) => m >= b.start && m < b.start + b.minutes,
    );
    return i < 0 ? sel : i;
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.blocks[sel];
    final end = widget.bedMinute + widget.total;
    final ticks = <(String, double)>[];
    // Every other hour, keeping clear of the bed and wake labels
    // (prototype: 23:40 · 1:00 · 3:00 · 5:00 · 6:52).
    if (widget.ticks case final given?) {
      for (final t in given) {
        var m = t - widget.bedMinute;
        if (m < 0) m += 1440;
        ticks.add(('${(t ~/ 60) % 24}:00', m / widget.total));
      }
    } else {
      var h = (widget.bedMinute ~/ 60 + 1) * 60;
      if (h - widget.bedMinute < 60) h += 60;
      for (; h <= end - 60; h += 120) {
        ticks.add((
          '${(h ~/ 60) % 24}:00',
          (h - widget.bedMinute) / widget.total,
        ));
      }
    }
    final female = context.female;
    final k = ShInk.of(context);
    final colors = stageColorsOf(context);
    final lane = DText.s11w600;
    final axis = DText.s11w400.numeric.copyWith(
      letterSpacing: 0.22,
      color: k.faint,
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
      decoration: BoxDecoration(
        color: DColors.cFFFFFFFF,
        borderRadius: BorderRadius.circular(DRadius.r24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: CssText('ひと晩の流れ', style: DText.s13w600.tint(k.sub)),
              ),
              CssText('タップ・なぞって見る', style: DText.s12w400.tint(k.faint)),
            ],
          ),
          const SizedBox(height: 10),
          Semantics(
            liveRegion: true,
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: colors[s.stage],
                    borderRadius: BorderRadius.circular(DRadius.r5),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  // The range sits at the right edge (CSS margin-left:
                  // auto); both sides shrink only when the text is large.
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Flexible(
                        flex: 3,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Flexible(
                              child: CssText(
                                stageNames[s.stage]!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: DText.s15w600.tint(k.ink),
                              ),
                            ),
                            const SizedBox(width: 8),
                            NumberWithUnits(
                              ['${s.minutes}', '分'],
                              style: DText.s34w600h40.tint(k.ink),
                              unitStyle: DText.s14w500h40.tint(k.unit),
                              unitPadding: const EdgeInsets.only(left: 3),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        flex: 2,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: CssText(
                            '${_clock(widget.bedMinute, s.start)} – '
                            '${_clock(widget.bedMinute, s.start + s.minutes)}',
                            style: DText.s13w400.numeric.copyWith(
                              letterSpacing: 0.26,
                              color: k.sub,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 120,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 34,
                  child: ExcludeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final (t, c)
                            in female
                                ? const [
                                    ('覚醒', DFColors.cFF9A8A90),
                                    ('レム', DFColors.cFF8F74CF),
                                    ('浅い', DFColors.cFFD5718B),
                                    ('深い', DFColors.cFFC0466A),
                                  ]
                                : const [
                                    ('覚醒', DColors.cFF0A0A0C),
                                    ('レム', DColors.cFF3AA8D8),
                                    ('浅い', DColors.cFF0A0A0C),
                                    ('深い', DColors.cFF5B57E8),
                                  ])
                          SizedBox(
                            height: 30,
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: CssText(t, style: lane.tint(c)),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Semantics(
                    label: 'グラフをなぞると、その時間の眠りの段階を表示します',
                    child: LayoutBuilder(
                      builder: (context, c) => GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onPanDown: (d) => setState(() {
                          held = true;
                          sel = _pick(d.localPosition.dx, c.maxWidth);
                        }),
                        onPanUpdate: (d) => setState(
                          () => sel = _pick(d.localPosition.dx, c.maxWidth),
                        ),
                        onPanEnd: (_) => setState(() => held = false),
                        onPanCancel: () => setState(() => held = false),
                        child: CustomPaint(
                          size: Size(c.maxWidth, 120),
                          painter: _ShNightPainter(
                            blocks: widget.blocks,
                            total: widget.total,
                            ticks: [for (final t in ticks) t.$2],
                            sel: sel,
                            held: held,
                            colors: colors,
                            female: female,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(left: 42),
            child: SizedBox(
              height: 16,
              child: LayoutBuilder(
                builder: (context, c) => Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: 0,
                      child: CssText(_clock(widget.bedMinute, 0), style: axis),
                    ),
                    for (final (t, f) in ticks)
                      Positioned(
                        left: c.maxWidth * f,
                        child: FractionalTranslation(
                          translation: const Offset(-0.5, 0),
                          child: CssText(t, style: axis),
                        ),
                      ),
                    Positioned(
                      right: 0,
                      child: CssText(
                        _clock(widget.bedMinute, widget.total),
                        style: axis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShNightPainter extends CustomPainter {
  _ShNightPainter({
    required this.blocks,
    required this.total,
    required this.ticks,
    required this.sel,
    required this.held,
    required this.colors,
    required this.female,
  });
  final List<StageBlock> blocks;
  final int total, sel;
  final List<double> ticks;
  final bool held, female;
  final Map<Stage, Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    // SVG viewBox 280 x 120, stretched horizontally.
    final sx = size.width / 280;
    double x(num m) => m / total * 280;
    final grid = Paint()
      ..color = female ? DFColors.cFFEFE3DE : DColors.cFFE8E8ED
      ..strokeWidth = 1;
    for (final y in const [15.0, 45.0, 75.0, 105.0]) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    final dash = Paint()
      ..color = female ? DFColors.cFFEFE3DE : DColors.cFFE3E3E8
      ..strokeWidth = 1;
    for (final f in ticks) {
      // Round to 0.1 as the prototype's toFixed(1).
      final px = (f * 2800).round() / 10 * sx;
      for (double y = 0; y < 120; y += 5) {
        canvas.drawLine(Offset(px, y), Offset(px, (y + 2).clamp(0, 120)), dash);
      }
    }
    double fixed(double v) => (v * 10).round() / 10;
    for (var i = 1; i < blocks.length; i++) {
      final a = blocks[i].stage.index, b = blocks[i - 1].stage.index;
      final px = fixed(x(blocks[i].start) - 0.4) * sx;
      canvas.drawLine(
        Offset(px, (a < b ? a : b) * 30 + 15),
        Offset(px, (a > b ? a : b) * 30 + 15),
        Paint()
          ..color = (female ? DFColors.cFFD8C8CE : DColors.cFFC7C7CC)
              .withValues(alpha: held ? 0.3 : 1)
          ..strokeWidth = 1,
      );
    }
    for (final (i, bl) in blocks.indexed) {
      final l = bl.stage.index;
      final w = fixed((x(bl.minutes) - 0.8) < 1.6 ? 1.6 : x(bl.minutes) - 0.8);
      final h = i == sel ? 14.0 : 10.0;
      final y = i == sel ? l * 30 + 8.0 : l * 30 + 10.0;
      final r = Rect.fromLTWH(fixed(x(bl.start)) * sx, y, w * sx, h);
      // SVG rx=7 with ry auto: each radius clamps to half its side.
      final rad = Radius.elliptical(
        (7 * sx).clamp(0, r.width / 2),
        7.0.clamp(0, h / 2),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, rad),
        Paint()
          ..color = colors[bl.stage]!.withValues(
            alpha: held && i != sel ? 0.28 : 1,
          ),
      );
    }
  }

  @override
  bool shouldRepaint(_ShNightPainter old) =>
      old.sel != sel ||
      old.held != held ||
      old.blocks != blocks ||
      old.female != female;
}
