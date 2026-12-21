import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../theme/design_tokens.g.dart';
import '../../icons.dart';
import '../../text.dart';
import '../../widgets/onb_parts.dart';

/// Frame of a setup step: bars, step title, a centred middle and the bottom.
class _Step extends StatelessWidget {
  const _Step({
    required this.look,
    required this.done,
    required this.title,
    required this.lead,
    required this.middle,
    required this.bottom,
  });
  final OnbLook look;
  final int done;
  final String title, lead;
  final Widget middle;
  final List<Widget> bottom;

  @override
  Widget build(BuildContext context) => look.scope(
    OnbPage(
      padding: const EdgeInsets.fromLTRB(24, 62, 24, 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OnbProgress(done: done),
          const SizedBox(height: DSpace.s28),
          OnbStepTitle(step: '$done / 6', title: title, lead: lead),
          Expanded(
            child: Center(child: CssSnap(child: middle)),
          ),
          ...bottom,
        ],
      ),
    ),
  );
}

Widget _disc(double size, Widget child) => Container(
  width: size,
  height: size,
  alignment: Alignment.center,
  decoration: const BoxDecoration(
    color: DColors.cFFFFFFFF,
    shape: BoxShape.circle,
  ),
  child: child,
);

Widget _hint(String text, Color color) => Padding(
  padding: const EdgeInsets.only(bottom: DSpace.s10),
  child: CssText.rich(
    cjkTrimmed(text),
    textAlign: TextAlign.center,
    style: DText.s13w400h19.tint(color),
  ),
);

// ---------------------------------------------------------------------------

enum OnbGender { female, male }

/// 1 / 6 性別を選ぶ (design: OnbGender).
class OnbGenderView extends StatefulWidget {
  const OnbGenderView({super.key, this.selected, this.onSelect});
  final OnbGender? selected;

  /// Female goes on to the plum screens (FOnb2), male to Onb2.
  final ValueChanged<OnbGender>? onSelect;

  @override
  State<OnbGenderView> createState() => _OnbGenderViewState();
}

class _OnbGenderViewState extends State<OnbGenderView> {
  late OnbGender? _selected = widget.selected;

