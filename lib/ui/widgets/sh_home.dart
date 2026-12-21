import 'dart:math' as math;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/design_tokens.g.dart';
import '../css.dart';
import '../icons.dart';
import '../text.dart' hide CssText, CssLine, CssRun;
import 'sh_look.dart';

/// Battery outline whose charge bar is [fill] wide (prototype: 10.6 full).
String shBatterySvg(double fill) =>
    '<svg viewBox="0 0 24 24" fill="none" stroke="#000" stroke-width="1.9" '
    'stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="7.5" '
    'width="16" height="9" rx="2"/><path d="M21 10.5v3"/><rect x="5.2" '
    'y="9.7" width="$fill" height="4.6" rx="0.6" fill="#000" stroke="none"/>'
    '</svg>';

const shBluetoothSvg =
    '<svg viewBox="0 0 24 24" fill="none" stroke="#000" stroke-width="2" '
    'stroke-linecap="round" stroke-linejoin="round"><path d="M7 7.5l10 9-5 '
    '4.5V3l5 4.5-10 9"/></svg>';

/// An SVG drawn in one colour.
class ShSvg extends StatelessWidget {
  const ShSvg(this.svg, {super.key, required this.size, required this.color});
  final String svg;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => SvgPicture.string(
    svg,
    width: size,
    height: size,
    colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
  );
}

/// A 26-high pill in the date header (battery, 未接続, 同期中).
class ShChip extends StatelessWidget {
  const ShChip({
    super.key,
    required this.children,
    this.background = DColors.cFFFFFFFF,
    this.onTap,
    this.label,
  });
  final List<Widget> children;
  final Color background;
  final VoidCallback? onTap;
  final String? label;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Semantics(
      label: label,
      button: onTap != null,
      excludeSemantics: label != null,
      child: Container(
        height: 26,
        padding: const EdgeInsets.symmetric(horizontal: DSpace.s10),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(DRadius.r13),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (i, c) in children.indexed) ...[
              if (i > 0) const SizedBox(width: 5),
              c,
            ],
          ],
        ),
      ),
    ),
  );
}

/// Battery level as the home page shows it.
enum ShBattery { normal, low, stale }

/// The battery chip: [level] percent, red when low, grey with the time of the
/// last reading when the ring is away.
class ShBatteryChip extends StatelessWidget {
  const ShBatteryChip({
    super.key,
    required this.level,
    this.kind = ShBattery.normal,
    this.since,
    this.onTap,
  });
  final int level;
  final ShBattery kind;
  final String? since;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = switch (kind) {
      ShBattery.normal => context.fm(DColors.cFF6E6E73, DFColors.cFF7B6A70),
      ShBattery.low => DColors.cFFD92D20,
      ShBattery.stale => context.fm(DColors.cFF86868B, DFColors.cFF9A8A90),
    };
    final f = context.female;
    final base = (kind == ShBattery.low ? DText.s13w600 : DText.s13w500).tint(
      color,
    );
    return ShChip(
      background: kind == ShBattery.low ? DColors.cFFFDECEA : DColors.cFFFFFFFF,
      onTap: onTap,
      label: switch (kind) {
        ShBattery.low => 'バッテリー $level%、${f ? '充電してね' : '充電してください'}',
        ShBattery.stale => 'バッテリー $level%（$since 時点）',
        ShBattery.normal => 'バッテリー $level%',
      },
      children: [
        ShSvg(
          // Prototype: the bar is 13.6 wide at 100% (10.6 at 78%).
          shBatterySvg((level.clamp(0, 100) * 1.36).round() / 10),
          size: 18,
          color: color,
        ),
        CssText('$level%', style: base.numeric.copyWith(letterSpacing: 0)),
        if (kind == ShBattery.low)
          CssText(f ? '充電してね' : '充電してください', style: base),
        if (kind == ShBattery.stale && since != null)
          CssText('$since 時点', style: DText.s12w500h22.lineNormal.tint(color)),
      ],
    );
  }
}

/// 未接続 chip.
class ShOfflineChip extends StatelessWidget {
  const ShOfflineChip({super.key});

  @override
  Widget build(BuildContext context) => ShChip(
    background: DColors.cFFFDECEA,
    children: [
      const ShSvg(shBluetoothSvg, size: 14, color: DColors.cFFD92D20),
      CssText('未接続', style: DText.s13w600.tint(DColors.cFFD92D20)),
    ],
  );
}

/// 同期中 chip with a turning ring.
class ShSyncChip extends StatelessWidget {
  const ShSyncChip({super.key});

