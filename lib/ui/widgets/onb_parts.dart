import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/design_tokens.g.dart';
import '../icons.dart';
import '../text.dart';
import 'v_page.dart';

/// Icons of the sign-in and setup screens, copied from design/baseline.
/// Monochrome ones are drawn in #000 and tinted with [OnbSvg.view].
abstract final class OnbSvg {
  static const apple =
      '<svg viewBox="0 0 24 24"><path fill="#000" d="M16.4 12.6c0-2.3 1.9-3.4 2-3.5-1.1-1.6-2.8-1.8-3.4-1.8-1.4-.1-2.8.9-3.5.9-.7 0-1.8-.8-3-.8-1.5 0-3 .9-3.8 2.3-1.6 2.8-.4 7 1.2 9.3.8 1.1 1.7 2.4 2.9 2.3 1.2 0 1.6-.7 3-.7s1.8.7 3 .7c1.3 0 2.1-1.1 2.8-2.3.9-1.3 1.3-2.6 1.3-2.6-.1 0-2.5-1-2.5-3.8zM14.1 5.8c.6-.8 1.1-1.9 1-3-.9 0-2.1.6-2.7 1.4-.6.7-1.1 1.8-1 2.9 1 .1 2.1-.5 2.7-1.3z"/></svg>';

  /// Google's mark keeps its own colours.
  static const google =
      '<svg viewBox="0 0 48 48"><path fill="#EA4335" d="M24 9.5c3.5 0 6.6 1.2 9.1 3.6l6.800-6.800C35.800 2.400 30.300 0 24 0 14.600 0 6.500 5.400 2.600 13.200l7.900 6.100C12.400 13.700 17.700 9.500 24 9.500z"/><path fill="#4285F4" d="M46.100 24.500c0-1.600-.1-3.100-.4-4.500H24v9h12.400c-.5 2.900-2.200 5.300-4.600 7l7.200 5.600c4.200-3.900 7.100-9.600 7.100-17.100z"/><path fill="#FBBC05" d="M10.500 28.700c-.5-1.500-.8-3-.8-4.700s.3-3.200.8-4.700l-7.900-6.100C.9 16.500 0 20.100 0 24s.9 7.500 2.600 10.800l7.900-6.100z"/><path fill="#34A853" d="M24 48c6.500 0 11.900-2.100 15.900-5.800l-7.200-5.600c-2.200 1.500-5 2.400-8.700 2.400-6.300 0-11.600-4.200-13.500-9.900l-7.900 6.100C6.500 42.600 14.600 48 24 48z"/></svg>';

  /// LINE's mark: a white tile with a bubble cut in the brand green.
  static const line =
      '<svg viewBox="0 0 24 24"><rect x="2" y="2" width="20" height="20" rx="6" fill="#fff"/><path d="M12 6.5c-3.6 0-6.5 2.300-6.500 5.200 0 2.600 2.300 4.700 5.400 5.100l-.4 1.700 2.400-1.600c2.900-.4 5.600-2.500 5.600-5.200 0-2.900-2.900-5.200-6.500-5.200z" fill="#06C755"/></svg>';

  static const mail =
      '<svg viewBox="0 0 24 24" fill="none" stroke="#000" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"><rect x="3.5" y="5.5" width="17" height="13" rx="2"/><path d="M4 7l8 6 8-6"/></svg>';

  static const phone =
      '<svg viewBox="0 0 24 24" fill="none" stroke="#000" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"><rect x="7" y="3" width="10" height="18" rx="2.5"/><path d="M11 18h2"/></svg>';

  static String check(double stroke) =>
      '<svg viewBox="0 0 24 24" fill="none" stroke="#000" stroke-width="$stroke" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12.5l4.5 4.5L19 7.5"/></svg>';

  static const bluetooth =
      '<svg viewBox="0 0 24 24" fill="none" stroke="#000" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round"><path d="M7 7.5l10 9-5 4.5V3l5 4.5-10 9"/></svg>';

  /// The ring seen from above: two circles.
  static String ring(double stroke) =>
      '<svg viewBox="0 0 24 24" fill="none" stroke="#000" stroke-width="$stroke" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="7.5"/><circle cx="12" cy="12" r="4.5"/></svg>';

