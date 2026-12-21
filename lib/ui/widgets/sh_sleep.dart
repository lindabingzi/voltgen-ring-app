import 'package:material_ui/material_ui.dart';

import '../../theme/design_tokens.g.dart';
import '../css.dart';
import '../text.dart' hide CssText, CssLine, CssRun;
import 'sh_common.dart';
import 'sh_home.dart';
import 'sh_look.dart';
import 'sleep_cards.dart';

/// Dashed outline of a rounded rectangle (Chromium draws a [width] px dashed
/// border as dashes and gaps of about 3 px, spread evenly around).
class ShDashedBorder extends CustomPainter {
  const ShDashedBorder({
    required this.color,
    required this.width,
    required this.radius,
    this.dash = 3,
  });
  final Color color;
  final double width, radius, dash;

  @override
  void paint(Canvas canvas, Size size) {
    final r = (Offset.zero & size).deflate(width / 2);
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(r, Radius.circular(radius)));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    for (final m in path.computeMetrics()) {
      final n = (m.length / (dash * 2)).round().clamp(1, 1000);
      final step = m.length / n;
      for (var i = 0; i < n; i++) {
        canvas.drawPath(m.extractPath(i * step, i * step + step / 2), paint);
      }
    }
  }

  @override
  bool shouldRepaint(ShDashedBorder old) =>
      old.color != color || old.width != width || old.radius != radius;
}

/// Horizontal 1 px dashed line (CSS border-top: 1px dashed).
class ShDashedLine extends StatelessWidget {
  const ShDashedLine({super.key, required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size(double.infinity, 1),
    painter: _LinePainter(color),
  );
}

class _LinePainter extends CustomPainter {
  const _LinePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color;
    for (double x = 0; x < size.width; x += 6) {
      canvas.drawRect(Rect.fromLTWH(x, 0, 3, 1), p);
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) => old.color != color;
}

/// Dark summary card of a week or a month (design: KirokuWeek, KirokuMonth).
class ShPeriodHero extends StatelessWidget {
  const ShPeriodHero({
    super.key,
    required this.label,
    required this.number,
    required this.line,
    this.pill,
  });
  final String label, line;

  /// Value, unit, value, unit… as NumberWithUnits takes them.
  final List<String> number;

  /// Label and value of the score pill, if any.
  final (String, String)? pill;

