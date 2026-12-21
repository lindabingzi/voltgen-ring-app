import 'package:material_ui/material_ui.dart';

import '../../theme/design_tokens.g.dart';
import '../icons.dart';
import '../text.dart';
import 'sh_home.dart';
import 'sh_look.dart';

/// Icons of the data lists and cards (SVG copied from design/baseline).
abstract final class ShIcons {
  static const _open =
      '<svg viewBox="0 0 24 24" fill="none" stroke="#000" stroke-linecap="round" '
      'stroke-linejoin="round"';
  static const moon =
      '$_open stroke-width="1.6"><path d="M19.5 14.6A7.8 7.8 0 1 1 9.4 4.5a6.2 '
      '6.2 0 0 0 10.1 10.1z"/></svg>';
  static const heart =
      '$_open stroke-width="1.6"><path d="M12 19.5s-7.5-4.4-7.5-10A4.2 4.2 0 0 1 '
      '12 7a4.2 4.2 0 0 1 7.5 2.5c0 5.6-7.5 10-7.5 10z"/></svg>';
  static const heartBold =
      '$_open stroke-width="1.9"><path d="M12 19.5s-7.5-4.4-7.5-10A4.2 4.2 0 0 1 '
      '12 7a4.2 4.2 0 0 1 7.5 2.5c0 5.6-7.5 10-7.5 10z"/></svg>';
  static const pulse =
      '$_open stroke-width="1.6"><path d="M3 12h3.5l2-5 3 10 2.5-7 1.5 2H21"/>'
      '</svg>';
  static const drop =
      '$_open stroke-width="1.6"><path d="M12 3.5s6 6.6 6 10.6a6 6 0 0 1-12 0c0-4 '
      '6-10.6 6-10.6z"/></svg>';
  static const thermo =
      '$_open stroke-width="1.6"><path d="M10 14.5V5a2 2 0 0 1 4 0v9.5a4 4 0 1 1-4 '
      '0z"/></svg>';
  static const sparkle =
      '$_open stroke-width="1.6"><path d="M12 3.5l1.8 5.2 5.2 1.8-5.2 1.8L12 '
      '17.5l-1.8-5.2L5 10.5l5.2-1.8z"/></svg>';
  static const sparkleBold =
      '$_open stroke-width="1.9"><path d="M12 3.5l1.8 5.2 5.2 1.8-5.2 1.8L12 '
      '17.5l-1.8-5.2L5 10.5l5.2-1.8z"/></svg>';
  static const steps =
      '<svg viewBox="0 0 24 24"><rect x="6.6" y="3.8" width="4.6" height="9.4" '
      'rx="2.3" fill="#000"/><rect x="12.8" y="10.8" width="4.6" height="9.4" '
      'rx="2.3" fill="#000"/></svg>';
  static const sun =
      '$_open stroke-width="1.6"><circle cx="12" cy="12" r="4"/><path d="M12 '
      '2.5v2M12 19.5v2M2.5 12h2M19.5 12h2M5.3 5.3l1.4 1.4M17.3 17.3l1.4 1.4M5.3 '
      '18.7l1.4-1.4M17.3 6.7l1.4-1.4"/></svg>';
  static const distance =
      '$_open stroke-width="1.6"><circle cx="12" cy="12" r="7.5"/><circle '
      'cx="12" cy="12" r="4.5"/></svg>';
  static const people =
      '$_open stroke-width="1.6"><circle cx="9" cy="8.5" r="3.2"/><path d="M3 '
      '19.5c.9-3.3 3.2-5 6-5s5.1 1.7 6 5"/><circle cx="17" cy="9.5" r="2.4"/>'
      '<path d="M16.2 14.6c2.3-.2 4 1.2 4.8 3.9"/></svg>';
  static const info =
      '$_open stroke-width="1.6"><circle cx="12" cy="12" r="8.5"/><path d="M12 '
      '11v5.5M12 7.6v.1"/></svg>';
  static const infoSmall =
      '$_open stroke-width="1.8"><circle cx="12" cy="12" r="8.5"/><path d="M12 '
      '11v5.5M12 7.6v.1"/></svg>';
  static const cycle =
      '$_open stroke-width="1.6"><path d="M19.5 12a7.5 7.5 0 1 1-2-5.1M17.5 '
      '3.3v3.6h-3.6"/><circle cx="12" cy="12" r="1.7" fill="#000" '
      'stroke="none"/></svg>';
  static const bulb =
      '$_open stroke-width="1.8"><path d="M9 18h6M10 21h4M12 3a6 6 0 0 0-3.6 '
      '10.8c.7.6 1.1 1.3 1.1 2.2h5c0-.9.4-1.6 1.1-2.2A6 6 0 0 0 12 3z"/></svg>';
}

