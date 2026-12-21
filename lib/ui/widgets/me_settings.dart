import 'package:material_ui/material_ui.dart';

import '../../theme/design_tokens.g.dart';
import '../../theme/tokens.dart';
import '../css.dart';
import '../text.dart' hide CssText, CssLine, CssRun;
import 'me_icons.dart';
import 'v_page.dart';

/// The colours of the マイページ screens: [male] (greys) or [female] (plum).
class MeLook {
  const MeLook._({
    required this.isFemale,
    required this.background,
    required this.ink,
    required this.dim,
    required this.faint,
    required this.chevron,
    required this.hairline,
    required this.switchOn,
    required this.switchOff,
    required this.soft,
    required this.accent,
    required this.primary,
    required this.badge,
    required this.dot,
  });
  final bool isFemale;

  /// Page background and body text.
  final Color background, ink;

  /// Secondary text (#6E6E73) and tertiary text (#A1A1A6).
  final Color dim, faint;
  final Color chevron, hairline, switchOn, switchOff;

  /// Inset fills (preview box, chip, secondary button).
  final Color soft;

  /// Selected check and the cycle icon.
  final Color accent;

  /// Primary button.
  final Color primary;

  /// Ring badge behind the ring icon, and the connected dot.
  final Color badge, dot;

  static const male = MeLook._(
    isFemale: false,
    background: DColors.cFFF5F5F7,
    ink: DColors.cFF0A0A0C,
    dim: DColors.cFF6E6E73,
    faint: DColors.cFFA1A1A6,
    chevron: DColors.cFFC7C7CC,
    hairline: DColors.cFFE8E8ED,
    switchOn: DColors.cFF0A0A0C,
    switchOff: DColors.cFFE9E9EB,
    soft: DColors.cFFF5F5F7,
    accent: DColors.cFF0A0A0C,
    primary: DColors.cFF0A0A0C,
    badge: DColors.cFFF5F5F7,
    dot: DColors.cFF0A0A0C,
  );

  static const female = MeLook._(
    isFemale: true,
    background: DFColors.cFFFAF3EF,
    ink: DFColors.cFF33262B,
    dim: DFColors.cFF7B6A70,
    faint: DFColors.cFFA89AA0,
    chevron: DFColors.cFFD8C8CE,
    hairline: DFColors.cFFEFE3DE,
    switchOn: DFColors.cFFE5788F,
    switchOff: DFColors.cFFE8DAD8,
    soft: DFColors.cFFFAF3EF,
    accent: DFColors.cFFA63D55,
    primary: DFColors.cFF3D2438,
    badge: DFColors.cFFF2E8E4,
    dot: DFColors.cFFE5788F,
  );

  static MeLook of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MeLookScope>()?.look ?? male;
}

/// Gives the widgets below the male or female [MeLook].
class MeLookScope extends InheritedWidget {
  const MeLookScope({super.key, required this.female, required super.child});
  final bool female;

  MeLook get look => female ? MeLook.female : MeLook.male;

  @override
  bool updateShouldNotify(MeLookScope old) => female != old.female;
}

/// A pushed settings page: back button, centred title, then [children]
/// [gap] apart (prototype: padding 62 16 24, header 44 with margin -6 0 6).
///
/// A [Spacer] among [children] takes the free height, as `flex: 1` does.
class MePage extends StatelessWidget {
  const MePage({
    super.key,
    required this.title,
    required this.children,
    this.onBack,
    this.gap = 12,
    this.female = false,
  });
  final String title;
  final List<Widget> children;
  final VoidCallback? onBack;
  final double gap;
  final bool female;

  @override
  Widget build(BuildContext context) => MeLookScope(
    female: female,
    child: MeTextReset(child: Builder(builder: _page)),
  );

