import 'package:clock/clock.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/design_tokens.g.dart';
import '../icons.dart';
import '../text.dart';
import 'v_page.dart';

/// Icons of the 運動＆休憩 screens, copied from design/baseline.
abstract final class MvIcons {
  static const heart =
      '<svg viewBox="0 0 24 24" fill="none" stroke="#000" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 19.5s-7.5-4.4-7.5-10A4.2 4.2 0 0 1 12 7a4.2 4.2 0 0 1 7.5 2.5c0 5.6-7.5 10-7.5 10z"/></svg>';
  static const heartThin =
      '<svg viewBox="0 0 24 24" fill="none" stroke="#000" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M12 19.5s-7.5-4.4-7.5-10A4.2 4.2 0 0 1 12 7a4.2 4.2 0 0 1 7.5 2.5c0 5.6-7.5 10-7.5 10z"/></svg>';
  static const heartFilled =
      '<svg viewBox="0 0 24 24" fill="#000" stroke="#000" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 19.5s-7.5-4.4-7.5-10A4.2 4.2 0 0 1 12 7a4.2 4.2 0 0 1 7.5 2.5c0 5.6-7.5 10-7.5 10z"/></svg>';
  static const pause =
      '<svg viewBox="0 0 24 24" fill="none" stroke="#000" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><path d="M9 6v12M15 6v12"/></svg>';
  static const play =
      '<svg viewBox="0 0 24 24" fill="none" stroke="#000" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M8 5.5v13l10.5-6.5z"/></svg>';
  static const search =
      '<svg viewBox="0 0 24 24" fill="none" stroke="#000" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><circle cx="11" cy="11" r="6.5"/><path d="M16 16l4.5 4.5"/></svg>';
  static const chevronUp =
      '<svg viewBox="0 0 24 24" fill="none" stroke="#000" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M6 14.5l6-6 6 6"/></svg>';
  static const chevronDown =
      '<svg viewBox="0 0 24 24" fill="none" stroke="#000" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M6 9.5l6 6 6-6"/></svg>';
  static const info =
      '<svg viewBox="0 0 24 24" fill="none" stroke="#000" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="8.5"/><path d="M12 11v5.5M12 7.6v.1"/></svg>';
  static const check =
      '<svg viewBox="0 0 24 24" fill="none" stroke="#000" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12.5l4.5 4.5L19 7.5"/></svg>';
  static const close =
      '<svg viewBox="0 0 24 24" fill="none" stroke="#000" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M6 6l12 12M18 6L6 18"/></svg>';
  static const vibrate =
      '<svg viewBox="0 0 24 24" fill="none" stroke="#000" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"><rect x="8" y="4" width="8" height="16" rx="2"/><path d="M4.6 9v6M19.4 9v6M1.9 10.6v2.8M22.1 10.6v2.8"/></svg>';

  // Kinds of exercise in 最近の運動.
  static const interval =
      '<svg viewBox="0 0 24 24" fill="none"><path d="M5.5 18V7M10 18v-6M14.5 18V7M19 18v-6" stroke="#000" stroke-width="2" stroke-linecap="round"/></svg>';
  static const strength =
      '<svg viewBox="0 0 24 24" fill="none"><path d="M3.5 10v4M7 7.5v9M17 7.5v9M20.5 10v4M7 12h10" stroke="#000" stroke-width="1.9" stroke-linecap="round"/></svg>';
  static const walking =
      '<svg viewBox="0 0 24 24" fill="none"><rect x="6.6" y="3.8" width="4.6" height="9.4" rx="2.3" fill="#000"/><rect x="12.8" y="10.8" width="4.6" height="9.4" rx="2.3" fill="#000"/></svg>';
  static const running =
      '<svg viewBox="0 0 24 24" fill="none"><path d="M10 7h10.5M4 12h14M9 17h7" stroke="#000" stroke-width="2" stroke-linecap="round"/></svg>';