/// Pushed page header: back button, centred title (design: 44 high).
class ShBackHeader extends StatelessWidget {
  const ShBackHeader({super.key, required this.title, this.onBack});
  final String title;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 44,
    child: Row(
      children: [
        Semantics(
          button: true,
          label: '戻る',
          excludeSemantics: true,
          child: GestureDetector(
            onTap: onBack,
            child: Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: DColors.cFFFFFFFF,
                borderRadius: BorderRadius.circular(DRadius.r18),
              ),
              child: VIconView(
                VIcon.chevronLeft,
                size: 20,
                color: ShInk.of(context).ink,
              ),
            ),
          ),
        ),
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: DText.s17w600.tint(ShInk.of(context).ink),
            ),
          ),
        ),
        const SizedBox(width: 36),
      ],
    ),
  );
}

/// Page background. Resets the Material body text tracking (0.25) that
/// would otherwise widen every line compared with the prototype.
/// With [female] set, also picks the look of everything below ([ShLook]).
class ShPage extends StatelessWidget {
  const ShPage({super.key, required this.child, this.female});
  final Widget child;
  final bool? female;

  @override
  Widget build(BuildContext context) {
    final f = female;
    if (f != null) {
      return ShLook(
        female: f,
        child: ShPage(child: child),
      );
    }
    return ColoredBox(
      color: context.fm(DColors.cFFF5F5F7, DFColors.cFFFAF3EF),
      child: DefaultTextStyle.merge(
        style: const TextStyle(letterSpacing: 0),
        child: child,
      ),
    );
  }
}

/// Page frame of a pushed page (no tab bar): header then cards.
class ShPushedPage extends StatelessWidget {
  const ShPushedPage({
    super.key,
    required this.title,
    required this.children,
    this.onBack,
    this.gap = 12,
    this.female,
  });
  final String title;
  final List<Widget> children;
  final VoidCallback? onBack;
  final double gap;

  /// Sets the look below (see [ShPage.female]).
  final bool? female;

  @override
  Widget build(BuildContext context) => ShPage(
    female: female,
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 56, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ShBackHeader(title: title, onBack: onBack),
          const SizedBox(height: 6),
          for (final c in children) ...[SizedBox(height: gap), c],
        ],
      ),
    ),
  );
}

/// Segmented control (日 / 週 / 月 / 6か月).
class ShSegment extends StatelessWidget {
  const ShSegment({
    super.key,
    required this.labels,
    required this.current,
    this.onChanged,
  });
  final List<String> labels;
  final int current;
  final ValueChanged<int>? onChanged;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(2),
    decoration: BoxDecoration(
      color: ShInk.of(context).line,
      borderRadius: BorderRadius.circular(DRadius.r10),
    ),
    child: Row(
      children: [
        for (final (i, t) in labels.indexed)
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
                    maxLines: 1,
                    style: i == current
                        ? DText.s13w600.tint(ShInk.of(context).ink)
                        : DText.s13w400.tint(ShInk.of(context).sub),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// White rounded card.
class ShCard extends StatelessWidget {
  const ShCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.radius = DRadius.r20,
  });
  final Widget child;
  final EdgeInsets padding;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: DColors.cFFFFFFFF,
      borderRadius: BorderRadius.circular(radius),
    ),
    child: child,
  );
}

/// Label, a sentence in bold, and an optional grey note.
class ShTextCard extends StatelessWidget {
  const ShTextCard({
    super.key,
    required this.label,
    required this.body,
    this.note,
  });
  final String label, body;
  final String? note;

  @override
  Widget build(BuildContext context) => ShCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: DText.s13w600.tint(ShInk.of(context).sub)),
        const SizedBox(height: 8),
        Text(body, style: DText.s17w600h25.css.tint(ShInk.of(context).ink)),
        if (note != null) ...[
          const SizedBox(height: 8),
          Text(note!, style: DText.s13w400.tint(ShInk.of(context).faint)),
        ],
      ],
    ),
  );
}

/// A 52-high pill button with an icon.
class ShPillButton extends StatelessWidget {
  const ShPillButton({
    super.key,
    required this.icon,
    required this.label,
    this.onTap,
  });
  final String icon, label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          color: DColors.cFFFFFFFF,
          borderRadius: BorderRadius.circular(DRadius.r26),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ShSvg(icon, size: 19, color: ShInk.of(context).ink),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                style: DText.s16w600.tint(ShInk.of(context).ink),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// One row of a data list.
class ShRow {
  const ShRow({
    required this.icon,
    required this.title,
    this.value,
    this.unit,
    this.badge,
    this.phase,
    this.iconColor,
    this.numeric = true,
    this.chevron = true,
    this.onTap,
  });
  final String icon, title;
  final String? value, unit, badge;

  /// Cycle phase shown as a pink chip after the title (female lists).
  final String? phase;

  /// Defaults to the text colour.
  final Color? iconColor;

  /// The value is a figure (16 px, tabular) rather than plain text (15 px).
  final bool numeric;
  final bool chevron;
  final VoidCallback? onTap;
}

/// White list of rows with icons (design: すべてのデータ).
class ShList extends StatelessWidget {
  const ShList({super.key, required this.rows});
  final List<ShRow> rows;

