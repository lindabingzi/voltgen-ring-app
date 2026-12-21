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
    required this.done,
    required this.title,
    required this.lead,
    required this.middle,
    required this.bottom,
  });
  final int done;
  final String title, lead;
  final Widget middle;
  final List<Widget> bottom;

  @override
  Widget build(BuildContext context) => OnbPage(
    color: DColors.cFFF5F5F7,
    padding: const EdgeInsets.fromLTRB(24, 62, 24, 30),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OnbProgress(done: done),
        const SizedBox(height: DSpace.s28),
        OnbStepTitle(step: '$done / 6', title: title, lead: lead),
        Expanded(child: Center(child: middle)),
        ...bottom,
      ],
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

Widget _hint(String text) => Padding(
  padding: const EdgeInsets.only(bottom: DSpace.s10),
  child: Text(
    text,
    textAlign: TextAlign.center,
    style: DText.s13w400h19.tint(DColors.cFFA1A1A6),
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
                Expanded(child: Text(label, style: DText.s17w600)),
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
          Text(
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

/// 2 / 6 Bluetooth をオンにする (design: Onb2).
class OnbBluetoothView extends StatelessWidget {
  const OnbBluetoothView({super.key, this.onAllow, this.onLater});
  final VoidCallback? onAllow, onLater;

  @override
  Widget build(BuildContext context) => _Step(
    done: 2,
    title: 'Bluetooth を\nオンにする',
    lead: 'リングとの接続だけに使います。位置情報や連絡先は使いません。',
    middle: _disc(176, OnbSvg.view(OnbSvg.bluetooth, 64, DColors.cFF0A0A0C)),
    bottom: [
      OnbPill('許可する', onTap: onAllow),
      const SizedBox(height: DSpace.s6),
      OnbTextLink('あとで', onTap: onLater),
    ],
  );
}

// ---------------------------------------------------------------------------

/// 3 / 6 リングを探しています (design: Onb3).
class OnbSearchView extends StatefulWidget {
  const OnbSearchView({super.key, this.animate = true, this.onShowFound});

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
        border: Border.all(color: DColors.cFF0A0A0C, width: 1.5),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => _Step(
    done: 3,
    title: 'リングを\n探しています',
    lead: '充電ケースから出して、スマホの近くに置いてください。',
    middle: SizedBox(
      width: 240,
      height: 240,
      child: Stack(
        alignment: Alignment.center,
        children: [
          _ring(0),
          _ring(0.5),
          _disc(120, OnbSvg.view(OnbSvg.ring(1.4), 52, DColors.cFF0A0A0C)),
        ],
      ),
    ),
    bottom: [
      _hint('見つからないときは、充電ケースに 3 秒戻してから出してください'),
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
    this.onConnect,
  });
  final List<FoundRing> rings;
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
    Widget card(int i) {
      final r = widget.rings[i];
      final on = i == _selected && r.inReach;
      Widget c = Container(
        padding: const EdgeInsets.symmetric(
          horizontal: DSpace.s18,
          vertical: DSpace.s16,
        ),
        decoration: BoxDecoration(
          color: DColors.cFFFFFFFF,
          borderRadius: const BorderRadius.all(Radius.circular(DRadius.r20)),
          border: on ? Border.all(color: DColors.cFF0A0A0C, width: 2) : null,
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: DColors.cFFF5F5F7,
                shape: BoxShape.circle,
              ),
              child: OnbSvg.view(OnbSvg.ring(1.6), 24, DColors.cFF0A0A0C),
            ),
            const SizedBox(width: DSpace.s14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r.serial,
                    style: DText.s17w600.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: DSpace.s2),
                  Text(r.detail, style: DText.s13w400.tint(DColors.cFF6E6E73)),
                ],
              ),
            ),
            if (on) ...[
              const SizedBox(width: DSpace.s14),
              Container(
                height: 34,
                padding: const EdgeInsets.symmetric(horizontal: DSpace.s16),
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: DColors.cFF0A0A0C,
                  borderRadius: BorderRadius.all(Radius.circular(DRadius.r17)),
                ),
                child: Text('接続', style: DText.s14w600.tint(DColors.cFFFFFFFF)),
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
      done: 4,
      title: 'リングを選ぶ',
      lead: 'リングの内側に刻印された 4 桁と同じものを選んでください。',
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

/// 5 / 6 リングに名前をつける (design: OnbName).
class OnbNameView extends StatefulWidget {
  const OnbNameView({
    super.key,
    this.initial = '',
    this.autofocus = false,
    this.onSubmit,
    this.onLater,
  });
  final String initial;
  final bool autofocus;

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

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final name = _c.text.trim();
    return _Step(
      done: 5,
      title: 'リングに\n名前をつける',
      lead: 'これから毎日、いちばん近くであなたを見守ります。呼びやすい名前をつけてください。',
      middle: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _disc(96, OnbSvg.view(OnbSvg.ring(1.4), 44, DColors.cFF0A0A0C)),
          const SizedBox(height: DSpace.s24),
          Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: DSpace.s18),
            decoration: BoxDecoration(
              color: DColors.cFFFFFFFF,
              borderRadius: const BorderRadius.all(
                Radius.circular(DRadius.r16),
              ),
              border: Border.all(color: DColors.cFF0A0A0C, width: 2),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    label: 'リングの名前',
                    child: TextField(
                      controller: _c,
                      autofocus: widget.autofocus,
                      onChanged: (_) => setState(() {}),
                      inputFormatters: [
                        LengthLimitingTextInputFormatter(onbNameMax),
                      ],
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) {
                        if (name.isNotEmpty) widget.onSubmit?.call(name);
                      },
                      cursorColor: DColors.cFF0A0A0C,
                      cursorWidth: 2,
                      cursorHeight: 22,
                      style: DText.s20w600.tint(DColors.cFF0A0A0C),
                      decoration: const InputDecoration.collapsed(
                        hintText: null,
                      ),
                    ),
                  ),
                ),
                Text(
                  '${_c.text.characters.length} / $onbNameMax',
                  style: DText.s13w400
                      .tint(DColors.cFFA1A1A6)
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottom: [
        _hint('「あとで」を選ぶと、「VOLTGEN スマートリング」とお呼びします。名前はいつでも変更できます。'),
        const SizedBox(height: DSpace.s6),
        OnbPill(
          'この名前にする',
          enabled: name.isNotEmpty,
          onTap: () => widget.onSubmit?.call(name),
        ),
        const SizedBox(height: DSpace.s6),
        OnbTextLink('あとで', onTap: widget.onLater),
      ],
    );
  }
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
    this.onKeep,
    this.onRename,
    this.onLater,
  });
  final RingNameData data;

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
    return OnbPage(
      color: DColors.cFFF5F5F7,
      padding: const EdgeInsets.fromLTRB(24, 62, 24, 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const OnbProgress(done: 5),
          const SizedBox(height: DSpace.s28),
          OnbStepTitle(
            step: '5 / 6',
            stepColor: DColors.cFF6E6E73,
            title: has ? 'このリングの名前は\n「$name」です' : 'このリングには、\nまだ名前がありません',
            lead: has
                ? '前に使っていたときの名前が残っています。'
                : '名前をつけると、アプリの中でその名前で呼びます。つけないときは「$onbDefaultRingName」と呼びます。',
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
                      Container(
                        width: 56,
                        height: 56,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: DColors.cFFF5F5F7,
                          shape: BoxShape.circle,
                        ),
                        child: OnbSvg.view(
                          OnbSvg.ring(1.5),
                          30,
                          DColors.cFF0A0A0C,
                        ),
                      ),
                      const SizedBox(width: DSpace.s16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name ?? onbDefaultRingName,
                              style: DText.s20w700h26,
                            ),
                            const SizedBox(height: DSpace.s4),
                            Text(
                              'シリアル ${data.serial}',
                              style: DText.s13w400h18
                                  .tint(DColors.cFF6E6E73)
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
                Text(
                  has ? '名前を変えますか？' : '名前をつけますか？',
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
    this.onStart,
    this.onSkip,
    this.onNext,
    this.onPrivacy,
  });
  final String ringName;

  /// Null until saving has started.
  final OnbSyncData? sync;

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

  @override
  Widget build(BuildContext context) {
    final sync = widget.sync;
    return OnbPage(
      color: DColors.cFFF5F5F7,
      padding: const EdgeInsets.fromLTRB(24, 62, 24, 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const OnbProgress(done: 6),
          const SizedBox(height: DSpace.s28),
          OnbStepTitle(
            step: '6 / 6',
            title: sync == null ? '健康データの\n保存と分析' : '記録を\n同期しています',
            lead: sync == null
                ? '${widget.ringName}の記録を保存して分析するには、あなたの同意が必要です。'
                : 'アプリを閉じても、次に開いたときに続きから保存します。',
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
            Expanded(child: Center(child: _syncing(sync))),
            OnbPill('次へ', tone: OnbPillTone.white, onTap: widget.onNext),
          ],
        ],
      ),
    );
  }

  Widget _consent() {
    Widget row(String label, String value, {bool first = false}) => Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: DSpace.s12),
      decoration: first
          ? null
          : const BoxDecoration(
              border: Border(
                top: BorderSide(color: DColors.cFFE8E8ED, width: 0.5),
              ),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: DText.s12w600h17.tint(DColors.cFF6E6E73)),
          const SizedBox(height: DSpace.s2),
          Text(value, style: DText.s15w400h22),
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
                row('保存する項目', '心拍・血中酸素・HRV・睡眠・歩数', first: true),
                row('利用目的', '毎朝のひとこと、運動の目安づくり'),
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
                child: Text(
                  'プライバシーポリシーを詳しく見る',
                  style: DText.s13w400h19
                      .tint(DColors.cFF6E6E73)
                      .copyWith(
                        decoration: TextDecoration.underline,
                        decorationColor: DColors.cFF6E6E73,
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
                    _Checkbox(on: _agreed),
                    const SizedBox(width: DSpace.s10),
                    const Expanded(
                      child: Text('健康データの保存と分析に同意する', style: DText.s15w600h22),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: DSpace.s12),
          Padding(
            padding: pad,
            child: Text(
              '医師の診断に代わるものではありません。同意は設定からいつでも取り消せます。同意しない場合、記録はこのスマホにだけ残ります。',
              style: DText.s12w400h18.tint(DColors.cFF6E6E73),
            ),
          ),
        ],
      ),
    );
  }

  Widget _syncing(OnbSyncData s) {
    Widget item(bool done, String text) => Padding(
      padding: const EdgeInsets.only(top: DSpace.s14),
      child: Row(
        children: [
          SizedBox(
            width: 22,
            height: 22,
            child: done
                ? const OnbCheckDisc(size: 22, icon: 14)
                : const Center(
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: DColors.cFF0A0A0C,
                      ),
                    ),
                  ),
          ),
          const SizedBox(width: DSpace.s12),
          Expanded(
            child: Text(
              text,
              style: DText.s15w400.tint(
                done ? DColors.cFF0A0A0C : DColors.cFF6E6E73,
              ),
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
            painter: _RingProgress(s.percent / 100),
            child: Center(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: '${s.percent}'),
                    WidgetSpan(
                      alignment: PlaceholderAlignment.baseline,
                      baseline: TextBaseline.alphabetic,
                      child: Padding(
                        padding: const EdgeInsets.only(left: DSpace.s4),
                        child: Text(
                          '%',
                          style: DText.s15w500.tint(DColors.cFF6E6E73),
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
        item(s.connected, '${widget.ringName}とつながりました'),
        item(s.clockSet, '時刻を合わせました'),
        item(false, '${s.days} 日分の記録を保存中'),
      ],
    );
  }
}

class _Checkbox extends StatelessWidget {
  const _Checkbox({required this.on});
  final bool on;

  @override
  Widget build(BuildContext context) => Container(
    width: 22,
    height: 22,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: on ? DColors.cFF0A0A0C : DColors.cFFFFFFFF,
      borderRadius: const BorderRadius.all(Radius.circular(DRadius.r3)),
      border: on ? null : Border.all(color: DColors.cFF6E6E73),
    ),
    child: on ? OnbSvg.view(OnbSvg.check(2.6), 16, DColors.cFFFFFFFF) : null,
  );
}

class _RingProgress extends CustomPainter {
  const _RingProgress(this.value);
  final double value;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 3;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..color = DColors.cFFE4E4EA;
    canvas.drawCircle(c, r, p);
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      -math.pi / 2,
      2 * math.pi * value,
      false,
      p
        ..color = DColors.cFF0A0A0C
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_RingProgress old) => old.value != value;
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
  const OnbDoneView({super.key, required this.data, this.onHome});
  final OnbDoneData data;
  final VoidCallback? onHome;

  @override
  Widget build(BuildContext context) {
    final n = data.ringName;
    return OnbPage(
      color: DColors.cFFF5F5F7,
      padding: const EdgeInsets.fromLTRB(24, 62, 24, 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: DSpace.s40),
          const Align(alignment: Alignment.centerLeft, child: OnbCheckDisc()),
          const SizedBox(height: DSpace.s26),
          Text('$nの準備が\nできました', style: DText.s28w700h36),
          const SizedBox(height: DSpace.s14),
          Text(
            '今夜は$nをつけたまま眠ってください。\n明日の朝、今夜の眠りをお伝えします。',
            style: DText.s15w400h23.tint(DColors.cFF6E6E73),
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
                        : const BoxDecoration(
                            border: Border(
                              top: BorderSide(
                                color: DColors.cFFE8E8ED,
                                width: 0.5,
                              ),
                            ),
                          ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            data.settings[i].$1,
                            style: DText.s15w400,
                          ),
                        ),
                        Text(
                          data.settings[i].$2,
                          style: DText.s15w400.tint(DColors.cFF6E6E73),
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
            child: Text(
              'あとからマイページで変更できます',
              style: DText.s13w400.tint(DColors.cFFA1A1A6),
            ),
          ),
          const Spacer(),
          OnbPill('ホームへ', onTap: onHome),
        ],
      ),
    );
  }
}