  /// Art of the リラックスの時間 card (multi-colour, drawn as is).
  static const relaxArt =
      '<svg width="56" height="40" viewBox="0 0 56 40"><circle cx="20.2" cy="9.5" r="2.4" fill="#F2C38B" opacity="0.95"/><circle cx="34.6" cy="7.2" r="1.7" fill="#C9D6EA" opacity="0.85"/><circle cx="29.6" cy="16.0" r="1.7" fill="#C9D6EA" opacity="0.85"/><circle cx="8.6" cy="20.2" r="1.7" fill="#C9D6EA" opacity="0.85"/><circle cx="7.6" cy="18.0" r="1.7" fill="#C9D6EA" opacity="0.85"/><circle cx="9.1" cy="7.7" r="2.4" fill="#F2C38B" opacity="0.95"/><circle cx="24.7" cy="29.8" r="1.7" fill="#C9D6EA" opacity="0.85"/><circle cx="11.4" cy="11.7" r="1.7" fill="#C9D6EA" opacity="0.85"/><circle cx="33.6" cy="33.4" r="1.7" fill="#C9D6EA" opacity="0.85"/><circle cx="31.4" cy="16.9" r="1.7" fill="#C9D6EA" opacity="0.85"/><circle cx="49.0" cy="6.4" r="2.4" fill="#F2C38B" opacity="0.95"/><circle cx="43.8" cy="13.7" r="1.7" fill="#C9D6EA" opacity="0.85"/><circle cx="12.3" cy="8.5" r="1.7" fill="#C9D6EA" opacity="0.85"/><circle cx="19.6" cy="29.5" r="1.7" fill="#C9D6EA" opacity="0.85"/><circle cx="14.0" cy="22.4" r="1.7" fill="#C9D6EA" opacity="0.85"/><circle cx="34.1" cy="16.2" r="2.4" fill="#F2C38B" opacity="0.95"/></svg>';

  /// [relaxArt] in the female colours.
  static final relaxArtF = relaxArt
      .replaceAll('#F2C38B', '#E5788F')
      .replaceAll('#C9D6EA', '#F4DCE2');

  /// Art of the 運動を記録 card.
  static const recordArt =
      '<svg width="46" height="30" viewBox="0 0 46 30" fill="none" stroke-width="3" stroke-linecap="round"><defs><linearGradient id="stk" gradientUnits="userSpaceOnUse" x1="4" y1="0" x2="42" y2="0"><stop offset="0" stop-color="#F2662F" stop-opacity="0"/><stop offset="1" stop-color="#F2662F"/></linearGradient></defs><path d="M18 6.5h24M5 15h31M15 23.5h14" stroke="url(#stk)"/></svg>';
}

/// Colours (and tone of voice) of the male and the female (F*) screens.
/// Views take `female` and put the look in an [MvLookScope] so the shared
/// parts below pick it up.
class MvLook {
  const MvLook._({
    required this.female,
    required this.bg,
    required this.ink,
    required this.dim,
    required this.primary,
    required this.line,
    required this.chevron,
    required this.faint,
    required this.outline,
    required this.cardTop,
    required this.cardBottom,
    required this.cardCaption,
    required this.cardChevron,
    required this.artFast,
    required this.artSlow,
    required this.fast,
    required this.fastTint,
    required this.slowFill,
    required this.slowBorder,
    required this.slowSwatchBorder,
    required this.slowBar,
    required this.slowBg,
    required this.slowHeart,
    required this.slowButtonBorder,
    required this.slowButtonWidth,
    required this.countdownBg,
    required this.unit,
    required this.relaxTop,
    required this.relaxBottom,
    required this.relaxLow,
    required this.relaxBorder,
    required this.warm,
    required this.cool,
    required this.accent,
    required this.relaxBar,
    required this.relaxHeart,
  });

  final bool female;
  final Color bg, ink, dim, primary, line, chevron, faint, outline;

  /// Dark 160deg cards of the tab root.
  final Color cardTop, cardBottom, cardCaption, cardChevron;

  /// Bars of the メリハリウォーク card.
  final Color artFast, artSlow;

  /// メリハリウォーク: fast screen and marks, slow marks.
  final Color fast, fastTint, slowFill, slowBar, slowBg, slowHeart;
  final Color slowButtonBorder, countdownBg, unit;
  final Color? slowBorder, slowSwatchBorder;
  final double slowButtonWidth;