  static Widget view(String svg, double size, [Color? color]) =>
      SvgPicture.string(
        svg,
        width: size,
        height: size,
        excludeFromSemantics: true,
        colorFilter: color == null
            ? null
            : ColorFilter.mode(color, BlendMode.srcIn),
      );
}

/// Colours of the sign-in and setup screens: the default look, or the plum
/// look of the female screens (design F*). Set with [OnbLook.scope].
class OnbLook {
  const OnbLook._({
    required this.female,
    required this.bg,
    required this.ink,
    required this.dim,
    required this.faint,
    required this.primary,
    required this.track,
    required this.hairline,
    required this.outline,
    required this.accent,
    required this.arcTrack,
    required this.check,
    required this.disc,
    required this.softDisc,
  });

  final bool female;

  /// Page background and default text.
  final Color bg, ink;

  /// Secondary text and the step counter.
  final Color dim, faint;

  /// Dark buttons, done bars, check discs and selected outlines.
  final Color primary;

  /// Bars still to do.
  final Color track;

  /// Hairlines between rows.
  final Color hairline;

  /// Outline of white sign-in buttons.
  final Color outline;

  /// Pulse rings, progress arc, spinner and caret.
  final Color accent;

  /// Track of the progress arc.
  final Color arcTrack;

  /// Ticked consent checkbox.
  final Color check;

  /// Small icon discs on white cards (Onb4) and the ring-name card.
  final Color disc, softDisc;

  static const male = OnbLook._(
    female: false,
    bg: DColors.cFFF5F5F7,
    ink: DColors.cFF0A0A0C,
    dim: DColors.cFF6E6E73,
    faint: DColors.cFFA1A1A6,
    primary: DColors.cFF0A0A0C,
    track: DColors.cFFDCDCE0,
    hairline: DColors.cFFE8E8ED,
    outline: DColors.cFFD1D1D6,
    accent: DColors.cFF0A0A0C,
    arcTrack: DColors.cFFE4E4EA,
    check: DColors.cFF0A0A0C,
    disc: DColors.cFFF5F5F7,
    softDisc: DColors.cFFF5F5F7,
  );

  static const plum = OnbLook._(
    female: true,
    bg: DFColors.cFFFAF3EF,
    ink: DFColors.cFF33262B,
    dim: DFColors.cFF7B6A70,
    faint: DFColors.cFFA89AA0,
    primary: DFColors.cFF3D2438,
    track: DFColors.cFFE8DAD8,
    hairline: DFColors.cFFEFE3DE,
    outline: DFColors.cFFE8DAD8,
    accent: DFColors.cFFE5788F,
    arcTrack: DFColors.cFFEFE3DE,
    check: DFColors.cFFA63D55,
    disc: DFColors.cFFFAF3EF,
    softDisc: DFColors.cFFF2E8E4,
  );

  static OnbLook pick(bool female) => female ? plum : male;

  static OnbLook of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_OnbLookScope>()?.look ?? male;

  /// Gives [child] this look.
  Widget scope(Widget child) => _OnbLookScope(look: this, child: child);
}

class _OnbLookScope extends InheritedWidget {
  const _OnbLookScope({required this.look, required super.child});
  final OnbLook look;

  @override
  bool updateShouldNotify(_OnbLookScope old) => old.look != look;
}

/// A full-height page that scrolls when its content does not fit
/// (small phones, large text), keeping the prototype's flex layout otherwise.
class OnbPage extends StatelessWidget {
  const OnbPage({
    super.key,
    this.color,
    required this.padding,
    required this.child,
  });

  /// Defaults to the look's background.
  final Color? color;
  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final look = OnbLook.of(context);
    return VPage(
      color: color ?? look.bg,
      child: DefaultTextStyle.merge(
        style: TextStyle(color: look.ink),
        child: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(padding: padding, child: child),
            ),
          ],
        ),
      ),
    );
  }
}

/// Round white back button (36, prototype `aria-label="戻る"`).
class OnbBackButton extends StatelessWidget {
  const OnbBackButton({super.key, required this.onTap});
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '戻る',
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: DColors.cFFFFFFFF,
          borderRadius: BorderRadius.all(Radius.circular(DRadius.r18)),
        ),
        child: VIconView(
          VIcon.chevronLeft,
          size: 20,
          color: OnbLook.of(context).ink,
        ),
      ),
    ),
  );
}