  @override
  Widget build(BuildContext context) {
    Widget option(OnbGender g, String label) {
      final on = _selected == g;
      return Semantics(
        inMutuallyExclusiveGroup: true,
        checked: on,
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            setState(() => _selected = g);
            widget.onSelect?.call(g);
          },
          child: Container(
            constraints: const BoxConstraints(minHeight: 72),
            padding: const EdgeInsets.fromLTRB(22, 0, 18, 0),
            decoration: BoxDecoration(
              color: DColors.cFFFFFFFF,
              borderRadius: const BorderRadius.all(
                Radius.circular(DRadius.r20),
              ),
              border: on
                  ? Border.all(color: DColors.cFF0A0A0C, width: 2)
                  : null,
            ),
            child: Row(
              children: [
                Expanded(child: CssText(label, style: DText.s17w600)),
                const SizedBox(width: DSpace.s14),
                const ExcludeSemantics(
                  child: VIconView(
                    VIcon.chevron,
                    size: 16,
                    color: DColors.cFFC7C7CC,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return _Step(
      look: OnbLook.male,
      done: 1,
      title: '性別を選ぶ',
      lead: '記録の計算と、ホームの表示に使います。',
      middle: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          option(OnbGender.female, '女性'),
          const SizedBox(height: DSpace.s10),
          option(OnbGender.male, '男性'),
          const SizedBox(height: DSpace.s18),
          CssText(
            'あとから、マイページで変更できます',
            textAlign: TextAlign.center,
            style: DText.s13w400h19.tint(DColors.cFF6E6E73),
          ),
        ],
      ),
      bottom: const [SizedBox(height: 96)],
    );
  }
}

// ---------------------------------------------------------------------------

/// 2 / 6 Bluetooth をオンにする (design: Onb2, FOnb2).
class OnbBluetoothView extends StatelessWidget {
  const OnbBluetoothView({
    super.key,
    this.female = false,
    this.onAllow,
    this.onLater,
  });

  /// Plum colours and the friendly copy (design FOnb2).
  final bool female;
  final VoidCallback? onAllow, onLater;

  @override
  Widget build(BuildContext context) {
    final look = OnbLook.pick(female);
    return _Step(
      look: look,
      done: 2,
      title: female ? 'Bluetooth を\nオンにしてね' : 'Bluetooth を\nオンにする',
      lead: female
          ? 'リングとの接続だけに使うよ。\n位置情報や連絡先は使わないから、安心してね。'
          : 'リングとの接続だけに使います。位置情報や連絡先は使いません。',
      middle: _disc(176, OnbSvg.view(OnbSvg.bluetooth, 64, look.ink)),
      bottom: [
        OnbPill('許可する', onTap: onAllow),
        const SizedBox(height: DSpace.s6),
        OnbTextLink('あとで', onTap: onLater),
      ],
    );
  }
}

// ---------------------------------------------------------------------------

/// 3 / 6 リングを探しています (design: Onb3).
class OnbSearchView extends StatefulWidget {
  const OnbSearchView({
    super.key,
    this.female = false,
    this.animate = true,
    this.onShowFound,
  });

  /// Plum colours and the friendly copy (design FOnb3).
  final bool female;

  /// Pulse rings around the ring; off draws them still, as the design does.
  final bool animate;
  final VoidCallback? onShowFound;

  @override
  State<OnbSearchView> createState() => _OnbSearchViewState();
}

class _OnbSearchViewState extends State<OnbSearchView>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = !widget.animate || MediaQuery.disableAnimationsOf(context);
    if (still) {
      _pulse.stop();
    } else if (!_pulse.isAnimating) {
      _pulse.repeat();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  Widget _ring(double phase) => AnimatedBuilder(
    animation: _pulse,
    builder: (context, child) {
      if (!_pulse.isAnimating) return child!;
      final t = Curves.easeOut.transform((_pulse.value + phase) % 1);
      return Opacity(
        opacity: 0.7 * (1 - t),
        child: Transform.scale(scale: 0.6 + t, child: child),
      );
    },
    child: Container(
      width: 130,
      height: 130,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: _look.accent, width: 1.5),
      ),
    ),
  );

  OnbLook get _look => OnbLook.pick(widget.female);

  @override
  Widget build(BuildContext context) => _Step(
    look: _look,
    done: 3,
    title: widget.female ? 'リングを\n探しているよ' : 'リングを\n探しています',
    lead: widget.female
        ? '充電ケースから出して、スマホの近くに置いてね。'
        : '充電ケースから出して、スマホの近くに置いてください。',
    middle: SizedBox(
      width: 240,
      height: 240,
      child: Stack(
        alignment: Alignment.center,
        children: [
          _ring(0),
          _ring(0.5),
          _disc(120, OnbSvg.view(OnbSvg.ring(1.4), 52, _look.ink)),
        ],
      ),
    ),
    bottom: [
      widget.female
          ? _hint('見つからないときは、充電ケースに 3 秒戻してみてね', _look.dim)
          : _hint('見つからないときは、充電ケースに 3 秒戻してから出してください', _look.faint),
      const SizedBox(height: DSpace.s6),
      OnbPill(
        '見つかったリングを見る',
        tone: OnbPillTone.white,
        onTap: widget.onShowFound,
      ),
    ],
  );
}

// ---------------------------------------------------------------------------

/// A ring found nearby.
class FoundRing {
  const FoundRing(this.serial, this.detail, {this.inReach = true});
  final String serial, detail;

  /// Rings too far away are shown faded and cannot be chosen.
  final bool inReach;
}

/// 4 / 6 リングを選ぶ (design: Onb4).
class OnbPickRingView extends StatefulWidget {
  const OnbPickRingView({
    super.key,
    required this.rings,
    this.selected = 0,
    this.female = false,
    this.onConnect,
  });
  final List<FoundRing> rings;

  /// Plum colours and the friendly copy (design FOnb4).
  final bool female;
  final int selected;

  /// Called with the serial of the ring to connect.
  final ValueChanged<String>? onConnect;

  @override
  State<OnbPickRingView> createState() => _OnbPickRingViewState();
}

class _OnbPickRingViewState extends State<OnbPickRingView> {
  late int _selected = widget.selected;

  @override
  Widget build(BuildContext context) {
    final look = OnbLook.pick(widget.female);
    Widget card(int i) {
      final r = widget.rings[i];
      final on = i == _selected && r.inReach;
      Widget c = Container(
        padding: const EdgeInsets.symmetric(
          horizontal: DSpace.s18,
          vertical: DSpace.s16,
        ),
        decoration: const BoxDecoration(
          color: DColors.cFFFFFFFF,
          borderRadius: BorderRadius.all(Radius.circular(DRadius.r20)),
        ),
        // CSS inset box-shadow: drawn inside, the card keeps its height.
        foregroundDecoration: on
            ? BoxDecoration(
                borderRadius: const BorderRadius.all(
                  Radius.circular(DRadius.r20),
                ),
                border: Border.all(color: look.primary, width: 2),
              )
            : null,
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: look.disc,
                shape: BoxShape.circle,
              ),
              child: OnbSvg.view(OnbSvg.ring(1.6), 24, look.ink),
            ),
            const SizedBox(width: DSpace.s14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CssText(
                    r.serial,
                    style: DText.s17w600.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: DSpace.s2),
                  CssText(r.detail, style: DText.s13w400.tint(look.dim)),
                ],
              ),
            ),
            if (on) ...[
              const SizedBox(width: DSpace.s14),
              Container(
                height: 34,
                padding: const EdgeInsets.symmetric(horizontal: DSpace.s16),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: look.primary,
                  borderRadius: const BorderRadius.all(
                    Radius.circular(DRadius.r17),
                  ),
                ),
                child: CssText(
                  '接続',
                  style: DText.s14w600.tint(DColors.cFFFFFFFF),
                ),
              ),
            ],
          ],
        ),
      );
      if (!r.inReach) return Opacity(opacity: 0.5, child: c);
      return Semantics(
        button: true,
        selected: on,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            setState(() => _selected = i);
            widget.onConnect?.call(r.serial);
          },
          child: c,
        ),
      );
    }

    return _Step(
      look: look,
      done: 4,
      title: 'リングを選ぶ',
      lead: widget.female
          ? 'リングの内側にある 4 桁と、同じものを選んでね。'
          : 'リングの内側に刻印された 4 桁と同じものを選んでください。',
      middle: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < widget.rings.length; i++) ...[
            if (i > 0) const SizedBox(height: DSpace.s10),
            card(i),
          ],
        ],
      ),
      bottom: const [],
    );
  }
}