  /// リラックスの時間.
  final Color relaxTop, relaxBottom, relaxLow, relaxBorder, warm, cool;
  final Color accent, relaxBar, relaxHeart;

  static const male = MvLook._(
    female: false,
    bg: DColors.cFFF5F5F7,
    ink: DColors.cFF0A0A0C,
    dim: DColors.cFF6E6E73,
    primary: DColors.cFF0A0A0C,
    line: DColors.cFFE8E8ED,
    chevron: DColors.cFFC7C7CC,
    faint: DColors.cFFA1A1A6,
    outline: DColors.cFFD1D1D6,
    cardTop: DColors.cFF1C1C1E,
    cardBottom: DColors.cFF0A0A0C,
    cardCaption: DColors.cFFA1A1A6,
    cardChevron: DColors.cFF8E8E93,
    artFast: DColors.cFF198046,
    artSlow: DColors.cFFFFFFFF,
    fast: DColors.cFF198046,
    fastTint: DColors.cFFE3F3EA,
    slowFill: DColors.cFFFFFFFF,
    slowBorder: DColors.cFFE3E3E8,
    slowSwatchBorder: DColors.cFFD1D1D6,
    slowBar: DColors.cFFDADAE0,
    slowBg: DColors.cFFFFFFFF,
    slowHeart: DColors.cFFE5484D,
    slowButtonBorder: DColors.cFFD1D1D6,
    slowButtonWidth: 1,
    countdownBg: DColors.cFFFFFFFF,
    unit: DColors.cFF8E8E93,
    relaxTop: DColors.cFF42679F,
    relaxBottom: DColors.cFF2F4E80,
    relaxLow: DColors.cFF34588C,
    relaxBorder: DColors.cFF8FA9CF,
    warm: DColors.cFFF2C38B,
    cool: DColors.cFFC9D6EA,
    accent: DColors.cFF2F4E80,
    relaxBar: DColors.cFF42679F,
    relaxHeart: DColors.cFFE5484D,
  );

  static const femaleLook = MvLook._(
    female: true,
    bg: DFColors.cFFFAF3EF,
    ink: DFColors.cFF33262B,
    dim: DFColors.cFF7B6A70,
    primary: DFColors.cFF3D2438,
    line: DFColors.cFFEFE3DE,
    chevron: DFColors.cFFD8C8CE,
    faint: DFColors.cFFA89AA0,
    outline: DFColors.cFFE0D2D4,
    cardTop: DFColors.cFF4C2C47,
    cardBottom: DFColors.cFF33203A,
    cardCaption: DFColors.cFFD2BCCB,
    cardChevron: DFColors.cFFB79FB1,
    artFast: DFColors.cFFE5788F,
    artSlow: DFColors.cFFF9D5DC,
    fast: DFColors.cFFB5456A,
    fastTint: DFColors.cFFFBE9EA,
    slowFill: DFColors.cFFF9D5DC,
    slowBorder: null,
    slowSwatchBorder: null,
    slowBar: DFColors.cFFE6DAD6,
    slowBg: DFColors.cFFF9D5DC,
    slowHeart: DFColors.cFFB5456A,
    slowButtonBorder: DFColors.c80B5456A,
    slowButtonWidth: 1.5,
    countdownBg: DFColors.cFFFAF3EF,
    unit: DFColors.cFF9A8A90,
    relaxTop: DFColors.cFF5A3552,
    relaxBottom: DFColors.cFF3D2438,
    relaxLow: DFColors.cFF47293F,
    relaxBorder: DFColors.cFFB98AA8,
    warm: DFColors.cFFE5788F,
    cool: DFColors.cFFF4DCE2,
    accent: DFColors.cFFA63D55,
    relaxBar: DFColors.cFFE5788F,
    relaxHeart: DFColors.cFFA63D55,
  );

  static MvLook pick(bool female) => female ? femaleLook : male;

  /// The look of the screen around [context] (male when none is set).
  static MvLook of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MvLookScope>()?.look ?? male;

  /// The male (polite) or the female (friendly) wording.
  String say(String m, String f) => female ? f : m;