  @override
  Widget build(BuildContext context) => ShChip(
    children: [
      const ShSpinner(),
      CssText(
        '同期中',
        style: DText.s13w500.tint(
          context.fm(DColors.cFF6E6E73, DFColors.cFF7B6A70),
        ),
      ),
    ],
  );
}

/// CSS: a 10 px box with a 2 px border whose top side is transparent,
/// turning once a second.
class ShSpinner extends StatefulWidget {
  const ShSpinner({super.key});

  @override
  State<ShSpinner> createState() => _ShSpinnerState();
}

class _ShSpinnerState extends State<ShSpinner>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RotationTransition(
      turns: _c,
      child: CustomPaint(
        size: const Size(14, 14),
        painter: _SpinPainter(
          context.fm(DColors.cFF0A0A0C, DFColors.cFF33262B),
        ),
      ),
    ),
  );
}

class _SpinPainter extends CustomPainter {
  const _SpinPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawArc(
      Rect.fromLTWH(1, 1, size.width - 2, size.height - 2),
      -math.pi / 4,
      math.pi * 1.5,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_SpinPainter old) => old.color != color;
}

/// Date title with chips on the right (home page header).
class ShDateHeader extends StatelessWidget {
  const ShDateHeader({super.key, required this.date, required this.chips});
  final String date;
  final List<Widget> chips;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: CssText(
              date,
              maxLines: 1,
              style: DText.s15w700h26.css.tint(
                context.fm(DColors.cFF0A0A0C, DFColors.cFF33262B),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        for (final (i, c) in chips.indexed) ...[
          if (i > 0) const SizedBox(width: 6),
          c,
        ],
      ],
    ),
  );
}

class ShMetric {
  const ShMetric(this.label, this.dot, this.value, {this.unit, this.onTap});
  final String label, value;
  final String? unit;
  final Color dot;
  final VoidCallback? onTap;
}

/// Three numbers in one white card; [muted] greys the numbers (old data).
class ShMetricTrio extends StatelessWidget {
  const ShMetricTrio({super.key, required this.metrics, this.muted = false});
  final List<ShMetric> metrics;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final f = context.female;
    final sub = f ? DFColors.cFF7B6A70 : DColors.cFF6E6E73;
    final line = f ? 30.0 : 32.0;
    return Container(
      padding: EdgeInsets.symmetric(vertical: f ? 16 : 22, horizontal: 4),
      decoration: BoxDecoration(
        color: DColors.cFFFFFFFF,
        borderRadius: BorderRadius.circular(DRadius.r20),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, m) in metrics.indexed)
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: m.onTap,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      vertical: 2,
                      horizontal: f ? 14 : 12,
                    ),
                    decoration: i == 0
                        ? null
                        : BoxDecoration(
                            border: Border(
                              left: BorderSide(
                                color: f
                                    ? DFColors.cFFEFE3DE
                                    : DColors.cFFE8E8ED,
                                width: cssHairline,
                              ),
                            ),
                          ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: m.dot,
                                borderRadius: BorderRadius.circular(DRadius.r3),
                              ),
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: CssText(
                                m.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: DText.s12w600h16.css.tint(sub),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: f ? 8 : 10),
                        CssInline([
                          CssRun(
                            m.value,
                            style: (f ? DFText.s26w600h30 : DText.s27w600h32)
                                .numeric
                                .css
                                .tint(
                                  muted
                                      ? (f
                                            ? DFColors.cFFA89AA0
                                            : DColors.cFFA1A1A6)
                                      : (f
                                            ? DFColors.cFF33262B
                                            : DColors.cFF0A0A0C),
                                ),
                          ),
                          if (m.unit case final unit?)
                            CssRun(
                              unit,
                              style: DText.s13w600.copyWith(
                                height: line / 13,
                                letterSpacing: 0,
                                color: sub,
                              ),
                              padding: const EdgeInsets.only(left: 2),
                            ),
                        ]),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// 生理周期 on the female home page: day of the cycle, phase, next period, a
/// line about the phase.
class ShCycle {
  const ShCycle({
    required this.day,
    required this.phase,
    required this.next,
    required this.line,
  });
  final int day;
  final String phase, next, line;
}

