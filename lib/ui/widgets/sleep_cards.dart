import 'package:material_ui/material_ui.dart';

import '../../theme/design_tokens.g.dart';
import '../icons.dart';
import '../text.dart';
import 'sh_look.dart';

/// Sleep stage, top lane first (prototype order: 覚醒, レム, 浅い, 深い).
enum Stage { awake, rem, light, deep }

/// One stretch of the night: [start] minutes after bedtime, for [minutes].
class StageBlock {
  const StageBlock(this.stage, this.start, this.minutes);
  final Stage stage;
  final int start, minutes;
}

const stageNames = {
  Stage.awake: '覚醒',
  Stage.rem: 'レム睡眠',
  Stage.light: '浅い睡眠',
  Stage.deep: '深い睡眠',
};

const stageColors = {
  Stage.awake: DColors.cFFD1D1D6,
  Stage.rem: DColors.cFF64D2FF,
  Stage.light: DColors.cFF9C98FF,
  Stage.deep: DColors.cFF5B57E8,
};

/// Stage colours of the female look.
const stageColorsFemale = {
  Stage.awake: DFColors.cFFF4B58A,
  Stage.rem: DFColors.cFFB9A0E6,
  Stage.light: DFColors.cFFF2A3B3,
  Stage.deep: DFColors.cFFD9567A,
};

/// [stageColors] or [stageColorsFemale], as the page's look.
Map<Stage, Color> stageColorsOf(BuildContext context) =>
    context.female ? stageColorsFemale : stageColors;

/// A number followed by small units, e.g. 7時間12分, on one CSS line box.
///
/// [parts] alternates value, unit, value, unit. The unit is a baseline-aligned
/// box carrying the number's line height, as a mixed-size CSS line does.
class NumberWithUnits extends StatelessWidget {
  const NumberWithUnits(
    this.parts, {
    super.key,
    required this.style,
    required this.unitStyle,
    required this.unitPadding,
    this.lastUnitPadding,
  });
  final List<String> parts;
  final TextStyle style, unitStyle;
  final EdgeInsets unitPadding;
  final EdgeInsets? lastUnitPadding;

  @override
  Widget build(BuildContext context) {
    final lineHeight = style.height! * style.fontSize!;
    final unit = unitStyle.copyWith(
      height: lineHeight / unitStyle.fontSize!,
      letterSpacing: 0,
      leadingDistribution: TextLeadingDistribution.even,
    );
    return Text.rich(
      TextSpan(
        children: [
          for (var i = 0; i < parts.length; i++)
            if (i.isEven)
              TextSpan(text: parts[i])
            else
              WidgetSpan(
                alignment: PlaceholderAlignment.baseline,
                baseline: TextBaseline.alphabetic,
                child: Padding(
                  padding: i == parts.length - 1
                      ? (lastUnitPadding ?? unitPadding)
                      : unitPadding,
                  child: Text(parts[i], style: unit),
                ),
              ),
        ],
      ),
      maxLines: 1,
      style: style.numeric.css,
    );
  }
}

/// Night title with previous / next arrows (design: Kiroku header).
class NightHeader extends StatelessWidget {
  const NightHeader({super.key, required this.title, this.onPrev, this.onNext});
  final String title;
  final VoidCallback? onPrev, onNext;

  Widget _arrow(ShInk k, VIcon icon, String label, VoidCallback? onTap) =>
      Semantics(
        button: true,
        enabled: onTap != null,
        label: label,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: DColors.cFFFFFFFF,
              borderRadius: BorderRadius.circular(DRadius.r16),
            ),
            child: VIconView(
              icon,
              size: 16,
              color: onTap == null ? k.chevron : k.ink,
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final k = ShInk.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DText.s15w700h26.css.copyWith(
                  letterSpacing: 0.15,
                  color: k.ink,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          _arrow(k, VIcon.chevronLeft, '前の夜', onPrev),
          const SizedBox(width: 8),
          _arrow(k, VIcon.chevron, '次の夜', onNext),
        ],
      ),
    );
  }
}

/// 日 / 週 / 月 switch.
class PeriodSwitch extends StatelessWidget {
  const PeriodSwitch({super.key, required this.current, this.onChanged});
  final int current;
  final ValueChanged<int>? onChanged;

