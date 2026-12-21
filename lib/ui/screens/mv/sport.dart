import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../../theme/design_tokens.g.dart';
import '../../icons.dart';
import '../../text.dart';
import '../../widgets/mv_parts.dart';
import '../../widgets/tab_bar.dart';

/// Kind of a recorded exercise; picks the icon in 最近の運動.
enum SportKind { interval, strength, walking, running }

/// One row of 最近の運動.
class RecentSport {
  const RecentSport({
    required this.kind,
    required this.title,
    required this.when,
    this.kcal,
    this.auto = false,
  });
  final SportKind kind;
  final String title, when;
  /// Null when not known (shown as —).
  final int? kcal;

  /// Recorded by the ring on its own (自動).
  final bool auto;
}

/// The 運動＆休憩 tab root (design: Sport).
class SportData {
  const SportData({
    required this.date,
    required this.walkMinutes,
    required this.sportCount,
    required this.recent,
    this.cycle,
  });
  final String date;
  final int walkMinutes, sportCount;
  final List<RecentSport> recent;

  /// Where she is in her cycle (female screens only).
  final SportCycle? cycle;
}

/// The cycle card of FSport: 生理のあと ・ 11 日目 and a line for today.
class SportCycle {
  const SportCycle({required this.label, required this.text});
  final String label, text;
}

class SportView extends StatelessWidget {
  const SportView({
    super.key,
    required this.data,
    this.onTab,
    this.onOpen,
    this.onRecent,
    this.female = false,
  });

  /// Female look (F* design screens).
  final bool female;
  final SportData data;

  /// A row of 最近の運動 was tapped; without it the row opens IwSummary
  /// or SportRecDone through [onOpen].
  final ValueChanged<RecentSport>? onRecent;
  final ValueChanged<VTab>? onTab;

  /// Called with the design screen to open (IwIntro, RelaxStart, SportList,
  /// IwSummary, SportRecDone, Cycle).
  final ValueChanged<String>? onOpen;

  @override
  Widget build(BuildContext context) {
    final k = MvLook.pick(female);
    void open(String s) => onOpen?.call(s);
    const gap = SizedBox(height: 12);
    return MvLookScope(
      look: k,
      child: MvText(
        child: ColoredBox(
          color: k.bg,
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(16, 62, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: EdgeInsets.fromLTRB(4, 0, 4, 8),
                        child: Semantics(
                          header: true,
                          child: CssText(
                            data.date,
                            maxLines: 1,
                            style: mvEm(DText.s15w700h26, 0.01).tint(k.ink),
                          ),
                        ),
                      ),
                      gap,
                      _FeatureCard(
                        caption: 'おすすめ ・ ${data.walkMinutes} 分',
                        title: 'メリハリウォーク',
                        art: _WalkArt(),
                        onTap: () => open('IwIntro'),
                      ),
                      gap,
                      _FeatureCard(
                        caption: '1・3・5 分',
                        title: 'リラックスの時間',
                        art: SvgPicture.string(
                          female ? MvIcons.relaxArtF : MvIcons.relaxArt,
                          width: 56,
                          height: 40,
                        ),
                        onTap: () => open('RelaxStart'),
                      ),
                      gap,
                      _FeatureCard(
                        caption: '${data.sportCount} 種目',
                        title: '運動を記録',
                        art: SvgPicture.string(
                          MvIcons.recordArt,
                          width: 46,
                          height: 30,
                        ),
                        onTap: () => open('SportList'),
                      ),
                      gap,
                      if (data.cycle case final c?) ...[
                        _CycleCard(cycle: c, onTap: () => open('Cycle')),
                        gap,
                      ],
                      Padding(
                        padding: EdgeInsets.fromLTRB(4, 12, 4, 0),
                        child: CssText(
                          '最近の運動',
                          style: DText.s17w700h22.tint(k.ink),
                        ),
                      ),
                      gap,
                      _RecentList(
                        rows: data.recent,
                        onTap: (r) => onRecent != null
                            ? onRecent!(r)
                            : open(
                          r.kind == SportKind.interval
                              ? 'IwSummary'
                              : 'SportRecDone',
                        ),
                      ),
                      gap,
                      Padding(
                        padding: EdgeInsets.fromLTRB(18, 2, 18, 0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: EdgeInsets.only(top: 1),
                              child: MvIcon(
                                MvIcons.info,
                                size: 16,
                                color: k.faint,
                              ),
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: CssText(
                                '消費カロリーは推定値です。',
                                style: DText.s12w400h18.tint(k.dim),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              VTabBar(
                current: VTab.move,
                onTap: onTab ?? (_) {},
                female: female,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.caption,
    required this.title,
    required this.art,
    this.onTap,
  });
  final String caption, title;
  final Widget art;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final k = MvLook.of(context);
    return MvTap(
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: 92),
        padding: EdgeInsets.fromLTRB(20, 0, 16, 0),
        decoration: BoxDecoration(
          gradient: k.darkGradient,
          borderRadius: BorderRadius.circular(DRadius.r24),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  CssText(caption, style: DText.s13w600h18.tint(k.cardCaption)),
                  SizedBox(height: 4),
                  CssText(
                    title,
                    style: DText.s20w700h28.tint(DColors.cFFFFFFFF),
                  ),
                ],
              ),
            ),
            SizedBox(width: 14),
            ExcludeSemantics(
              child: SizedBox(width: 64, height: 44, child: Center(child: art)),
            ),
            SizedBox(width: 14),
            VIconView(VIcon.chevron, size: 16, color: k.cardChevron),
          ],
        ),
      ),
    );
  }
}