class ShCycleCard extends StatelessWidget {
  const ShCycleCard({super.key, required this.cycle, this.onTap});
  final ShCycle cycle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
        decoration: BoxDecoration(
          color: DFColors.cFFFFFFFF,
          borderRadius: BorderRadius.circular(DRadius.r24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 18,
              // A taller line (CSS line box) overflows evenly, as in flex.
              child: OverflowBox(
                maxHeight: double.infinity,
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: DFColors.cFFE5788F,
                        borderRadius: BorderRadius.circular(DRadius.r4),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: CssText(
                        '生理周期',
                        style: DFText.s13w600.tint(DFColors.cFF7B6A70),
                      ),
                    ),
                    const VIconView(
                      VIcon.chevron,
                      size: 16,
                      color: DFColors.cFFD8C8CE,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 26,
              // A taller line (CSS line box) overflows evenly, as in flex.
              child: OverflowBox(
                maxHeight: double.infinity,
                child: Row(
                  children: [
                    CssInline([
                      CssRun(
                        '${cycle.day}',
                        style: DFText.s22w600h26.numeric.css.tint(
                          DFColors.cFF33262B,
                        ),
                      ),
                      CssRun(
                        '日目',
                        style: DFText.s12w500h26.css
                            .tint(DFColors.cFF7B6A70)
                            .copyWith(letterSpacing: 0),
                        padding: const EdgeInsets.only(left: 2),
                      ),
                    ]),
                    const SizedBox(width: 8),
                    ShPhaseChip(cycle.phase),
                    const SizedBox(width: 8),
                    Expanded(
                      child: CssText(
                        cycle.next,
                        maxLines: 1,
                        textAlign: TextAlign.right,
                        style: DFText.s13w400h18.tint(DFColors.cFF7B6A70),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            CssText(
              cycle.line,
              style: DFText.s14w400h21.css.tint(DFColors.cFF33262B),
            ),
          ],
        ),
      ),
    ),
  );
}

/// A cycle note on female pages (周期と眠り, 来週のからだ): label, the
/// cycle phase and a line about it.
class ShCycleNoteCard extends StatelessWidget {
  const ShCycleNoteCard({
    super.key,
    required this.label,
    required this.phase,
    required this.line,
    this.radius = DRadius.r22,
    this.onTap,
  });
  final String label, phase, line;
  final double radius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 18, 16),
        decoration: BoxDecoration(
          color: DFColors.cFFFFFFFF,
          borderRadius: BorderRadius.circular(radius),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: DFColors.cFFE5788F,
                          borderRadius: BorderRadius.circular(DRadius.r4),
                        ),
                      ),
                      const SizedBox(width: 6),
                      CssText(
                        label,
                        style: DFText.s13w600h18.css.tint(DFColors.cFF7B6A70),
                      ),
                      const SizedBox(width: 8),
                      ShPhaseChip(phase),
                    ],
                  ),
                  const SizedBox(height: 6),
                  CssText(
                    line,
                    style: DFText.s15w400h22.css.tint(DFColors.cFF33262B),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            const VIconView(VIcon.chevron, size: 16, color: DFColors.cFFD8C8CE),
          ],
        ),
      ),
    ),
  );
}

/// Pink 22-high chip with the cycle phase (生理のあと).
class ShPhaseChip extends StatelessWidget {
  const ShPhaseChip(this.phase, {super.key, this.lineHeight});
  final String phase;

  /// The line height the chip inherits (CSS), e.g. 22 in a list title;
  /// none is `normal`.
  final double? lineHeight;

  @override
  Widget build(BuildContext context) => Container(
    height: 22,
    padding: const EdgeInsets.symmetric(horizontal: 9),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: DFColors.cFFFBE9EA,
      borderRadius: BorderRadius.circular(DRadius.r11),
    ),
    child: CssText(
      phase,
      style: DFText.s12w600
          .copyWith(
            height: lineHeight == null
                ? null
                : lineHeight! / DFText.s12w600.fontSize!,
          )
          .tint(DFColors.cFFA63D55),
    ),
  );
}

