import 'package:material_ui/material_ui.dart';

import '../../theme/design_tokens.g.dart';
import '../../theme/tokens.dart';
import '../text.dart';
import 'me_icons.dart';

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
    this.background = DColors.cFFF5F5F7,
    this.ink = DColors.cFF0A0A0C,
  });
  final String title;
  final List<Widget> children;
  final VoidCallback? onBack;
  final double gap;
  final Color background, ink;

  @override
  Widget build(BuildContext context) => MeTextReset(
    child: ColoredBox(
      color: background,
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 56, 16, 24),
            sliver: SliverFillRemaining(
              hasScrollBody: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MeNavBar(title: title, onBack: onBack, ink: ink),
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
    ),
  );
}

/// The prototype's text has no tracking; the Material theme adds some.
class MeTextReset extends StatelessWidget {
  const MeTextReset({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => DefaultTextStyle.merge(
    style: const TextStyle(letterSpacing: 0),
    child: child,
  );
}

/// Back button and centred title (44 high).
class MeNavBar extends StatelessWidget {
  const MeNavBar({
    super.key,
    required this.title,
    this.onBack,
    this.ink = DColors.cFF0A0A0C,
  });
  final String title;
  final VoidCallback? onBack;
  final Color ink;

  @override
  Widget build(BuildContext context) => SizedBox(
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
            child: Text(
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

/// Grey lead paragraph under the title (15 / 22, margin 0 4 4).
class MeLede extends StatelessWidget {
  const MeLede(this.text, {super.key, this.color = DColors.cFF6E6E73});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
    child: Text(text, style: DText.s15w400h22.tint(color)),
  );
}

/// Small note under a list (12 / 18, padding 0 18).
class MeNote extends StatelessWidget {
  const MeNote(this.text, {super.key, this.color = DColors.cFFA1A1A6});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 18),
    child: Text(text, style: DText.s12w400h18.tint(color)),
  );
}

/// What sits at the end of a row.
enum MeTrailing { none, chevron, toggle, check }

/// One row of a [MeGroup].
class MeItem {
  const MeItem(
    this.title, {
    this.icon,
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

  Widget _row(MeItem it, bool first) {
    final ink = it.dimmed ? DColors.cFFA1A1A6 : DColors.cFF0A0A0C;
    final value = it.value;
    final chip = it.chip;
    final Widget? end = switch (it.trailing) {
      MeTrailing.toggle => MeSwitch(
        value: it.on,
        label: it.title,
        onChanged: it.onToggle,
      ),
      MeTrailing.check =>
        it.on
            ? const MeIconView(MeIcon.check, size: 20, color: DColors.cFF0A0A0C)
            : null,
      MeTrailing.chevron => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (value != null && value.isNotEmpty)
            Text(value, style: DText.s15w400.tint(DColors.cFF6E6E73)),
          const SizedBox(width: 6),
          const MeIconView(MeIcon.chevron, size: 16, color: DColors.cFFC7C7CC),
        ],
      ),
      MeTrailing.none when chip != null => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: DColors.cFFF5F5F7,
          borderRadius: BorderRadius.circular(DRadius.r10),
        ),
        child: Text(chip, style: DText.s12w600.tint(DColors.cFF6E6E73)),
      ),
      MeTrailing.none when value != null && value.isNotEmpty => Text(
        value,
        style: DText.s15w400.tint(DColors.cFF6E6E73),
      ),
      MeTrailing.none => null,
    };
    final subtitle = it.subtitle;
    final body = Container(
      constraints: const BoxConstraints(minHeight: 54),
      padding: const EdgeInsets.fromLTRB(0, 12, 18, 12),
      decoration: first
          ? null
          : const BoxDecoration(
              border: Border(
                top: BorderSide(color: DColors.cFFE8E8ED, width: 0.5),
              ),
            ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(it.title, style: DText.s16w400h22.css.tint(ink)),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: DText.s13w400h18.css.tint(DColors.cFF6E6E73),
                  ),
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
              child: Center(child: MeIconView(icon, size: 22, color: ink)),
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
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: DColors.cFFFFFFFF,
      borderRadius: BorderRadius.circular(DRadius.r20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [for (final (i, it) in items.indexed) _row(it, i == 0)],
    ),
  );
}

/// iOS-style switch, 51 × 31 (on: ink, off: #E9E9EB).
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
            color: value ? DColors.cFF0A0A0C : DColors.cFFE9E9EB,
            borderRadius: BorderRadius.circular(DRadius.r16),
          ),
          child: Stack(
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
                child: Text(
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