class _CycleCard extends StatelessWidget {
  const _CycleCard({required this.cycle, this.onTap});
  final SportCycle cycle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final k = MvLook.of(context);
    return MvTap(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 14, 16, 14),
        decoration: BoxDecoration(
          color: DColors.cFFFFFFFF,
          borderRadius: BorderRadius.circular(DRadius.r24),
        ),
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
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CssText(
                    cycle.label,
                    style: DText.s12w600h16.tint(DFColors.cFFA63D55),
                  ),
                  const SizedBox(height: 2),
                  CssText(cycle.text, style: DText.s14w400h21.tint(k.ink)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            VIconView(VIcon.chevron, size: 16, color: k.chevron),
          ],
        ),
      ),
    );
  }
}

/// Green fast / white slow bars of the メリハリウォーク card.
class _WalkArt extends StatelessWidget {
  const _WalkArt();

  @override
  Widget build(BuildContext context) {
    final k = MvLook.of(context);
    // Centred at a half px; Chromium paints the bars on whole px.
    return CssSnap(
      child: SizedBox(
        height: 28,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < 8; i++) ...[
              if (i > 0) SizedBox(width: 3),
              Container(
                width: 5,
                height: i.isEven ? 28 : 12,
                decoration: BoxDecoration(
                  color: i.isEven ? k.artFast : k.artSlow,
                  borderRadius: BorderRadius.circular(DRadius.r2_5),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RecentList extends StatelessWidget {
  const _RecentList({required this.rows, required this.onTap});
  final List<RecentSport> rows;
  final ValueChanged<RecentSport> onTap;

  static String _icon(SportKind k) => switch (k) {
    SportKind.interval => MvIcons.interval,
    SportKind.strength => MvIcons.strength,
    SportKind.walking => MvIcons.walking,
    SportKind.running => MvIcons.running,
  };

  @override
  Widget build(BuildContext context) {
    final k = MvLook.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(DRadius.r20),
      child: ColoredBox(
        color: DColors.cFFFFFFFF,
        child: Column(
          children: [
            for (final (i, r) in rows.indexed)
              MvTap(
                onTap: () => onTap(r),
                child: Padding(
                  padding: EdgeInsets.only(left: 16),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: DColors.c1FF2662F,
                          borderRadius: BorderRadius.circular(DRadius.r18),
                        ),
                        child: MvIcon(
                          _icon(r.kind),
                          size: 20,
                          color: DColors.cFFF2662F,
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Container(
                          constraints: BoxConstraints(minHeight: 66),
                          padding: EdgeInsets.only(right: 14),
                          decoration: i == 0
                              ? null
                              : BoxDecoration(
                                  border: Border(
                                    top: BorderSide(
                                      color: k.line,
                                      width: cssThinBorder,
                                    ),
                                  ),
                                ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    CssText.rich(
                                      TextSpan(
                                        text: r.title,
                                        children: [
                                          if (r.auto) ...[
                                            WidgetSpan(
                                              child: SizedBox(width: 6),
                                            ),
                                            TextSpan(
                                              text: '自動',
                                              style: DText.s12w500h22.tint(
                                                k.faint,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: DText.s16w600h22.tint(k.ink),
                                    ),
                                    SizedBox(height: 2),
                                    CssText(
                                      r.when,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: DText.s13w400h18.tint(k.dim),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(width: 8),
                              SizedBox(
                                width: 84,
                                child: CssText(
                                  r.kcal == null ? '— kcal' : '約 ${r.kcal} kcal',
                                  textAlign: TextAlign.right,
                                  maxLines: 1,
                                  softWrap: false,
                                  overflow: TextOverflow.visible,
                                  style: mvNum(DText.s15w400).tint(k.dim),
                                ),
                              ),
                              SizedBox(width: 8),
                              VIconView(
                                VIcon.chevron,
                                size: 16,
                                color: k.chevron,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A category of すべての種目.
class SportCategory {
  const SportCategory(this.name, this.count, [this.sports = const []]);
  final String name;
  final int count;
  final List<String> sports;
}

/// Picking an exercise to record (design: SportList).
class SportListData {
  const SportListData({
    required this.frequent,
    required this.total,
    required this.categories,
  });
  final List<String> frequent;
  final int total;
  final List<SportCategory> categories;
}

class SportListView extends StatefulWidget {
  const SportListView({
    super.key,
    required this.data,
    this.onBack,
    this.onPick,
    this.onSearch,
    this.initiallyOpen = 0,
    this.female = false,
  });

  /// Female look (F* design screens).
  final bool female;
  final SportListData data;
  final VoidCallback? onBack;

  /// Called with the exercise tapped; recording starts (SportRec).
  final ValueChanged<String>? onPick;
  final VoidCallback? onSearch;

  /// Index of the open category, or null for all closed.
  final int? initiallyOpen;

  @override
  State<SportListView> createState() => _SportListViewState();
}

class _SportListViewState extends State<SportListView> {
  late int? _open = widget.initiallyOpen;

  Widget _chips(MvLook k, List<String> names, Color bg) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final n in names)
        MvTap(
          onTap: () => widget.onPick?.call(n),
          child: Container(
            height: 40,
            padding: EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(DRadius.r20),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                CssText(n, maxLines: 1, style: DText.s14w400.tint(k.ink)),
              ],
            ),
          ),
        ),
    ],
  );

  Widget _label(MvLook k, String text, [String? trailing]) => Padding(
    padding: EdgeInsets.fromLTRB(6, 10, 6, 0),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(child: CssText(text, style: DText.s13w600h18.tint(k.dim))),
        if (trailing != null)
          CssText(trailing, style: mvNum(DText.s12w400).tint(k.dim)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final k = MvLook.pick(widget.female);
    final d = widget.data;
    const gap = SizedBox(height: 12);
    return MvLookScope(
      look: k,
      child: MvText(
        child: ColoredBox(
          color: k.bg,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(16, 56, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MvNavBar(title: '運動を選ぶ', onBack: widget.onBack),
                SizedBox(height: 6),
                gap,
                MvTap(
                  onTap: widget.onSearch,
                  child: Container(
                    height: 44,
                    padding: EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: DColors.cFFFFFFFF,
                      borderRadius: BorderRadius.circular(DRadius.r14),
                    ),
                    child: Row(
                      children: [
                        MvIcon(MvIcons.search, size: 18, color: k.dim),
                        SizedBox(width: 8),
                        CssText('種目を探す', style: DText.s15w400.tint(k.dim)),
                      ],
                    ),
                  ),
                ),
                gap,
                _label(k, 'よく使う'),
                gap,
                _chips(k, d.frequent, DColors.cFFFFFFFF),
                gap,
                _label(k, 'すべての種目', '${d.total}'),
                gap,
                ClipRRect(
                  borderRadius: BorderRadius.circular(DRadius.r20),
                  child: ColoredBox(
                    color: DColors.cFFFFFFFF,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (i, c) in d.categories.indexed) ...[
                          Semantics(
                            button: true,
                            expanded: _open == i,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () =>
                                  setState(() => _open = _open == i ? null : i),
                              child: Container(
                                margin: EdgeInsets.only(left: 18),
                                constraints: BoxConstraints(minHeight: 54),
                                padding: EdgeInsets.fromLTRB(0, 12, 16, 12),
                                decoration: i == 0
                                    ? null
                                    : BoxDecoration(
                                        border: Border(
                                          top: BorderSide(
                                            color: k.line,
                                            width: cssThinBorder,
                                          ),
                                        ),
                                      ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: CssText(
                                        c.name,
                                        style:
                                            (_open == i
                                                    ? DText.s16w600h22
                                                    : DText.s16w400h22)
                                                .tint(k.ink),
                                      ),
                                    ),
                                    SizedBox(width: 8),
                                    CssText(
                                      '${c.count}',
                                      style: mvNum(DText.s15w400).tint(k.dim),
                                    ),
                                    SizedBox(width: 8),
                                    MvIcon(
                                      _open == i
                                          ? MvIcons.chevronUp
                                          : MvIcons.chevronDown,
                                      size: 16,
                                      color: k.chevron,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          if (_open == i)
                            Padding(
                              padding: EdgeInsets.fromLTRB(18, 2, 16, 16),
                              child: _chips(k, c.sports, k.bg),
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
                gap,
                Padding(
                  padding: EdgeInsets.fromLTRB(18, 2, 18, 0),
                  child: CssText(
                    k.say('種目をタップすると、記録が始まります。', '種目をタップすると、記録が始まるよ。'),
                    style: DText.s12w400h18.tint(k.dim),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