// ---------------------------------------------------------------------------

/// Longest ring name.
const onbNameMax = 10;

/// Names offered under the field on the plum screen (design FOnbName).
const onbNameSuggestions = ['ルナ', 'ソラ', 'コハク', 'まもる'];

/// 5 / 6 リングに名前をつける (design: OnbName, FOnbName).
class OnbNameView extends StatefulWidget {
  const OnbNameView({
    super.key,
    this.initial = '',
    this.autofocus = false,
    this.female = false,
    this.suggestions,
    this.onSubmit,
    this.onLater,
  });
  final String initial;
  final bool autofocus;

  /// Plum colours, the friendly copy and name suggestions (design FOnbName).
  final bool female;

  /// Names to pick with one tap; defaults to [onbNameSuggestions] when
  /// [female], none otherwise.
  final List<String>? suggestions;

  /// Called with the trimmed name.
  final ValueChanged<String>? onSubmit;
  final VoidCallback? onLater;

  @override
  State<OnbNameView> createState() => _OnbNameViewState();
}

class _OnbNameViewState extends State<OnbNameView> {
  // Caret at the end, as the design draws it.
  late final _c = TextEditingController.fromValue(
    TextEditingValue(
      text: widget.initial,
      selection: TextSelection.collapsed(offset: widget.initial.length),
    ),
  );

