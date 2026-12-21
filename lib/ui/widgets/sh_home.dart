import 'dart:math' as math;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/design_tokens.g.dart';
import '../icons.dart';
import '../text.dart';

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
      ShBattery.normal => DColors.cFF6E6E73,
      ShBattery.low => DColors.cFFD92D20,
      ShBattery.stale => DColors.cFF86868B,
    };
    final base = (kind == ShBattery.low ? DText.s13w600 : DText.s13w500).tint(
      color,
    );
    return ShChip(
      background: kind == ShBattery.low ? DColors.cFFFDECEA : DColors.cFFFFFFFF,
      onTap: onTap,
      label: switch (kind) {
        ShBattery.low => 'バッテリー $level%、充電してください',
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
        Text('$level%', style: base.numeric.copyWith(letterSpacing: 0)),
        if (kind == ShBattery.low) Text('充電してください', style: base),
        if (kind == ShBattery.stale && since != null)
          Text(
            '$since 時点',
            style: DText.s12w500h22.tint(color).copyWith(height: null),
          ),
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
      Text('未接続', style: DText.s13w600.tint(DColors.cFFD92D20)),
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
      Text('同期中', style: DText.s13w500.tint(DColors.cFF6E6E73)),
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
      child: const CustomPaint(size: Size(14, 14), painter: _SpinPainter()),
    ),
  );
}

class _SpinPainter extends CustomPainter {
  const _SpinPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawArc(
      Rect.fromLTWH(1, 1, size.width - 2, size.height - 2),
      -math.pi / 4,
      math.pi * 1.5,
      false,
      Paint()
        ..color = DColors.cFF0A0A0C
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_SpinPainter old) => false;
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
            child: Text(
              date,
              maxLines: 1,
              style: DText.s15w700h26.css.tint(DColors.cFF0A0A0C),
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
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 4),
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
                  padding: const EdgeInsets.symmetric(
                    vertical: 2,
                    horizontal: 12,
                  ),
                  decoration: i == 0
                      ? null
                      : const BoxDecoration(
                          border: Border(
                            left: BorderSide(
                              color: DColors.cFFE8E8ED,
                              width: 0.5,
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
                            child: Text(
                              m.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: DText.s12w600h16.css.tint(
                                DColors.cFF6E6E73,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text.rich(
                        TextSpan(
                          text: m.value,
                          children: [
                            if (m.unit case final unit?)
                              WidgetSpan(
                                alignment: PlaceholderAlignment.baseline,
                                baseline: TextBaseline.alphabetic,
                                child: Padding(
                                  padding: const EdgeInsets.only(left: 2),
                                  child: Text(
                                    unit,
                                    style: DText.s13w600.copyWith(
                                      height: 32 / 13,
                                      letterSpacing: 0,
                                      color: DColors.cFF6E6E73,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        maxLines: 1,
                        style: DText.s27w600h32.numeric.css.tint(
                          muted ? DColors.cFFA1A1A6 : DColors.cFF0A0A0C,
                        ),
                      ),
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
        gradient: const LinearGradient(
          begin: Alignment(-0.34, -0.94),
          end: Alignment(0.34, 0.94),
          colors: [DColors.cFF2F4C82, DColors.cFF1C2E5C],
        ),
      ),
      child: Stack(
        children: [
          const Positioned(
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
                    colors: [DColors.c1AFFFFFF, Color(0x00FFFFFF)],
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
                Text(
                  label,
                  style: DText.s13w600h18.css.tint(DColors.cFFC7C7CC),
                ),
                const SizedBox(height: 10),
                Text(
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
  Widget build(BuildContext context) => Semantics(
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
                color: DColors.cFF0A0A0C,
                borderRadius: BorderRadius.circular(DRadius.r4),
              ),
            ),
            const SizedBox(width: 8),
            Text('最後の記録', style: DText.s14w600.tint(DColors.cFF3A3A3C)),
            const SizedBox(width: 8),
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: duration,
                      style: DText.s17w600.numeric.copyWith(
                        letterSpacing: 0,
                        color: DColors.cFF0A0A0C,
                      ),
                    ),
                    TextSpan(text: ' ・ $when'),
                  ],
                ),
                textAlign: TextAlign.right,
                style: DText.s14w400.tint(DColors.cFF6E6E73),
              ),
            ),
            const SizedBox(width: 8),
            const VIconView(VIcon.chevron, size: 16, color: DColors.cFFC7C7CC),
          ],
        ),
      ),
    ),
  );
}

/// Black 52-high pill button.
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
          color: DColors.cFF0A0A0C,
          borderRadius: BorderRadius.circular(DRadius.r26),
        ),
        child: Text(label, style: DText.s16w600.tint(DColors.cFFFFFFFF)),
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
        Text(title, style: DText.s20w700h28.css.tint(DColors.cFF0A0A0C)),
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
              child: Text(
                'つながらないときは',
                style: DText.s15w500.tint(DColors.cFF6E6E73),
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
  Widget build(BuildContext context) => Container(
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
                color: DColors.cFF0A0A0C,
                borderRadius: BorderRadius.circular(DRadius.r4),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                '昨夜の眠り',
                style: DText.s13w600.tint(DColors.cFF6E6E73),
              ),
            ),
            const SizedBox(width: 6),
            Text('同期中 $percent%', style: DText.s13w400.tint(DColors.cFF6E6E73)),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          '昨夜の記録を\n同期しています',
          style: DText.s20w700h28.css.tint(DColors.cFF0A0A0C),
        ),
        const SizedBox(height: 14),
        Semantics(
          value: '$percent%',
          child: Container(
            height: 4,
            alignment: Alignment.centerLeft,
            decoration: BoxDecoration(
              color: DColors.cFFEDEDF1,
              borderRadius: BorderRadius.circular(DRadius.r2),
            ),
            child: FractionallySizedBox(
              widthFactor: percent / 100,
              child: Container(
                decoration: BoxDecoration(
                  color: DColors.cFF1C1C1E,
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