enum OnbPillTone { dark, black, white, outline, line }

/// The 52-high rounded button. Disabled buttons fade to [disabledOpacity].
class OnbPill extends StatelessWidget {
  const OnbPill(
    this.label, {
    super.key,
    this.tone = OnbPillTone.dark,
    this.icon,
    this.onTap,
    this.enabled = true,
    this.disabledOpacity = 0.3,
    this.ink,
    this.outlineColor,
  });
  final String label;
  final OnbPillTone tone;
  final Widget? icon;
  final VoidCallback? onTap;
  final bool enabled;
  final double disabledOpacity;

  /// Text colour of white and outline pills; defaults to the look's ink.
  final Color? ink;

  /// Outline of [OnbPillTone.outline]; defaults to the look's outline.
  final Color? outlineColor;

  @override
  Widget build(BuildContext context) {
    final look = OnbLook.of(context);
    final (bg, fg) = switch (tone) {
      OnbPillTone.dark => (look.primary, DColors.cFFFFFFFF),
      OnbPillTone.black => (DColors.cFF000000, DColors.cFFFFFFFF),
      OnbPillTone.white => (DColors.cFFFFFFFF, ink ?? look.ink),
      OnbPillTone.outline => (DColors.cFFFFFFFF, ink ?? look.ink),
      OnbPillTone.line => (DColors.cFF06C755, DColors.cFFFFFFFF),
    };
    Widget pill = Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(horizontal: DSpace.s16),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.all(Radius.circular(DRadius.r26)),
        border: tone == OnbPillTone.outline
            ? Border.all(color: outlineColor ?? look.outline)
            : null,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[icon!, const SizedBox(width: DSpace.s10)],
          Flexible(
            child: CssText(
              label,
              textAlign: TextAlign.center,
              style: DText.s16w600.tint(fg),
            ),
          ),
        ],
      ),
    );
    if (!enabled) pill = Opacity(opacity: disabledOpacity, child: pill);
    return Semantics(
      button: true,
      enabled: enabled,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? onTap : null,
        child: pill,
      ),
    );
  }
}

/// A 44-high text link centred in its row (あとで, 同意せずに進む, ...).
class OnbTextLink extends StatelessWidget {
  const OnbTextLink(
    this.label, {
    super.key,
    this.onTap,
    this.color,
    this.underline = false,
  });
  final String label;
  final VoidCallback? onTap;

  /// Defaults to the look's dim text.
  final Color? color;
  final bool underline;

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? OnbLook.of(context).dim;
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          alignment: Alignment.center,
          child: CssText(
            label,
            textAlign: TextAlign.center,
            style: DText.s15w500
                .tint(color)
                .copyWith(
                  decoration: underline ? TextDecoration.underline : null,
                  decorationColor: color,
                ),
          ),
        ),
      ),
    );
  }
}

/// The six step bars at the top of the setup flow.
class OnbProgress extends StatelessWidget {
  const OnbProgress({super.key, required this.done, this.total = 6});
  final int done, total;