  Widget _value(BuildContext context, ShRow r) {
    final v = r.value;
    if (v == null) return const SizedBox.shrink();
    if (!r.numeric) {
      return Text(v, style: DText.s15w400.tint(ShInk.of(context).sub));
    }
    final style = DText.s16w400.numeric.copyWith(
      letterSpacing: 0,
      color: ShInk.of(context).sub,
    );
    return Text.rich(
      TextSpan(
        text: v,
        children: [
          if (r.unit case final u? when u.isNotEmpty)
            TextSpan(text: ' $u', style: const TextStyle(fontSize: 13)),
        ],
      ),
      style: style,
    );
  }

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: DColors.cFFFFFFFF,
      borderRadius: BorderRadius.circular(DRadius.r20),
    ),
    child: Column(
      children: [
        for (final (i, r) in rows.indexed)
          Semantics(
            button: r.onTap != null,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: r.onTap,
              child: Padding(
                padding: const EdgeInsets.only(left: 18),
                child: Row(
                  children: [
                    SizedBox(
                      width: 24,
                      child: Center(
                        child: ShSvg(
                          r.icon,
                          size: 22,
                          color: r.iconColor ?? ShInk.of(context).ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 54),
                        padding: const EdgeInsets.fromLTRB(0, 12, 18, 12),
                        decoration: i == 0
                            ? null
                            : BoxDecoration(
                                border: Border(
                                  top: BorderSide(
                                    color: ShInk.of(context).line,
                                    width: 0.5,
                                  ),
                                ),
                              ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      r.title,
                                      style: DText.s16w400h22.css.tint(
                                        ShInk.of(context).ink,
                                      ),
                                    ),
                                  ),
                                  if (r.badge case final b?) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: ShInk.of(context).page,
                                        borderRadius: BorderRadius.circular(
                                          DRadius.r8,
                                        ),
                                      ),
                                      child: Text(
                                        b,
                                        style: DText.s11w600.tint(
                                          ShInk.of(context).sub,
                                        ),
                                      ),
                                    ),
                                  ],
                                  if (r.phase case final p?) ...[
                                    const SizedBox(width: 6),
                                    ShPhaseChip(p),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            _value(context, r),
                            if (r.chevron) ...[
                              if (r.value != null) const SizedBox(width: 6),
                              VIconView(
                                VIcon.chevron,
                                size: 16,
                                color: ShInk.of(context).chevron,
                              ),
                            ],
                          ],
                        ),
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

/// Small grey paragraph under the cards.
class ShFootnote extends StatelessWidget {
  const ShFootnote(this.text, {super.key, this.color});
  final String text;

  /// Defaults to the secondary text colour.
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 18),
    child: Text(
      text,
      style: DText.s12w400h18.css.tint(color ?? ShInk.of(context).sub),
    ),
  );
}

/// Footnote with an info icon.
class ShInfoNote extends StatelessWidget {
  const ShInfoNote(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 2, 18, 0),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(top: 1),
          child: ShSvg(
            ShIcons.infoSmall,
            size: 16,
            color: ShInk.of(context).faint,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: DText.s12w400h18.css.tint(ShInk.of(context).sub),
          ),
        ),
      ],
    ),
  );
}

/// Big figure with a unit, e.g. 58 bpm (48 px on a 50 px line).
class ShBigNumber extends StatelessWidget {
  const ShBigNumber({super.key, required this.value, required this.unit});
  final String value, unit;

  @override
  Widget build(BuildContext context) {
    final style = DText.s48w600h50.numeric.css.tint(ShInk.of(context).ink);
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: value),
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Text(
                unit,
                style: DText.s15w500h50.css.copyWith(
                  letterSpacing: 0,
                  color: ShInk.of(context).sub,
                ),
              ),
            ),
          ),
        ],
      ),
      maxLines: 1,
      style: style,
    );
  }
}

/// Bars standing on one line, as wide as they can up to 28 px.
class ShBars extends StatelessWidget {
  const ShBars({
    super.key,
    required this.heights,
    required this.color,
    required this.height,
    required this.gap,
    required this.radius,
    this.labels,
  });
  final List<double> heights;
  final Color color;
  final double height, gap, radius;
  final List<String>? labels;

  @override
  Widget build(BuildContext context) {
    final l = labels;
    final bars = SizedBox(
      // CSS: labels (6 gap + 14 line) sit inside the same box.
      height: l == null ? height : height - 20,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final (i, h) in heights.indexed) ...[
            if (i > 0) SizedBox(width: gap),
            Expanded(
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 28),
                  child: Container(
                    height: h,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(radius),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
    if (l == null) return bars;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        bars,
        const SizedBox(height: 6),
        Row(
          children: [
            for (final (i, t) in l.indexed) ...[
              if (i > 0) SizedBox(width: gap),
              Expanded(
                child: Text(
                  t,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: DText.s11w400h14.css.tint(ShInk.of(context).faint),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