  /// 160deg dark card gradient.
  LinearGradient get darkGradient => LinearGradient(
    begin: const Alignment(-0.34, -0.94),
    end: const Alignment(0.34, 0.94),
    colors: [cardTop, cardBottom],
  );
}

/// Builds a view in the male or the female look; the shared parts below
/// read it with [MvLook.of].
Widget mvLook(bool female, Widget Function(MvLook k) build) {
  final k = MvLook.pick(female);
  return MvLookScope(look: k, child: build(k));
}

/// Gives the widgets below a [MvLook].
class MvLookScope extends InheritedWidget {
  const MvLookScope({super.key, required this.look, required super.child});
  final MvLook look;

  @override
  bool updateShouldNotify(MvLookScope old) => old.look != look;
}

/// A prototype SVG tinted with one colour (CSS currentColor).
class MvIcon extends StatelessWidget {
  const MvIcon(this.svg, {super.key, required this.size, required this.color});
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

/// CSS letter-spacing in em.
TextStyle mvEm(TextStyle s, double em) =>
    s.copyWith(letterSpacing: em * s.fontSize!);

/// The prototype's `.num` with `letter-spacing: 0`.
TextStyle mvNum(TextStyle s) => s.numeric.copyWith(letterSpacing: 0);

/// Tappable area with button semantics.
class MvTap extends StatelessWidget {
  const MvTap({super.key, required this.child, this.onTap, this.label});
  final Widget child;
  final VoidCallback? onTap;
  final String? label;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: child,
    ),
  );
}

/// White 36 circle with a back chevron or a close cross.
class MvRoundButton extends StatelessWidget {
  const MvRoundButton({
    super.key,
    this.close = false,
    this.onTap,
    this.label = '戻る',
  });
  final bool close;
  final VoidCallback? onTap;
  final String label;

  @override
  Widget build(BuildContext context) => MvTap(
    onTap: onTap,
    label: label,
    child: Container(
      width: 36,
      height: 36,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: DColors.cFFFFFFFF,
        borderRadius: BorderRadius.circular(DRadius.r18),
      ),
      child: close
          ? MvIcon(MvIcons.close, size: 16, color: MvLook.of(context).ink)
          : VIconView(
              VIcon.chevronLeft,
              size: 20,
              color: MvLook.of(context).ink,
            ),
    ),
  );
}

/// Back button row with an optional centred title (prototype push header).
class MvNavBar extends StatelessWidget {
  const MvNavBar({super.key, this.title, this.onBack, this.close = false});
  final String? title;
  final VoidCallback? onBack;
  final bool close;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 44,
    child: Row(
      children: [
        MvRoundButton(onTap: onBack, close: close, label: close ? '閉じる' : '戻る'),
        if (title != null) ...[
          Expanded(
            child: CssText(
              title!,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: DText.s17w600.tint(MvLook.of(context).ink),
            ),
          ),
          const SizedBox(width: 36),
        ],
      ],
    ),
  );
}