  @override
  Widget build(BuildContext context) {
    final look = OnbLook.of(context);
    return Row(
      children: [
        for (var i = 0; i < total; i++) ...[
          if (i > 0) const SizedBox(width: DSpace.s6),
          Expanded(
            child: Container(
              height: 3,
              decoration: BoxDecoration(
                color: i < done ? look.primary : look.track,
                borderRadius: const BorderRadius.all(
                  Radius.circular(DRadius.r2),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Step counter, title and lead text of a setup step.
class OnbStepTitle extends StatelessWidget {
  const OnbStepTitle({
    super.key,
    required this.step,
    required this.title,
    required this.lead,
    this.stepColor,
  });
  final String step, title, lead;

  /// Defaults to the look's faint text.
  final Color? stepColor;

  @override
  Widget build(BuildContext context) {
    final look = OnbLook.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CssText(
          step,
          style: DText.s13w600
              .tint(stepColor ?? look.faint)
              .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
        ),
        const SizedBox(height: DSpace.s10),
        CssText(title, style: DText.s28w700h36),
        const SizedBox(height: DSpace.s10),
        CssText(lead, style: DText.s15w400h23.tint(look.dim)),
      ],
    );
  }
}

/// Back button row of the sign-in screens, with an optional trailing widget.
class OnbAuthBar extends StatelessWidget {
  const OnbAuthBar({super.key, required this.onBack, this.trailing});
  final VoidCallback? onBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 44,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        OnbBackButton(onTap: onBack),
        ?trailing,
      ],
    ),
  );
}

/// 「キャンセル」 at the right of the sign-in bar.
class OnbCancel extends StatelessWidget {
  const OnbCancel({super.key, this.onTap});
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: Container(
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsets.symmetric(horizontal: DSpace.s4),
      alignment: Alignment.center,
      child: CssText('キャンセル', style: DText.s15w500.tint(DColors.cFF6E6E73)),
    ),
  );
}

/// Small grey title over a sign-in heading, the heading and its lead text.
class OnbAuthTitle extends StatelessWidget {
  const OnbAuthTitle({
    super.key,
    this.eyebrow,
    required this.title,
    required this.lead,
    this.top = DSpace.s4,
  });
  final String? eyebrow;
  final String title, lead;
  final double top;

  @override
  Widget build(BuildContext context) {
    final dim = OnbLook.of(context).dim;
    return Padding(
      padding: EdgeInsets.fromLTRB(DSpace.s4, top, DSpace.s4, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (eyebrow != null) ...[
            CssText(eyebrow!, style: DText.s13w600h18.tint(dim)),
            const SizedBox(height: DSpace.s10),
          ],
          CssText(title, style: DText.s28w700h36),
          const SizedBox(height: DSpace.s10),
          CssText(lead, style: DText.s15w400h23.tint(dim)),
        ],
      ),
    );
  }
}

/// 「続けると、利用規約とプライバシーポリシーに同意したことになります。」
class OnbTerms extends StatefulWidget {
  const OnbTerms({super.key, this.onOpen});

  /// Called with 'Terms' or 'Privacy'.
  final ValueChanged<String>? onOpen;

  @override
  State<OnbTerms> createState() => _OnbTermsState();
}

class _OnbTermsState extends State<OnbTerms> {
  late final _terms = TapGestureRecognizer()
    ..onTap = () => widget.onOpen?.call('Terms');
  late final _privacy = TapGestureRecognizer()
    ..onTap = () => widget.onOpen?.call('Privacy');

  @override
  void dispose() {
    _terms.dispose();
    _privacy.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final faint = OnbLook.of(context).faint;
    final link = TextStyle(
      decoration: TextDecoration.underline,
      decorationColor: faint,
    );
    return CssText.rich(
      TextSpan(
        children: [
          const TextSpan(text: '続けると、'),
          TextSpan(text: '利用規約', style: link, recognizer: _terms),
          const TextSpan(text: 'と'),
          TextSpan(text: 'プライバシーポリシー', style: link, recognizer: _privacy),
          const TextSpan(text: 'に同意したことになります。'),
        ],
      ),
      textAlign: TextAlign.center,
      style: DText.s11w400h17.tint(faint),
    );
  }
}

/// Label, white input field and format hint of the contact screens.
class OnbField extends StatelessWidget {
  const OnbField({
    super.key,
    required this.label,
    required this.controller,
    required this.hint,
    required this.keyboardType,
    required this.autofill,
    this.prefix,
    this.error,
    this.onChanged,
  });
  final String label, hint;
  final TextEditingController controller;
  final TextInputType keyboardType;
  final String autofill;
  final String? prefix, error;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: DSpace.s4),
        child: CssText(label, style: DText.s13w600h18.tint(DColors.cFF3A3A3C)),
      ),
      const SizedBox(height: DSpace.s8),
      Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(horizontal: DSpace.s16),
        decoration: const BoxDecoration(
          color: DColors.cFFFFFFFF,
          borderRadius: BorderRadius.all(Radius.circular(DRadius.r16)),
        ),
        child: Row(
          children: [
            if (prefix != null) ...[
              // Centred at a half px; Chromium paints the border on a
              // whole px.
              CssSnap(
                child: Container(
                  padding: const EdgeInsets.only(right: DSpace.s10),
                  decoration: const BoxDecoration(
                    border: Border(right: BorderSide(color: DColors.cFFE5E5EA)),
                  ),
                  child: CssText(
                    prefix!,
                    style: DText.s17w600
                        .tint(DColors.cFF3A3A3C)
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ),
              ),
              const SizedBox(width: DSpace.s10),
            ],
            Expanded(
              child: TextField(
                controller: controller,
                onChanged: onChanged,
                keyboardType: keyboardType,
                autofillHints: [autofill],
                autocorrect: false,
                cursorColor: DColors.cFF0A0A0C,
                style: DText.s17w400.tint(DColors.cFF0A0A0C).field,
                decoration: InputDecoration.collapsed(
                  hintText: hint,
                  hintStyle: DText.s17w400.tint(DColors.cFF6E6E73).field,
                ),
              ),
            ),
          ],
        ),
      ),
      if (error != null) ...[
        const SizedBox(height: DSpace.s8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: DSpace.s4),
          child: CssText(
            error!,
            style: DText.s13w400h18.tint(DColors.cFFC4302B),
            semanticsLabel: error,
          ),
        ),
      ],
    ],
  );
}