  @override
  Widget build(BuildContext context) {
    final f = context.female;
    final soft = f ? DFColors.cFFD2BCCB : DColors.cFFC7C7CC;
    final glow = f ? DFColors.c6BE5788F : DColors.c1AFFFFFF;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(DRadius.r28),
        gradient: f
            ? shHeroGradient(true)
            : const LinearGradient(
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
            width: 240,
            height: 240,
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
                CssText(label, style: DText.s13w600.tint(soft)),
                const SizedBox(height: 10),
                NumberWithUnits(
                  number,
                  style: DText.s52w600h56.tint(DColors.cFFFFFFFF),
                  unitStyle: DText.s17w500h56.tint(soft),
                  unitPadding: number.length > 2
                      ? const EdgeInsets.fromLTRB(3, 0, 6, 0)
                      : const EdgeInsets.only(left: 4),
                ),
                if (pill case (final l, final v)) ...[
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
                          CssText(
                            l,
                            style: DText.s13w600.tint(DColors.cFFFFFFFF),
                          ),
                          const SizedBox(width: 6),
                          CssText(
                            v,
                            style: DText.s15w600.numeric.tint(
                              DColors.cFFFFFFFF,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                SizedBox(height: pill == null ? 10 : 14),
                CssText(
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

/// One night in the week chart.
class WeekNight {
  const WeekNight({
    required this.weekday,
    required this.day,
    required this.label,
    this.minutes,
    this.score,
    this.shares,
    this.low = false,
    this.open,
  });
  final String weekday, day;

  /// Read aloud, e.g. 12月6日(日) 7時間30分、スコア 93.
  final String label;

  /// Null for tonight (not slept yet).
  final int? minutes, score;

  /// Awake, REM, light and deep, in percent (top to bottom).
  final List<int>? shares;

  /// Score under 75: bold with a dot.
  final bool low;

  /// Design screen the column opens, if any.
  final String? open;
}

/// 夜ごとの睡眠時間とスコア: stacked stage bars, one per night.
class ShWeekBarsCard extends StatelessWidget {
  const ShWeekBarsCard({super.key, required this.nights, this.onOpen});
  final List<WeekNight> nights;
  final ValueChanged<String>? onOpen;

  Widget _bar(ShInk k, Map<Stage, Color> stage, WeekNight n) {
    final colors = [
      stage[Stage.awake]!,
      stage[Stage.rem]!,
      stage[Stage.light]!,
      stage[Stage.deep]!,
    ];
    final m = n.minutes;
    if (m == null) {
      return CustomPaint(
        painter: ShDashedBorder(
          color: k.chevron,
          width: cssBorder(1.5),
          radius: DRadius.r7,
        ),
        child: SizedBox(
          width: 26,
          height: 140,
          child: Center(
            child: CssText(
              '今\n夜',
              textAlign: TextAlign.center,
              style: DText.s10w400.copyWith(height: 1, color: k.faint),
            ),
          ),
        ),
      );
    }
    final shares = n.shares ?? const [0, 0, 0, 100];
    return ClipRRect(
      borderRadius: BorderRadius.circular(DRadius.r7),
      child: SizedBox(
        width: 26,
        height: (140 * m / 480).roundToDouble(),
        child: Builder(
          builder: (context) => CustomPaint(
            painter: _StackPainter(
              shares: shares,
              colors: colors,
              dpr: MediaQuery.devicePixelRatioOf(context),
            ),
          ),
        ),
      ),
    );
  }

  Widget _column(ShInk k, Map<Stage, Color> stage, WeekNight n) {
    final today = n.minutes == null;
    final score = DText.s13w600.numeric.copyWith(
      letterSpacing: 0,
      color: k.ink,
    );
    final col = Column(
      children: [
        SizedBox(
          height: 20,
          child: n.score == null
              ? null
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (n.low) ...[
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: k.ink,
                          borderRadius: BorderRadius.circular(DRadius.r3),
                        ),
                      ),
                      const SizedBox(width: 3),
                    ],
                    CssText(
                      '${n.score}',
                      style: n.low
                          ? score.copyWith(
                              fontWeight: FontWeight.w700,
                              fontVariations: const [FontVariation.weight(700)],
                            )
                          : score,
                    ),
                  ],
                ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 140,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: _bar(k, stage, n),
          ),
        ),
        const SizedBox(height: 6),
        CssText(
          n.weekday,
          style: today ? DText.s12w700.tint(k.ink) : DText.s12w400.tint(k.sub),
        ),
        CssText(
          n.day,
          style: DText.s11w400.numeric.copyWith(
            letterSpacing: 0,
            color: k.faint,
          ),
        ),
      ],
    );
    return Semantics(
      label: n.label,
      button: n.open != null,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: n.open == null ? null : () => onOpen?.call(n.open!),
        child: col,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final k = ShInk.of(context);
    final stage = stageColorsOf(context);
    return ShCard(
      radius: DRadius.r24,
      padding: const EdgeInsets.fromLTRB(14, 18, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: CssText(
                    '夜ごとの睡眠時間とスコア',
                    style: DText.s13w600.tint(k.sub),
                  ),
                ),
                CssText('グラフをタップ', style: DText.s12w400.tint(k.faint)),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Stack(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final n in nights) Expanded(child: _column(k, stage, n)),
                ],
              ),
              // 7 時間 line (140 * 420 / 480 = 122.5 from the bar foot).
              Positioned(
                left: 0,
                right: 0,
                top: 44,
                child: ExcludeSemantics(child: ShDashedLine(color: k.line)),
              ),
              Positioned(
                right: 2,
                top: 29,
                child: ExcludeSemantics(
                  child: CssText('7 時間', style: DText.s10w400.tint(k.faint)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 14,
            children: [
              for (final (c, t) in [
                (stage[Stage.deep]!, '深い'),
                (stage[Stage.light]!, '浅い'),
                (stage[Stage.rem]!, 'レム'),
                (stage[Stage.awake]!, '覚醒'),
              ])
                ShLegend(color: c, label: t, dot: 8),
            ],
          ),
        ],
      ),
    );
  }
}

/// Coloured dot and a label.
class ShLegend extends StatelessWidget {
  const ShLegend({
    super.key,
    required this.color,
    required this.label,
    required this.dot,
    this.outline = false,
  });
  final Color color;
  final String label;
  final double dot;
  final bool outline;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: dot,
        height: dot,
        decoration: BoxDecoration(
          color: outline ? null : color,
          border: outline ? Border.all(color: color) : null,
          borderRadius: BorderRadius.circular(dot / 2),
        ),
      ),
      const SizedBox(width: 5),
      CssText(label, style: DText.s12w400.tint(ShInk.of(context).sub)),
    ],
  );
}