  Widget _page(BuildContext context) => VPage(
    color: MeLook.of(context).background,
    child: CustomScrollView(
      slivers: [
        // Padding inside the fill, so the bottom 24 stays on screen.
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 56, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MeNavBar(title: title, onBack: onBack),
                SizedBox(height: 6 + gap),
                for (final (i, c) in children.indexed) ...[
                  if (i > 0) SizedBox(height: gap),
                  c,
                ],
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

/// The prototype's text has no tracking; the Material theme adds some.
class MeTextReset extends StatelessWidget {
  const MeTextReset({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => VPage(child: child);
}

/// Back button and centred title (44 high).
class MeNavBar extends StatelessWidget {
  const MeNavBar({super.key, required this.title, this.onBack});
  final String title;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final ink = MeLook.of(context).ink;
    return SizedBox(
      height: 44,
      child: Row(
        children: [
          Semantics(
            button: true,
            label: '戻る',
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
                child: MeIconView(MeIcon.back, size: 20, color: ink),
              ),
            ),
          ),
          Expanded(
            child: Semantics(
              header: true,
              child: CssText(
                title,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DText.s17w600.tint(ink),
              ),
            ),
          ),
          const SizedBox(width: 36),
        ],
      ),
    );
  }
}

/// Grey lead paragraph under the title (15 / 22, margin 0 4 4).
class MeLede extends StatelessWidget {
  const MeLede(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
    child: CssText(text, style: DText.s15w400h22.tint(MeLook.of(context).dim)),
  );
}

/// Small note under a list (12 / 18, padding 0 18).
class MeNote extends StatelessWidget {
  const MeNote(this.text, {super.key, this.strong = false});
  final String text;

  /// Secondary rather than tertiary grey (only differs on female screens).
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final look = MeLook.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: CssText(
        text,
        style: DText.s12w400h18.tint(
          strong && look.isFemale ? look.dim : look.faint,
        ),
      ),
    );
  }
}

/// What sits at the end of a row.
enum MeTrailing { none, chevron, toggle, check }

/// One row of a [MeGroup].
class MeItem {
  const MeItem(
    this.title, {
    this.icon,
    this.iconAccent = false,
    this.subtitle,
    this.value,
    this.chip,
    this.trailing = MeTrailing.none,
    this.on = false,
    this.dimmed = false,
    this.onTap,
    this.onToggle,
  });
  final String title;
  final MeIcon? icon;

  /// The icon takes the accent colour (生理周期).
  final bool iconAccent;
  final String? subtitle;

  /// Grey value before the chevron (an empty slot is kept on link rows).
  final String? value;

  /// Small grey tag, e.g. 準備中.
  final String? chip;
  final MeTrailing trailing;

  /// Toggle state, or whether a check row is the selected one.
  final bool on;

  /// Greyed out (not available yet).
  final bool dimmed;
  final VoidCallback? onTap;
  final ValueChanged<bool>? onToggle;
}

/// White rounded list (radius 20); rows 54+ high with hairlines between.
class MeGroup extends StatelessWidget {
  const MeGroup({super.key, required this.items, this.radio = false});
  final List<MeItem> items;

  /// The rows are choices of one radio group.
  final bool radio;