/// Dark blue card with a label and a two-line message (no night to show).
class ShNoticeHero extends StatelessWidget {
  const ShNoticeHero({
    super.key,
    required this.label,
    required this.message,
    this.onTap,
  });
  final String label, message;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(DRadius.r28),
        gradient: shHeroGradient(context.female),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -60,
            top: -70,
            width: 250,
            height: 250,
            child: ExcludeSemantics(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    radius: 0.5,
                    stops: [0, 0.7],
                    colors: [
                      context.fm(DColors.c1AFFFFFF, DFColors.c6BE5788F),
                      context
                          .fm(DColors.c1AFFFFFF, DFColors.c6BE5788F)
                          .withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CssText(
                  label,
                  style: DText.s13w600h18.css.tint(
                    context.fm(DColors.cFFC7C7CC, DFColors.cFFD2BCCB),
                  ),
                ),
                const SizedBox(height: 10),
                CssText(
                  message,
                  style: DText.s22w700h31.css.tint(DColors.cFFFFFFFF),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// 最後の記録 row: the last night that was recorded.
class ShLastRecordRow extends StatelessWidget {
  const ShLastRecordRow({
    super.key,
    required this.duration,
    required this.when,
    this.onTap,
  });
  final String duration, when;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final f = context.female;
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.fromLTRB(18, 0, 16, 0),
          decoration: BoxDecoration(
            color: DColors.cFFFFFFFF,
            borderRadius: BorderRadius.circular(DRadius.r20),
          ),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: f ? DFColors.cFF9A4F78 : DColors.cFF0A0A0C,
                  borderRadius: BorderRadius.circular(DRadius.r4),
                ),
              ),
              const SizedBox(width: 8),
              CssText(
                '最後の記録',
                style: DText.s14w600.tint(
                  f ? DFColors.cFF33262B : DColors.cFF3A3A3C,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: CssText.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: duration,
                        style: DText.s17w600.numeric.copyWith(
                          letterSpacing: 0,
                          color: f ? DFColors.cFF33262B : DColors.cFF0A0A0C,
                        ),
                      ),
                      TextSpan(text: ' ・ $when'),
                    ],
                  ),
                  textAlign: TextAlign.right,
                  style: DText.s14w400.tint(
                    f ? DFColors.cFF7B6A70 : DColors.cFF6E6E73,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              VIconView(
                VIcon.chevron,
                size: 16,
                color: f ? DFColors.cFFD8C8CE : DColors.cFFC7C7CC,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Black 52-high pill button.
}

class ShPrimaryButton extends StatelessWidget {
  const ShPrimaryButton({super.key, required this.label, this.onTap});
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        height: 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: context.fm(DColors.cFF0A0A0C, DFColors.cFF3D2438),
          borderRadius: BorderRadius.circular(DRadius.r26),
        ),
        child: CssText(label, style: DText.s16w600.tint(DColors.cFFFFFFFF)),
      ),
    ),
  );
}

/// The ring has not been seen for days: reconnect, or get help.
class ShOfflineCard extends StatelessWidget {
  const ShOfflineCard({
    super.key,
    required this.title,
    this.onReconnect,
    this.onHelp,
  });
  final String title;
  final VoidCallback? onReconnect, onHelp;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: DColors.cFFFFFFFF,
      borderRadius: BorderRadius.circular(DRadius.r20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CssText(
          title,
          style: DText.s20w700h28.css.tint(
            context.fm(DColors.cFF0A0A0C, DFColors.cFF33262B),
          ),
        ),
        const SizedBox(height: 16),
        ShPrimaryButton(label: 'もう一度つなぐ', onTap: onReconnect),
        const SizedBox(height: 2),
        Semantics(
          button: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onHelp,
            child: Container(
              height: 44,
              alignment: Alignment.center,
              child: CssText(
                'つながらないときは',
                style: DText.s15w500.tint(
                  context.fm(DColors.cFF6E6E73, DFColors.cFF7B6A70),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Last night is still coming over from the ring.
class ShSyncCard extends StatelessWidget {
  const ShSyncCard({super.key, required this.percent});
  final int percent;

  @override
  Widget build(BuildContext context) {
    final f = context.female;
    final sub = f ? DFColors.cFF7B6A70 : DColors.cFF6E6E73;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      decoration: BoxDecoration(
        color: DColors.cFFFFFFFF,
        borderRadius: BorderRadius.circular(DRadius.r20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: f ? DFColors.cFF9A4F78 : DColors.cFF0A0A0C,
                  borderRadius: BorderRadius.circular(DRadius.r4),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: CssText(
                  f ? 'きのうの眠り' : '昨夜の眠り',
                  style: DText.s13w600.tint(sub),
                ),
              ),
              const SizedBox(width: 6),
              CssText('同期中 $percent%', style: DText.s13w400.tint(sub)),
            ],
          ),
          const SizedBox(height: 14),
          CssText(
            f ? 'きのうの記録を\n同期しているよ' : '昨夜の記録を\n同期しています',
            style: DText.s20w700h28.css.tint(
              f ? DFColors.cFF33262B : DColors.cFF0A0A0C,
            ),
          ),
          const SizedBox(height: 14),
          Semantics(
            value: '$percent%',
            child: Container(
              height: 4,
              alignment: Alignment.centerLeft,
              decoration: BoxDecoration(
                color: f ? DFColors.cFFF2E8E4 : DColors.cFFEDEDF1,
                borderRadius: BorderRadius.circular(DRadius.r2),
              ),
              child: FractionallySizedBox(
                widthFactor: percent / 100,
                child: Container(
                  decoration: BoxDecoration(
                    color: f ? DFColors.cFF3D2438 : DColors.cFF1C1C1E,
                    borderRadius: BorderRadius.circular(DRadius.r2),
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