  @override
  Widget build(BuildContext context) {
    final k = ShInk.of(context);
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: k.line,
        borderRadius: BorderRadius.circular(DRadius.r10),
      ),
      child: Row(
        children: [
          for (final (i, t) in const ['日', '週', '月'].indexed)
            Expanded(
              child: Semantics(
                button: true,
                selected: i == current,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged?.call(i),
                  child: Container(
                    height: 30,
                    alignment: Alignment.center,
                    decoration: i == current
                        ? BoxDecoration(
                            color: DColors.cFFFFFFFF,
                            borderRadius: BorderRadius.circular(DRadius.r8),
                            boxShadow: const [
                              BoxShadow(
                                color: DColors.c14000000,
                                offset: Offset(0, 1),
                                blurRadius: 2,
                              ),
                            ],
                          )
                        : null,
                    child: Text(
                      t,
                      style: i == current
                          ? DText.s13w600.tint(k.ink)
                          : DText.s13w400.tint(k.sub),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Dark summary card of one night (design: Kiroku hero).
class NightHeroCard extends StatelessWidget {
  const NightHeroCard({
    super.key,
    this.label = '睡眠時間',
    this.range,
    required this.hours,
    required this.minutes,
    this.scoreLabel = '睡眠スコア',
    required this.score,
    this.shares,
    required this.line,
  });
  final String label, scoreLabel, line;

  /// Bed and wake time, shown right of the label.
  final String? range;
  final int hours, minutes, score;

  /// Percent of the night in deep, light, REM and awake; no bar when null.
  final List<int>? shares;

  static const _barColors = [
    DColors.cFF6E6AF0,
    DColors.cFF9C98FF,
    DColors.cFF64D2FF,
    DColors.cFF48484A,
  ];
  static const _barColorsFemale = [
    DFColors.cFFD9567A,
    DFColors.cFFF2A3B3,
    DFColors.cFFB9A0E6,
    DFColors.cFFF4B58A,
  ];

  @override
  Widget build(BuildContext context) {
    final f = context.female;
    final soft = f ? DFColors.cFFD2BCCB : DColors.cFFC7C7CC;
    final glow = f ? DFColors.c6BE5788F : DColors.c1AFFFFFF;
    final barColors = f ? _barColorsFemale : _barColors;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(DRadius.r28),
        gradient: f
            ? shHeroGradient(true)
            : const LinearGradient(
                // CSS 160deg
                begin: Alignment(-0.34, -0.94),
                end: Alignment(0.34, 0.94),
                colors: [DColors.cFF1C1C1E, DColors.cFF0A0A0C],
              ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -60,
            top: -70,
            width: f ? 250 : 240,
            height: f ? 250 : 240,
            child: ExcludeSemantics(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    radius: 0.5,
                    stops: const [0, 0.7],
                    colors: [glow, glow.withValues(alpha: 0)],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Expanded(
                      child: Text(label, style: DText.s13w600.tint(soft)),
                    ),
                    if (range != null)
                      Text(
                        range!,
                        style: DText.s13w400.numeric.copyWith(
                          letterSpacing: 0.26,
                          color: soft,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                NumberWithUnits(
                  ['$hours', '時間', '$minutes', '分'],
                  style: DText.s52w600h56.tint(DColors.cFFFFFFFF),
                  unitStyle: DText.s17w500h56.tint(soft),
                  unitPadding: const EdgeInsets.fromLTRB(3, 0, 6, 0),
                ),
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    height: 28,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: f ? DFColors.c24FFFFFF : DColors.c1FFFFFFF,
                      borderRadius: BorderRadius.circular(DRadius.r14),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          scoreLabel,
                          style: DText.s13w600.tint(DColors.cFFFFFFFF),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '$score',
                          style: DText.s15w600.numeric.tint(DColors.cFFFFFFFF),
                        ),
                      ],
                    ),
                  ),
                ),
                if (shares case final shares?) ...[
                  const SizedBox(height: 22),
                  ExcludeSemantics(
                    child: SizedBox(
                      height: 6,
                      child: LayoutBuilder(
                        builder: (context, c) {
                          // CSS: percentage widths plus 3 px gaps overflow the
                          // row, so flex-shrink takes the gaps from each part in
                          // proportion to its width.
                          final room = c.maxWidth - 3 * (shares.length - 1);
                          return Row(
                            children: [
                              for (final (i, p) in shares.indexed) ...[
                                if (i > 0) const SizedBox(width: 3),
                                Container(
                                  width: room * p / 100,
                                  decoration: BoxDecoration(
                                    color: barColors[i],
                                    borderRadius: BorderRadius.circular(
                                      DRadius.r2,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Text(
                  line,
                  style: DText.s15w400h23.css.tint(
                    f ? DFColors.cFFE3D4DD : DColors.cFFEDEDF0,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _clock(int bedMinute, int m) {
  final t = (bedMinute + m) % 1440;
  return '${t ~/ 60}:${(t % 60).toString().padLeft(2, '0')}';
}

/// The night as four lanes; tap or drag to read one stretch
/// (design: Kiroku 「ひと晩の流れ」).
class NightFlowCard extends StatefulWidget {
  const NightFlowCard({
    super.key,
    required this.blocks,
    required this.total,
    required this.bedMinute,
    this.initial = 1,
  });
  final List<StageBlock> blocks;

  /// Length of the night in minutes, and bedtime as minutes after midnight.
  final int total, bedMinute;
  final int initial;

  @override
  State<NightFlowCard> createState() => _NightFlowCardState();
}

class _NightFlowCardState extends State<NightFlowCard> {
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
    var h = (widget.bedMinute ~/ 60 + 1) * 60;
    if (h - widget.bedMinute < 60) h += 60;
    for (; h <= end - 60; h += 120) {
      ticks.add((
        '${(h ~/ 60) % 24}:00',
        (h - widget.bedMinute) / widget.total,
      ));
    }
    final f = context.female;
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
              Expanded(child: Text('ひと晩の流れ', style: DText.s13w600.tint(k.sub))),
              Text('タップ・なぞって見る', style: DText.s12w400.tint(k.faint)),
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
                              child: Text(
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
                          child: Text(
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
                            in f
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
                              child: Text(t, style: lane.tint(c)),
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
                          painter: _NightPainter(
                            blocks: widget.blocks,
                            total: widget.total,
                            ticks: [for (final t in ticks) t.$2],
                            sel: sel,
                            held: held,
                            colors: colors,
                            female: f,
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
                      child: Text(_clock(widget.bedMinute, 0), style: axis),
                    ),
                    for (final (t, f) in ticks)
                      Positioned(
                        left: c.maxWidth * f,
                        child: FractionalTranslation(
                          translation: const Offset(-0.5, 0),
                          child: Text(t, style: axis),
                        ),
                      ),
                    Positioned(
                      right: 0,
                      child: Text(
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

class _NightPainter extends CustomPainter {
  _NightPainter({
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
  bool shouldRepaint(_NightPainter old) =>
      old.sel != sel ||
      old.held != held ||
      old.blocks != blocks ||
      old.female != female;
}

/// A short daytime nap (design: Kiroku 昼寝 card).
class NapCard extends StatelessWidget {
  const NapCard({
    super.key,
    required this.when,
    required this.line,
    required this.minutes,
  });
  final String when, line;
  final int minutes;

  @override
  Widget build(BuildContext context) {
    final f = context.female;
    final k = ShInk.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 18),
      decoration: BoxDecoration(
        color: DColors.cFFFFFFFF,
        borderRadius: BorderRadius.circular(DRadius.r22),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: k.soft,
              borderRadius: BorderRadius.circular(DRadius.r20),
            ),
            child: VIconView(
              VIcon.sun,
              size: 22,
              color: f ? DFColors.cFF9A8A90 : k.ink,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('昼寝', style: DText.s13w600.tint(k.sub)),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        when,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: DText.s12w400.numeric.copyWith(
                          letterSpacing: 0.24,
                          color: k.faint,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(line, style: DText.s13w400.tint(k.sub)),
              ],
            ),
          ),
          const SizedBox(width: 14),
          NumberWithUnits(
            ['$minutes', '分'],
            style: DText.s24w600h28.tint(k.ink),
            unitStyle: DText.s13w500h28.tint(k.unit),
            unitPadding: const EdgeInsets.only(left: 2),
          ),
        ],
      ),
    );
  }
}

/// Section title such as 睡眠ステージ.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: DText.s17w700h22.css.tint(ShInk.of(context).ink),
      ),
    ),
  );
}

/// One stage in the 2 x 2 grid.
class StageStat {
  const StageStat(
    this.stage,
    this.percent,
    this.minutes,
    this.note, {
    this.strong = false,
  });
  final Stage stage;
  final int percent, minutes;
  final String note;

  /// The note differs from usual and is shown dark and bold.
  final bool strong;
}

class StageGrid extends StatelessWidget {
  const StageGrid({super.key, required this.stats});
  final List<StageStat> stats;

  Widget _card(BuildContext context, StageStat s) {
    final k = ShInk.of(context);
    final h = s.minutes ~/ 60, m = s.minutes % 60;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: DColors.cFFFFFFFF,
        borderRadius: BorderRadius.circular(DRadius.r22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: stageColorsOf(context)[s.stage],
                  borderRadius: BorderRadius.circular(DRadius.r4),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  stageNames[s.stage]!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DText.s13w600.tint(k.sub),
                ),
              ),
              Text(
                '${s.percent}%',
                style: DText.s12w400.numeric.copyWith(
                  letterSpacing: 0,
                  color: k.faint,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          NumberWithUnits(
            h > 0 ? ['$h', '時間', '$m', '分'] : ['$m', '分'],
            style: DText.s24w600h28.tint(k.ink),
            unitStyle: DText.s13w500h28.tint(k.unit),
            unitPadding: const EdgeInsets.symmetric(horizontal: 2),
            lastUnitPadding: const EdgeInsets.only(left: 2),
          ),
          const SizedBox(height: 8),
          Text(
            s.note,
            style: s.strong
                ? DText.s12w600.tint(k.ink)
                : DText.s12w400.tint(k.faint),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var r = 0; r < stats.length; r += 2) ...[
        if (r > 0) const SizedBox(height: 10),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _card(context, stats[r])),
              const SizedBox(width: 10),
              Expanded(
                child: r + 1 < stats.length
                    ? _card(context, stats[r + 1])
                    : const SizedBox(),
              ),
            ],
          ),
        ),
      ],
    ],
  );
}

/// Label, usual value and tonight's value (design: いつもと比べて).
class CompareRow {
  const CompareRow(this.label, this.usual, this.value);
  final String label, usual, value;
}

class CompareList extends StatelessWidget {
  const CompareList({super.key, required this.rows});
  final List<CompareRow> rows;

  @override
  Widget build(BuildContext context) {
    final k = ShInk.of(context);
    return Container(
      padding: const EdgeInsets.only(left: 20),
      decoration: BoxDecoration(
        color: DColors.cFFFFFFFF,
        borderRadius: BorderRadius.circular(DRadius.r22),
      ),
      child: Column(
        children: [
          for (final (i, r) in rows.indexed)
            Container(
              padding: const EdgeInsets.fromLTRB(0, 14, 20, 14),
              decoration: i == 0
                  ? null
                  : BoxDecoration(
                      border: Border(
                        top: BorderSide(color: k.line, width: 0.5),
                      ),
                    ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(r.label, style: DText.s15w400.tint(k.ink)),
                        const SizedBox(height: 3),
                        Text(r.usual, style: DText.s13w400.tint(k.faint)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(r.value, style: DText.s17w600.numeric.tint(k.ink)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// White row with a leading icon and a chevron (design: すべてのデータ).
class LinkRow extends StatelessWidget {
  const LinkRow({
    super.key,
    required this.icon,
    required this.title,
    this.onTap,
  });
  final VIcon icon;
  final String title;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final k = ShInk.of(context);
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.only(left: 18),
          decoration: BoxDecoration(
            color: DColors.cFFFFFFFF,
            borderRadius: BorderRadius.circular(DRadius.r20),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 24,
                child: Center(child: VIconView(icon, size: 22, color: k.ink)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Container(
                  constraints: const BoxConstraints(minHeight: 54),
                  padding: const EdgeInsets.fromLTRB(0, 12, 18, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: DText.s16w400h22.css.tint(k.ink),
                        ),
                      ),
                      // The default prototype keeps an empty value slot
                      // (gap 8 + 6); the female one does not.
                      SizedBox(width: context.female ? 8 : 14),
                      VIconView(VIcon.chevron, size: 16, color: k.chevron),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