  late final _focus = FocusNode()..addListener(() => setState(() {}));

  @override
  void dispose() {
    _c.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _pick(String n) => setState(
    () => _c.value = TextEditingValue(
      text: n,
      selection: TextSelection.collapsed(offset: n.length),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final name = _c.text.trim();
    final f = widget.female;
    final look = OnbLook.pick(f);
    final suggestions =
        widget.suggestions ?? (f ? onbNameSuggestions : const <String>[]);
    return _Step(
      look: look,
      done: 5,
      title: f ? 'リングに\n名前をつけよう' : 'リングに\n名前をつける',
      lead: f
          ? 'これから毎日、あなたを見守るよ。\n呼びやすい名前をつけてね。'
          : 'これから毎日、いちばん近くであなたを見守ります。呼びやすい名前をつけてください。',
      middle: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _disc(96, OnbSvg.view(OnbSvg.ring(1.4), 44, look.ink)),
          const SizedBox(height: DSpace.s24),
          Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: DSpace.s18),
            decoration: const BoxDecoration(
              color: DColors.cFFFFFFFF,
              borderRadius: BorderRadius.all(Radius.circular(DRadius.r16)),
            ),
            // CSS inset box-shadow: the outline takes no room.
            foregroundDecoration: BoxDecoration(
              borderRadius: const BorderRadius.all(
                Radius.circular(DRadius.r16),
              ),
              border: Border.all(color: look.primary, width: 2),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Stack(
                    alignment: Alignment.centerLeft,
                    children: [
                      // The field takes the input; the prototype's text and
                      // caret (a 2 × 22 bar 3 after the text, 4 below the
                      // baseline) are drawn over it as one CSS line.
                      Semantics(
                        label: 'リングの名前',
                        child: TextField(
                          controller: _c,
                          focusNode: _focus,
                          autofocus: widget.autofocus,
                          onChanged: (_) => setState(() {}),
                          inputFormatters: [
                            LengthLimitingTextInputFormatter(onbNameMax),
                          ],
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) {
                            if (name.isNotEmpty) widget.onSubmit?.call(name);
                          },
                          showCursor: false,
                          style: DText.s20w600.tint(DColors.c00000000).field,
                          decoration: const InputDecoration.collapsed(
                            hintText: null,
                          ),
                        ),
                      ),
                      IgnorePointer(
                        child: ExcludeSemantics(
                          child: CssText.rich(
                            TextSpan(
                              text: _c.text,
                              children: [
                                if (_focus.hasFocus)
                                  WidgetSpan(
                                    alignment:
                                        PlaceholderAlignment.aboveBaseline,
                                    baseline: TextBaseline.alphabetic,
                                    child: Padding(
                                      padding: const EdgeInsets.only(left: 3),
                                      child: Transform.translate(
                                        offset: const Offset(0, 4),
                                        child: Container(
                                          width: 2,
                                          height: 22,
                                          color: look.accent,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            maxLines: 1,
                            style: DText.s20w600.tint(look.ink),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                CssText(
                  '${_c.text.characters.length} / $onbNameMax',
                  style: DText.s13w400
                      .tint(look.faint)
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ],
            ),
          ),
          if (suggestions.isNotEmpty) ...[
            const SizedBox(height: DSpace.s12),
            Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: DSpace.s8,
                runSpacing: DSpace.s8,
                children: [
                  for (final n in suggestions)
                    _NameChip(
                      n,
                      look: look,
                      on: n == name,
                      onTap: () => _pick(n),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
      bottom: [
        // FOnbName draws the hint and あとで in the default grey.
        _hint(
          f
              ? '「あとで」を選ぶと、「$onbDefaultRingName」とお呼びします。\n名前はいつでも変えられます。'
              : '「あとで」を選ぶと、「$onbDefaultRingName」とお呼びします。名前はいつでも変更できます。',
          f ? DColors.cFF6E6E73 : look.faint,
        ),
        const SizedBox(height: DSpace.s6),
        OnbPill(
          'この名前にする',
          enabled: name.isNotEmpty,
          onTap: () => widget.onSubmit?.call(name),
        ),
        const SizedBox(height: DSpace.s6),
        OnbTextLink('あとで', color: DColors.cFF6E6E73, onTap: widget.onLater),
      ],
    );
  }
}

/// A 34-high name suggestion; the current name is outlined.
class _NameChip extends StatelessWidget {
  const _NameChip(
    this.label, {
    required this.look,
    required this.on,
    this.onTap,
  });
  final String label;
  final OnbLook look;
  final bool on;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: on,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: DSpace.s14),
        decoration: const BoxDecoration(
          color: DColors.cFFFFFFFF,
          borderRadius: BorderRadius.all(Radius.circular(DRadius.r17)),
        ),
        // CSS inset box-shadow: the outline does not widen the chip.
        foregroundDecoration: on
            ? BoxDecoration(
                borderRadius: const BorderRadius.all(
                  Radius.circular(DRadius.r17),
                ),
                border: Border.all(color: look.primary, width: 1.5),
              )
            : null,
        child: Align(
          widthFactor: 1,
          child: CssText(
            label,
            style: DFText.s14w500.tint(on ? look.ink : look.dim),
          ),
        ),
      ),
    ),
  );
}

// ---------------------------------------------------------------------------

/// What the ring reports when it is connected again (design: RingNameHas /
/// RingNameNone). [name] is null when the ring has none.
class RingNameData {
  const RingNameData({required this.serial, this.name});
  final String serial;
  final String? name;
}

/// Name used when the ring has none.
const onbDefaultRingName = 'VOLTGEN スマートリング';

/// 5 / 6 for a ring that has been used before.
class RingNameView extends StatelessWidget {
  const RingNameView({
    super.key,
    required this.data,
    this.female = false,
    this.onKeep,
    this.onRename,
    this.onLater,
  });
  final RingNameData data;

  /// Plum colours and the friendly copy (design FRingNameHas / None).
  final bool female;

  /// このまま使う (named ring).
  final VoidCallback? onKeep;

  /// 名前を変える / 名前をつける.
  final VoidCallback? onRename;

  /// あとで (unnamed ring).
  final VoidCallback? onLater;

  @override
  Widget build(BuildContext context) {
    final name = data.name;
    final has = name != null;
    final f = female;
    final look = OnbLook.pick(f);
    return look.scope(
      OnbPage(
        padding: const EdgeInsets.fromLTRB(24, 62, 24, 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const OnbProgress(done: 5),
            const SizedBox(height: DSpace.s28),
            OnbStepTitle(
              step: '5 / 6',
              stepColor: look.dim,
              title: switch ((has, f)) {
                (true, false) => 'このリングの名前は\n「$name」です',
                (true, true) => 'このリングの名前は\n「$name」だよ',
                (false, false) => 'このリングには、\nまだ名前がありません',
                (false, true) => 'このリングには、\nまだ名前がないよ',
              },
              lead: switch ((has, f)) {
                (true, false) => '前に使っていたときの名前が残っています。',
                (true, true) => '前に使っていたときの名前が残っているよ。',
                (false, false) =>
                  '名前をつけると、アプリの中でその名前で呼びます。つけないときは「$onbDefaultRingName」と呼びます。',
                (false, true) =>
                  '名前をつけると、アプリの中でその名前で呼ぶよ。つけないときは「$onbDefaultRingName」と呼ぶね。',
              },
            ),
            const SizedBox(height: DSpace.s12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(DSpace.s20),
                    decoration: const BoxDecoration(
                      color: DColors.cFFFFFFFF,
                      borderRadius: BorderRadius.all(
                        Radius.circular(DRadius.r24),
                      ),
                    ),
                    child: Row(
                      children: [
                        // Centred against the text at a half px; Chromium
                        // paints it on a whole px.
                        CssSnap(
                          child: Container(
                            width: 56,
                            height: 56,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: look.softDisc,
                              shape: BoxShape.circle,
                            ),
                            child: OnbSvg.view(OnbSvg.ring(1.5), 30, look.ink),
                          ),
                        ),
                        const SizedBox(width: DSpace.s16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CssText(
                                name ?? onbDefaultRingName,
                                style: DText.s20w700h26,
                              ),
                              const SizedBox(height: DSpace.s4),
                              CssText(
                                'シリアル ${data.serial}',
                                style: DText.s13w400h18
                                    .tint(look.dim)
                                    .copyWith(
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: DSpace.s20),
                  CssText(
                    switch ((has, f)) {
                      (true, false) => '名前を変えますか？',
                      (true, true) => '名前を変える？',
                      (false, false) => '名前をつけますか？',
                      (false, true) => '名前をつける？',
                    },
                    textAlign: TextAlign.center,
                    style: DText.s17w600h24,
                  ),
                ],
              ),
            ),
            const SizedBox(height: DSpace.s12),
            if (has) ...[
              OnbPill('このまま使う', onTap: onKeep),
              const SizedBox(height: DSpace.s10),
              OnbPill('名前を変える', tone: OnbPillTone.white, onTap: onRename),
            ] else ...[
              OnbPill('名前をつける', onTap: onRename),
              const SizedBox(height: DSpace.s10),
              OnbTextLink('あとで', onTap: onLater),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------

/// Progress of the first sync (Onb5 after consent).
class OnbSyncData {
  const OnbSyncData({
    required this.percent,
    required this.days,
    this.connected = true,
    this.clockSet = true,
  });
  final int percent, days;
  final bool connected, clockSet;
}

/// 6 / 6 健康データの保存と分析 → 記録を同期しています (design: Onb5).
class OnbConsentView extends StatefulWidget {
  const OnbConsentView({
    super.key,
    required this.ringName,
    this.sync,
    this.female = false,
    this.onStart,
    this.onSkip,
    this.onNext,
    this.onPrivacy,
  });
  final String ringName;

  /// Null until saving has started.
  final OnbSyncData? sync;

  /// Plum colours and the friendly copy (design FOnb5).
  final bool female;

  /// 同意して保存をはじめる.
  final VoidCallback? onStart;

  /// 同意せずに進む.
  final VoidCallback? onSkip;

  /// 次へ (while syncing).
  final VoidCallback? onNext;
  final VoidCallback? onPrivacy;

  @override
  State<OnbConsentView> createState() => _OnbConsentViewState();
}

class _OnbConsentViewState extends State<OnbConsentView> {
  bool _agreed = false;

  bool get _f => widget.female;
  OnbLook get _look => OnbLook.pick(_f);

  @override
  Widget build(BuildContext context) {
    final sync = widget.sync;
    return _look.scope(
      OnbPage(
        padding: const EdgeInsets.fromLTRB(24, 62, 24, 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const OnbProgress(done: 6),
            const SizedBox(height: DSpace.s28),
            OnbStepTitle(
              step: '6 / 6',
              title: sync == null
                  ? '健康データの\n保存と分析'
                  : (_f ? '記録を\n同期しているよ' : '記録を\n同期しています'),
              lead: sync == null
                  ? '${widget.ringName}の記録を保存して分析するには、あなたの同意が必要です。'
                  : (_f
                        ? 'アプリを閉じても大丈夫。\n次に開いたとき、続きから保存するね。'
                        : 'アプリを閉じても、次に開いたときに続きから保存します。'),
            ),
            if (sync == null) ...[
              Expanded(child: _consent()),
              OnbPill(
                '同意して保存をはじめる',
                enabled: _agreed,
                disabledOpacity: 0.35,
                onTap: widget.onStart,
              ),
              const SizedBox(height: DSpace.s6),
              OnbTextLink('同意せずに進む', onTap: widget.onSkip),
            ] else ...[
              Expanded(
                child: Center(child: CssSnap(child: _syncing(sync))),
              ),
              // FOnb5 keeps the default ink on 次へ.
              OnbPill(
                '次へ',
                tone: OnbPillTone.white,
                ink: DColors.cFF0A0A0C,
                onTap: widget.onNext,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _consent() {
    final look = _look;
    Widget row(String label, String value, {bool first = false}) => Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: DSpace.s12),
      decoration: first
          ? null
          : BoxDecoration(
              border: Border(
                top: BorderSide(color: look.hairline, width: cssThinBorder),
              ),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CssText(label, style: DText.s12w600h17.tint(look.dim)),
          const SizedBox(height: DSpace.s2),
          CssText(value, style: DText.s15w400h22),
        ],
      ),
    );
    const pad = EdgeInsets.symmetric(horizontal: DSpace.s4);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DSpace.s16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: DSpace.s18,
              vertical: DSpace.s4,
            ),
            decoration: const BoxDecoration(
              color: DColors.cFFFFFFFF,
              borderRadius: BorderRadius.all(Radius.circular(DRadius.r20)),
            ),
            child: Column(
              children: [
                row(
                  '保存する項目',
                  _f ? '心拍・血中酸素・HRV・睡眠・歩数・生理周期の記録' : '心拍・血中酸素・HRV・睡眠・歩数',
                  first: true,
                ),
                row(
                  '利用目的',
                  _f ? '毎朝のひとこと、運動の目安づくり、周期のリズム' : '毎朝のひとこと、運動の目安づくり',
                ),
                row('保存先', 'ログインしたアカウント（クラウド）'),
              ],
            ),
          ),
          const SizedBox(height: DSpace.s12),
          Align(
            alignment: Alignment.centerLeft,
            child: GestureDetector(
              onTap: widget.onPrivacy,
              child: Padding(
                padding: pad,
                child: CssText(
                  'プライバシーポリシーを詳しく見る',
                  style: DText.s13w400h19
                      .tint(look.dim)
                      .copyWith(
                        decoration: TextDecoration.underline,
                        decorationColor: look.dim,
                      ),
                ),
              ),
            ),
          ),
          const SizedBox(height: DSpace.s12),
          Semantics(
            checked: _agreed,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => _agreed = !_agreed),
              child: Container(
                constraints: const BoxConstraints(minHeight: 44),
                padding: pad,
                child: Row(
                  children: [
                    _Checkbox(on: _agreed, color: look.check),
                    const SizedBox(width: DSpace.s10),
                    const Expanded(
                      child: CssText(
                        '健康データの保存と分析に同意する',
                        style: DText.s15w600h22,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: DSpace.s12),
          Padding(
            padding: pad,
            child: CssText(
              '医師の診断に代わるものではありません。同意は設定からいつでも取り消せます。同意しない場合、記録はこのスマホにだけ残ります。',
              style: DText.s12w400h18.tint(look.dim),
            ),
          ),
        ],
      ),
    );
  }

  Widget _syncing(OnbSyncData s) {
    final look = _look;
    Widget item(bool done, String text) => Padding(
      padding: const EdgeInsets.only(top: DSpace.s14),
      child: Row(
        children: [
          SizedBox(
            width: 22,
            height: 22,
            child: done
                ? const OnbCheckDisc(size: 22, icon: 14)
                : Center(
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: look.accent,
                      ),
                    ),
                  ),
          ),
          const SizedBox(width: DSpace.s12),
          Expanded(
            child: CssText(
              text,
              style: DText.s15w400.tint(done ? look.ink : look.dim),
            ),
          ),
        ],
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 156,
          height: 156,
          child: CustomPaint(
            painter: _RingProgress(
              s.percent / 100,
              track: look.arcTrack,
              color: look.accent,
            ),
            child: Center(
              child: CssText.rich(
                TextSpan(
                  children: [
                    TextSpan(text: '${s.percent}'),
                    WidgetSpan(
                      alignment: PlaceholderAlignment.baseline,
                      baseline: TextBaseline.alphabetic,
                      child: Padding(
                        padding: const EdgeInsets.only(left: DSpace.s4),
                        child: CssText(
                          '%',
                          style: DText.s15w500.tint(look.dim),
                        ),
                      ),
                    ),
                  ],
                ),
                style: DText.s40w600h42.numeric,
                semanticsLabel: '保存 ${s.percent}%',
              ),
            ),
          ),
        ),
        const SizedBox(height: DSpace.s32 - DSpace.s14),
        item(
          s.connected,
          _f ? '${widget.ringName}とつながったよ' : '${widget.ringName}とつながりました',
        ),
        item(s.clockSet, _f ? '時刻を合わせたよ' : '時刻を合わせました'),
        item(false, _f ? '${s.days} 日分の記録を保存しているよ' : '${s.days} 日分の記録を保存中'),
      ],
    );
  }
}

class _Checkbox extends StatelessWidget {
  const _Checkbox({required this.on, required this.color});
  final bool on;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 22,
    height: 22,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: on ? color : DColors.cFFFFFFFF,
      borderRadius: const BorderRadius.all(Radius.circular(DRadius.r3)),
      border: on ? null : Border.all(color: DColors.cFF6E6E73),
    ),
    child: on ? OnbSvg.view(OnbSvg.check(2.6), 16, DColors.cFFFFFFFF) : null,
  );
}

class _RingProgress extends CustomPainter {
  const _RingProgress(this.value, {required this.track, required this.color});
  final double value;
  final Color track, color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 3;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..color = track;
    canvas.drawCircle(c, r, p);
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      -math.pi / 2,
      2 * math.pi * value,
      false,
      p
        ..color = color
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_RingProgress old) =>
      old.value != value || old.track != track || old.color != color;
}

// ---------------------------------------------------------------------------

/// The settings Onb6 lists as already on.
class OnbDoneData {
  const OnbDoneData({required this.ringName, required this.settings});
  final String ringName;

  /// Label and state, e.g. (心拍・血中酸素の自動測定, オン).
  final List<(String, String)> settings;
}

/// ルナの準備ができました (design: Onb6).
class OnbDoneView extends StatelessWidget {
  const OnbDoneView({
    super.key,
    required this.data,
    this.female = false,
    this.onHome,
  });
  final OnbDoneData data;

  /// Plum colours and the friendly copy (design FOnb6).
  final bool female;
  final VoidCallback? onHome;

  @override
  Widget build(BuildContext context) {
    final n = data.ringName;
    final f = female;
    final look = OnbLook.pick(f);
    return look.scope(
      OnbPage(
        padding: const EdgeInsets.fromLTRB(24, 62, 24, 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: DSpace.s40),
            const Align(alignment: Alignment.centerLeft, child: OnbCheckDisc()),
            const SizedBox(height: DSpace.s26),
            CssText(
              f ? '$nの準備が\nできたよ' : '$nの準備が\nできました',
              style: DText.s28w700h36,
            ),
            const SizedBox(height: DSpace.s14),
            CssText(
              f
                  ? '今夜は、$nをつけたまま眠ってね。\n明日の朝、今夜の眠りを伝えるね。'
                  : '今夜は$nをつけたまま眠ってください。\n明日の朝、今夜の眠りをお伝えします。',
              style: DText.s15w400h23.tint(look.dim),
            ),
            const SizedBox(height: DSpace.s32),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: DSpace.s20,
                vertical: DSpace.s6,
              ),
              decoration: const BoxDecoration(
                color: DColors.cFFFFFFFF,
                borderRadius: BorderRadius.all(Radius.circular(DRadius.r20)),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < data.settings.length; i++)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: DSpace.s14),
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
                          Expanded(
                            child: CssText(
                              data.settings[i].$1,
                              style: DText.s15w400,
                            ),
                          ),
                          CssText(
                            data.settings[i].$2,
                            style: DText.s15w400.tint(look.dim),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: DSpace.s14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: DSpace.s4),
              child: CssText(
                f ? 'あとから、マイページで変えられるよ' : 'あとからマイページで変更できます',
                style: DText.s13w400.tint(f ? look.dim : look.faint),
              ),
            ),
            const Spacer(),
            OnbPill('ホームへ', onTap: onHome),
          ],
        ),
      ),
    );
  }
}