/// Six boxes over one hidden text field: type or paste the 6-digit code.
class OnbCodeBoxes extends StatelessWidget {
  const OnbCodeBoxes({
    super.key,
    required this.controller,
    this.focusNode,
    this.onChanged,
  });
  final TextEditingController controller;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context, v, _) {
          final code = v.text;
          final ok = code.length == 6;
          final active = code.length < 5 ? code.length : 5;
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < 6; i++)
                Flexible(
                  child: Container(
                    width: 48,
                    height: 58,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: DColors.cFFFFFFFF,
                      borderRadius: const BorderRadius.all(
                        Radius.circular(DRadius.r14),
                      ),
                      border: i == active && !ok
                          ? Border.all(color: DColors.cFF0A0A0C, width: 2)
                          : Border.all(color: DColors.cFFE5E5EA),
                    ),
                    child: CssText(
                      i < code.length ? code[i] : '',
                      style: DText.s26w600.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
      Positioned.fill(
        child: Opacity(
          opacity: 0,
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            onChanged: onChanged,
            keyboardType: TextInputType.number,
            autofillHints: const [AutofillHints.oneTimeCode],
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            showCursor: false,
            enableInteractiveSelection: false,
            style: DText.s16w400,
            decoration: const InputDecoration.collapsed(hintText: '確認コード（6 桁）'),
            expands: true,
            maxLines: null,
          ),
        ),
      ),
    ],
  );
}

/// White card of label / value rows split by hairlines.
class OnbFactsCard extends StatelessWidget {
  const OnbFactsCard({super.key, required this.rows});
  final List<(String, Widget)> rows;

  @override
  Widget build(BuildContext context) {
    final look = OnbLook.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DSpace.s20,
        vertical: DSpace.s4,
      ),
      decoration: const BoxDecoration(
        color: DColors.cFFFFFFFF,
        borderRadius: BorderRadius.all(Radius.circular(DRadius.r20)),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++)
            Container(
              // CSS min-height (content box) plus the border.
              constraints: BoxConstraints(
                minHeight: 48 + (i == 0 ? 0 : cssThinBorder),
              ),
              decoration: i == 0
                  ? null
                  : BoxDecoration(
                      border: Border(
                        top: BorderSide(
                          color: look.hairline,
                          width: cssThinBorder,
                        ),
                      ),
                    ),
              child: Row(
                children: [
                  CssText(rows[i].$1, style: DText.s15w400.tint(look.dim)),
                  const SizedBox(width: DSpace.s12),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: rows[i].$2,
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

/// Black disc with a white check (done screens).
class OnbCheckDisc extends StatelessWidget {
  const OnbCheckDisc({super.key, this.size = 56, this.icon = 28});
  final double size, icon;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: OnbLook.of(context).primary,
      shape: BoxShape.circle,
    ),
    child: OnbSvg.view(
      OnbSvg.check(size > 30 ? 2.4 : 2.6),
      icon,
      DColors.cFFFFFFFF,
    ),
  );
}