  Widget _row(MeLook look, MeItem it, bool first) {
    final ink = it.dimmed ? look.faint : look.ink;
    final value = it.value;
    final chip = it.chip;
    final Widget? end = switch (it.trailing) {
      MeTrailing.toggle => MeSwitch(
        value: it.on,
        label: it.title,
        onChanged: it.onToggle,
      ),
      MeTrailing.check =>
        it.on ? MeIconView(MeIcon.check, size: 20, color: look.accent) : null,
      MeTrailing.chevron => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (value != null && value.isNotEmpty)
            CssText(value, style: DText.s15w400.tint(look.dim)),
          const SizedBox(width: 6),
          MeIconView(MeIcon.chevron, size: 16, color: look.chevron),
        ],
      ),
      MeTrailing.none when chip != null => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: look.soft,
          borderRadius: BorderRadius.circular(DRadius.r10),
        ),
        child: CssText(chip, style: DText.s12w600.tint(look.dim)),
      ),
      MeTrailing.none when value != null && value.isNotEmpty => CssText(
        value,
        style: DText.s15w400.tint(look.dim),
      ),
      MeTrailing.none => null,
    };
    final subtitle = it.subtitle;
    final body = Container(
      constraints: const BoxConstraints(minHeight: 54),
      padding: const EdgeInsets.fromLTRB(0, 12, 18, 12),
      decoration: first
          ? null
          : BoxDecoration(
              border: Border(
                top: BorderSide(color: look.hairline, width: cssHairline),
              ),
            ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CssText(it.title, style: DText.s16w400h22.css.tint(ink)),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  CssText(subtitle, style: DText.s13w400h18.css.tint(look.dim)),
                ],
              ],
            ),
          ),
          if (end != null) ...[const SizedBox(width: 8), end],
        ],
      ),
    );
    final icon = it.icon;
    Widget row = Padding(
      padding: const EdgeInsets.only(left: 18),
      child: Row(
        children: [
          if (icon != null) ...[
            SizedBox(
              width: 24,
              child: Center(
                child: MeIconView(
                  icon,
                  size: 22,
                  color: it.iconAccent ? look.accent : ink,
                ),
              ),
            ),
            const SizedBox(width: 14),
          ],
          Expanded(child: body),
        ],
      ),
    );
    if (it.onTap != null) {
      row = Semantics(
        button: !radio,
        inMutuallyExclusiveGroup: radio,
        checked: radio ? it.on : null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: it.onTap,
          child: row,
        ),
      );
    }
    return row;
  }

  @override
  Widget build(BuildContext context) {
    final look = MeLook.of(context);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: DColors.cFFFFFFFF,
        borderRadius: BorderRadius.circular(DRadius.r20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [for (final (i, it) in items.indexed) _row(look, it, i == 0)],
      ),
    );
  }
}

/// iOS-style switch, 51 × 31 ([MeLook.switchOn] / [MeLook.switchOff]).
class MeSwitch extends StatelessWidget {
  const MeSwitch({
    super.key,
    required this.value,
    required this.label,
    this.onChanged,
  });
  final bool value;
  final String label;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final d = Tk.motion(context, Tk.tabFade);
    final look = MeLook.of(context);
    return Semantics(
      label: label,
      toggled: value,
      button: true,
      child: GestureDetector(
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: AnimatedContainer(
          duration: d,
          width: 51,
          height: 31,
          decoration: BoxDecoration(
            color: value ? look.switchOn : look.switchOff,
            borderRadius: BorderRadius.circular(DRadius.r16),
          ),
          // The knob's shadow falls below the track, as in CSS.
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              AnimatedPositioned(
                duration: d,
                top: 2,
                left: value ? 21 : 2,
                child: Container(
                  width: 27,
                  height: 27,
                  decoration: BoxDecoration(
                    color: DColors.cFFFFFFFF,
                    borderRadius: BorderRadius.circular(DRadius.r14),
                    // CSS 0 2px 6px: Gaussian sigma 3.
                    boxShadow: const [
                      BoxShadow(
                        color: DColors.c29000000,
                        offset: Offset(0, 2),
                        blurRadius: 4.33,
                      ),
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

/// Full-width rounded button, 52 high.
class MePillButton extends StatelessWidget {
  const MePillButton({
    super.key,
    required this.label,
    required this.background,
    required this.color,
    this.icon,
    this.style = DText.s16w600,
    this.onTap,
  });
  final String label;
  final Color background, color;
  final MeIcon? icon;
  final TextStyle style;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final icon = this.icon;
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(DRadius.r26),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                MeIconView(icon, size: 19, color: color),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: CssText(
                  label,
                  textAlign: TextAlign.center,
                  style: style.tint(color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