/// One night in the bed and wake chart: minutes after 22:00.
class BedWake {
  const BedWake(this.bed, this.wake, {this.odd = false});
  final int bed, wake;

  /// Far from the other nights: drawn dark.
  final bool odd;
}

/// 就寝・起床時刻: one bar per night from bedtime to waking.
class ShBedWakeCard extends StatelessWidget {
  const ShBedWakeCard({
    super.key,
    required this.spread,
    required this.nights,
    required this.line,
  });
  final String spread, line;

  /// Seven slots; null for a night with nothing to show.
  final List<BedWake?> nights;

  @override
  Widget build(BuildContext context) {
    final f = context.female;
    final k = ShInk.of(context);
    final axis = DText.s10w400.numeric.copyWith(
      letterSpacing: 0,
      color: k.faint,
    );
    return ShCard(
      radius: DRadius.r24,
      padding: const EdgeInsets.fromLTRB(14, 18, 14, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: CssText('就寝・起床時刻', style: DText.s13w600.tint(k.sub)),
                ),
                CssText(
                  spread,
                  style: DText.s12w400.numeric.copyWith(
                    letterSpacing: 0,
                    color: k.faint,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          ExcludeSemantics(
            child: SizedBox(
              height: 120,
              child: Row(
                children: [
                  SizedBox(
                    width: 34,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        for (final (i, t) in const [
                          '22:00',
                          '0:00',
                          '2:00',
                          '4:00',
                          '6:00',
                          '8:00',
                        ].indexed)
                          Positioned(
                            right: 0,
                            top: -7.0 + 24 * i,
                            child: CssText(t, style: axis),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Stack(
                      children: [
                        for (final y in const [24.0, 48.0, 72.0, 96.0])
                          Positioned(
                            left: 0,
                            right: 0,
                            top: y,
                            child: ShDashedLine(color: k.line),
                          ),
                        Row(
                          children: [
                            for (final n in nights)
                              Expanded(
                                child: n == null
                                    ? const SizedBox(height: 120)
                                    : Stack(
                                        alignment: Alignment.topCenter,
                                        children: [
                                          const SizedBox(height: 120),
                                          Positioned(
                                            top: (n.bed * 0.2).roundToDouble(),
                                            child: Container(
                                              width: 8,
                                              height: ((n.wake - n.bed) * 0.2)
                                                  .roundToDouble(),
                                              decoration: BoxDecoration(
                                                color: n.odd
                                                    ? (f
                                                          ? DFColors.cFF3D2438
                                                          : DColors.cFF0A0A0C)
                                                    : stageColorsOf(
                                                        context,
                                                      )[Stage.light],
                                                borderRadius:
                                                    BorderRadius.circular(
                                                      DRadius.r4,
                                                    ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: CssText(line, style: DText.s13w400h19.css.tint(k.sub)),
          ),
        ],
      ),
    );
  }
}

/// A night in the month calendar.
enum MonthDayKind { blank, score, none, tonight, future }

class MonthDay {
  const MonthDay(this.kind, {this.day = 0, this.score, this.open});
  const MonthDay.blank() : this(MonthDayKind.blank);
  final MonthDayKind kind;
  final int day;
  final int? score;

  /// Design screen the day opens, if any.
  final String? open;
}

/// Month of scores as coloured circles (design: KirokuMonth).
class ShMonthCard extends StatelessWidget {
  const ShMonthCard({
    super.key,
    required this.month,
    required this.days,
    this.onOpen,
  });

  /// Month number, read aloud with the day (12月2日 記録なし).
  final int month;

  /// Week rows from Sunday, blanks included.
  final List<MonthDay> days;
  final ValueChanged<String>? onOpen;

  static const _weekdays = ['日', '月', '火', '水', '木', '金', '土'];

  Widget _cell(ShInk k, bool f, MonthDay d) {
    if (d.kind == MonthDayKind.blank) return const SizedBox(height: 58);
    final num = DText.s11w400h14.numeric.css.copyWith(letterSpacing: 0);
    final circleText = DText.s13w600.numeric.copyWith(letterSpacing: 0);
    final s = d.score ?? 0;
    Widget? circle = switch (d.kind) {
      MonthDayKind.score => Container(
        width: 34,
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: s >= 95
              ? (f ? DFColors.cFF8C3B5C : DColors.cFF5B57E8)
              : s >= 90
              ? (f ? DFColors.cFFF2A3B3 : DColors.cFF9C98FF)
              : (f ? DFColors.cFFFBE9EA : DColors.cFFEDEDF0),
          borderRadius: BorderRadius.circular(DRadius.r17),
        ),
        child: CssText(
          '$s',
          style: circleText.tint(
            s >= 95 || (s >= 90 && !f) ? DColors.cFFFFFFFF : k.ink,
          ),
        ),
      ),
      MonthDayKind.none => Container(
        width: 34,
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border.all(color: f ? DFColors.cFFE8DAD8 : DColors.cFFDCDCE0),
          borderRadius: BorderRadius.circular(DRadius.r17),
        ),
        child: CssText('–', style: DText.s13w600.tint(k.chevron)),
      ),
      MonthDayKind.tonight => CustomPaint(
        painter: ShDashedBorder(
          color: f ? DFColors.cFF3D2438 : DColors.cFF0A0A0C,
          width: cssBorder(1.5),
          radius: DRadius.r17,
        ),
        child: Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          child: CssText(
            '今夜',
            style: DText.s10w600.tint(
              f ? DFColors.cFF3D2438 : DColors.cFF0A0A0C,
            ),
          ),
        ),
      ),
      _ => null,
    };
    final cell = SizedBox(
      height: 58,
      child: Column(
        children: [
          CssText(
            '${d.day}',
            style: d.kind == MonthDayKind.tonight
                ? num.copyWith(
                    fontWeight: FontWeight.w700,
                    fontVariations: const [FontVariation.weight(700)],
                    color: k.ink,
                  )
                : num.tint(d.kind == MonthDayKind.future ? k.chevron : k.faint),
          ),
          if (circle != null) ...[const SizedBox(height: 3), circle],
        ],
      ),
    );
    final label = switch (d.kind) {
      MonthDayKind.score => '$month月${d.day}日 スコア $s',
      MonthDayKind.none => '$month月${d.day}日 記録なし',
      MonthDayKind.tonight => '$month月${d.day}日 今夜',
      _ => '$month月${d.day}日',
    };
    return Semantics(
      label: label,
      button: d.open != null,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: d.open == null ? null : () => onOpen?.call(d.open!),
        child: cell,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final f = context.female;
    final k = ShInk.of(context);
    return ShCard(
      radius: DRadius.r24,
      padding: const EdgeInsets.fromLTRB(10, 16, 10, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              for (final w in _weekdays)
                Expanded(
                  child: SizedBox(
                    height: 20,
                    child: Center(
                      child: CssText(w, style: DText.s11w500.tint(k.faint)),
                    ),
                  ),
                ),
            ],
          ),
          for (var r = 0; r < days.length; r += 7)
            Row(
              children: [
                for (var c = r; c < r + 7; c++)
                  Expanded(
                    child: c < days.length
                        ? _cell(k, f, days[c])
                        : const SizedBox(height: 58),
                  ),
              ],
            ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Wrap(
              spacing: 14,
              runSpacing: 6,
              children: [
                ShLegend(
                  color: f ? DFColors.cFF8C3B5C : DColors.cFF5B57E8,
                  label: '95 以上',
                  dot: 10,
                ),
                ShLegend(
                  color: f ? DFColors.cFFF2A3B3 : DColors.cFF9C98FF,
                  label: '90 以上',
                  dot: 10,
                ),
                ShLegend(
                  color: f ? DFColors.cFFFBE9EA : DColors.cFFEDEDF0,
                  label: '90 未満',
                  dot: 10,
                ),
                ShLegend(
                  color: k.chevron,
                  label: '記録なし',
                  dot: 10,
                  outline: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// No record for this night (design: KirokuNone).
class ShNoRecordCard extends StatelessWidget {
  const ShNoRecordCard({super.key, required this.watcher});
  final String watcher;

  @override
  Widget build(BuildContext context) {
    final f = context.female;
    final k = ShInk.of(context);
    return ShCard(
      radius: DRadius.r28,
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 36),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: f ? DFColors.cFFFBE9EA : null,
              border: f
                  ? null
                  : Border.all(color: DColors.cFFDCDCE0, width: cssBorder(1.5)),
              borderRadius: BorderRadius.circular(DRadius.r32),
            ),
            child: ShSvg(
              ShIcons.moon,
              size: 28,
              color: f ? DFColors.cFFA63D55 : DColors.cFFA1A1A6,
            ),
          ),
          const SizedBox(height: 18),
          CssText(
            f ? 'この夜の記録はないよ' : 'この夜の記録はありません',
            textAlign: TextAlign.center,
            style: DText.s20w700h28.css.tint(k.ink),
          ),
          const SizedBox(height: 8),
          CssText(
            f
                ? '$watcherをつけて眠ると、\n次の朝に記録が届くよ。\nつけない夜があっても、大丈夫。'
                : '$watcherをつけて眠ると、\n次の朝に記録が届きます。',
            textAlign: TextAlign.center,
            style: DText.s15w400h23.css.tint(k.sub),
          ),
        ],
      ),
    );
  }
}

/// 今夜のひと工夫: one suggestion after a low score (design: KirokuLow).
class ShTipCard extends StatefulWidget {
  const ShTipCard({
    super.key,
    required this.title,
    required this.line,
    required this.remindAt,
    this.onRemind,
    this.onRelax,
  });
  final String title, line, remindAt;

  /// Called with whether the reminder is now on.
  final ValueChanged<bool>? onRemind;
  final VoidCallback? onRelax;

  @override
  State<ShTipCard> createState() => _ShTipCardState();
}

class _ShTipCardState extends State<ShTipCard> {
  bool remind = false;

  @override
  Widget build(BuildContext context) {
    final f = context.female;
    final k = ShInk.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        color: DColors.cFFFFFFFF,
        borderRadius: BorderRadius.circular(DRadius.r24),
      ),
      // CSS inset box-shadow: drawn over the card, takes no room.
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(DRadius.r24),
        border: Border.all(
          color: f ? DFColors.cFFF2E8E4 : DColors.cFFDCDCE0,
          width: cssBorder(1.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: f ? DFColors.cFFFBE9EA : DColors.cFFF0F0F3,
                  borderRadius: BorderRadius.circular(DRadius.r16),
                ),
                child: ShSvg(
                  ShIcons.bulb,
                  size: 20,
                  color: f ? DFColors.cFFA63D55 : k.ink,
                ),
              ),
              const SizedBox(width: 8),
              CssText('今夜のひと工夫', style: DText.s13w600.tint(k.ink)),
            ],
          ),
          const SizedBox(height: 10),
          CssText(widget.title, style: DText.s19w700h27.css.tint(k.ink)),
          const SizedBox(height: 10),
          CssText.rich(
            cjkTrimmed(widget.line),
            style: DText.s14w400h21.css.tint(k.sub),
          ),
          const SizedBox(height: 14),
          Semantics(
            button: true,
            toggled: remind,
            child: GestureDetector(
              onTap: () {
                setState(() => remind = !remind);
                widget.onRemind?.call(remind);
              },
              child: Container(
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: f ? DFColors.cFF3D2438 : k.ink,
                  borderRadius: BorderRadius.circular(DRadius.r24),
                ),
                child: CssText(
                  remind
                      ? '${widget.remindAt} にお知らせします ✓'
                      : '${widget.remindAt} にお知らせする',
                  style: DText.s15w600.tint(DColors.cFFFFFFFF),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Semantics(
            button: true,
            child: GestureDetector(
              onTap: widget.onRelax,
              child: Container(
                height: 48,
                alignment: Alignment.center,
                foregroundDecoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(DRadius.r24),
                  border: Border.all(
                    color: f ? DFColors.cFFE8DAD8 : DColors.cFFD1D1D6,
                  ),
                ),
                child: CssText.rich(
                  cjkTrimmed('寝る前に「リラックスの時間」（3 分）'),
                  maxLines: 1,
                  style: DText.s15w600.tint(k.ink),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          CssText(
            '睡眠スコアが 75 点を下回った朝に、ひとつだけ出します。医師の診断に代わるものではありません。',
            style: DText.s12w400h17.css.tint(k.faint),
          ),
        ],
      ),
    );
  }
}

/// Stage segments stacked with 1.5 gaps, flex-sized as the prototype's
/// column. Each edge is snapped to a device pixel, as the browser snaps box
/// backgrounds, so the gaps are as crisp and as wide as in the prototype.
class _StackPainter extends CustomPainter {
  const _StackPainter({
    required this.shares,
    required this.colors,
    required this.dpr,
  });
  final List<int> shares;
  final List<Color> colors;
  final double dpr;

  static const _gap = 1.5;

  double _snap(double v) => (v * dpr).roundToDouble() / dpr;

  @override
  void paint(Canvas canvas, Size size) {
    final total = shares.fold<int>(0, (a, b) => a + b);
    if (total == 0) return;
    final free = size.height - _gap * (shares.length - 1);
    var y = 0.0;
    for (final (i, s) in shares.indexed) {
      final h = free * s / total;
      canvas.drawRect(
        Rect.fromLTRB(0, _snap(y), size.width, _snap(y + h)),
        Paint()..color = colors[i],
      );
      y += h + _gap;
    }
  }

  @override
  bool shouldRepaint(_StackPainter old) =>
      old.dpr != dpr || old.colors != colors || old.shares != shares;
}