/// Full-width pill button.
class MvButton extends StatelessWidget {
  const MvButton(
    this.label, {
    super.key,
    this.onTap,
    this.onLongPress,
    this.height = 52,
    this.background,
    this.foreground,
    this.border,
    this.borderWidth = 1,
    this.icon,
    this.iconSize = 20,
    this.style,
    this.padding,
  });
  final String label;
  final VoidCallback? onTap, onLongPress;
  final double height;
  final Color? background, border;
  final Color? foreground;
  final double borderWidth;
  final String? icon;
  final double iconSize;
  final TextStyle? style;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    final fg = foreground ?? MvLook.of(context).ink;
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onLongPress: onLongPress,
        child: Container(
          height: height,
          padding: padding,
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(height / 2),
            border: border == null
                ? null
                : Border.all(color: border!, width: borderWidth),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: padding == null ? MainAxisSize.max : MainAxisSize.min,
            children: [
              if (icon != null) ...[
                MvIcon(icon!, size: iconSize, color: fg),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: CssText(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: (style ?? DText.s16w600).tint(fg),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Black primary button (52 high).
class MvPrimaryButton extends StatelessWidget {
  const MvPrimaryButton(this.label, {super.key, this.onTap});
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => MvButton(
    label,
    onTap: onTap,
    background: MvLook.of(context).primary,
    foreground: DColors.cFFFFFFFF,
  );
}

/// Grey text button (あとで, やめる).
class MvTextButton extends StatelessWidget {
  const MvTextButton(
    this.label, {
    super.key,
    this.onTap,
    this.height = 44,
    this.style,
  });
  final String label;
  final VoidCallback? onTap;
  final double height;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => MvButton(
    label,
    onTap: onTap,
    height: height,
    foreground: MvLook.of(context).dim,
    style: style ?? DText.s15w500,
  );
}

/// Small coloured dot + grey label (card captions).
class MvDotLabel extends StatelessWidget {
  const MvDotLabel(this.label, {super.key, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(DRadius.r4),
        ),
      ),
      const SizedBox(width: 6),
      Flexible(
        child: CssText(
          label,
          style: DText.s13w600.tint(MvLook.of(context).dim),
        ),
      ),
    ],
  );
}

/// Screen frame: background colour and the prototype's page padding; the
/// content scrolls when it does not fit (small phones, large text) and
/// otherwise fills the height so spacers work as CSS flex: 1.
class MvPage extends StatelessWidget {
  const MvPage({
    super.key,
    required this.color,
    required this.padding,
    required this.children,
    this.crossAxisAlignment = CrossAxisAlignment.stretch,
  });
  final Color color;
  final EdgeInsets padding;
  final List<Widget> children;
  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) => MvText(
    child: ColoredBox(
      color: color,
      child: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          padding: padding,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (box.maxHeight - padding.vertical).clamp(
                0,
                double.infinity,
              ),
            ),
            child: IntrinsicHeight(
              child: Column(
                crossAxisAlignment: crossAxisAlignment,
                children: children,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// CSS letter-spacing is 0 unless a style says otherwise; the Material
/// theme's body text adds 0.25.
class MvText extends StatelessWidget {
  const MvText({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => VPage(child: child);
}

/// m:ss
String mvClock(Duration d) {
  final s = d.inSeconds < 0 ? 0 : d.inSeconds;
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}

/// Counts elapsed time while running; drives the live screens.
class MvStopwatch extends StatefulWidget {
  const MvStopwatch({super.key, required this.builder, this.start});
  final Widget Function(BuildContext context, MvStopwatchState watch) builder;
  final Duration? start;

  @override
  State<MvStopwatch> createState() => MvStopwatchState();
}

class MvStopwatchState extends State<MvStopwatch>
    with SingleTickerProviderStateMixin {
  // The ticker only redraws; the time comes from the wall clock, so a
  // session keeps counting while the app is in the background.
  late final Ticker _ticker = createTicker(_tick);
  late Duration _banked = widget.start ?? Duration.zero;
  DateTime? _since;
  int _shown = -1;

  Duration get elapsed {
    final since = _since;
    if (since == null) return _banked;
    final d = clock.now().difference(since);
    // A clock set back never runs the time backwards.
    return _banked + (d.isNegative ? Duration.zero : d);
  }

  bool get running => _since != null;

  void _tick(Duration _) {
    final s = elapsed.inSeconds;
    if (s != _shown) setState(() => _shown = s);
  }

  /// Anything the flow wants to remember between frames.
  Object? marker;

  /// Skips ahead (or back) to [t].
  void jumpTo(Duration t) => setState(() => _banked += t - elapsed);

  void start() {
    if (_since != null) return;
    _since = clock.now();
    _ticker.start();
    setState(() {});
  }

  void pause() {
    if (_since == null) return;
    _ticker.stop();
    setState(() {
      _banked = elapsed;
      _since = null;
    });
  }

  @override
  void initState() {
    super.initState();
    start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, this);
}

/// Columns split by the prototype's `border-left: 0.5px` (drawn and laid
/// out 1px wide by Chromium). The border sits outside the flex: 1 columns,
/// as CSS gives every column the same content width.
List<Widget> mvDivided(MvLook k, List<Widget> columns) => [
  for (final (i, c) in columns.indexed) ...[
    if (i > 0) CssBar(width: cssThinBorder, color: k.line),
    c,
  ],
];
