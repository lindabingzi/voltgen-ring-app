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
    required this.kcal,
    this.auto = false,
  });
  final SportKind kind;
  final String title, when;
  final int kcal;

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
  });
  final String date;
  final int walkMinutes, sportCount;
  final List<RecentSport> recent;
}

class SportView extends StatelessWidget {
  const SportView({super.key, required this.data, this.onTab, this.onOpen});
  final SportData data;
  final ValueChanged<VTab>? onTab;

  /// Called with the design screen to open (IwIntro, RelaxStart, SportList,
  /// IwSummary, SportRecDone).
  final ValueChanged<String>? onOpen;

  @override
  Widget build(BuildContext context) {
    void open(String s) => onOpen?.call(s);
    const gap = SizedBox(height: 12);
    return MvText(
      child: ColoredBox(
        color: DColors.cFFF5F5F7,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 62, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                      child: Semantics(
                        header: true,
                        child: Text(
                          data.date,
                          maxLines: 1,
                          style: mvEm(
                            DText.s15w700h26,
                            0.01,
                          ).tint(DColors.cFF0A0A0C),
                        ),
                      ),
                    ),
                    gap,
                    _FeatureCard(
                      caption: 'おすすめ ・ ${data.walkMinutes} 分',
                      title: 'メリハリウォーク',
                      art: const _WalkArt(),
                      onTap: () => open('IwIntro'),
                    ),
                    gap,
                    _FeatureCard(
                      caption: '1・3・5 分',
                      title: 'リラックスの時間',
                      art: SvgPicture.string(
                        MvIcons.relaxArt,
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
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
                      child: Text(
                        '最近の運動',
                        style: DText.s17w700h22.tint(DColors.cFF0A0A0C),
                      ),
                    ),
                    gap,
                    _RecentList(
                      rows: data.recent,
                      onTap: (r) => open(
                        r.kind == SportKind.interval
                            ? 'IwSummary'
                            : 'SportRecDone',
                      ),
                    ),
                    gap,
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 2, 18, 0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 1),
                            child: MvIcon(
                              MvIcons.info,
                              size: 16,
                              color: DColors.cFFA1A1A6,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '消費カロリーは推定値です。',
                              style: DText.s12w400h18.tint(DColors.cFF6E6E73),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            VTabBar(current: VTab.move, onTap: onTab ?? (_) {}),
          ],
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
  Widget build(BuildContext context) => MvTap(
    onTap: onTap,
    child: Container(
      constraints: const BoxConstraints(minHeight: 92),
      padding: const EdgeInsets.fromLTRB(20, 0, 16, 0),
      decoration: BoxDecoration(
        gradient: mvDarkGradient,
        borderRadius: BorderRadius.circular(DRadius.r24),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(caption, style: DText.s13w600h18.tint(DColors.cFFA1A1A6)),
                const SizedBox(height: 4),
                Text(title, style: DText.s20w700h28.tint(DColors.cFFFFFFFF)),
              ],
            ),
          ),
          const SizedBox(width: 14),
          ExcludeSemantics(
            child: SizedBox(width: 64, height: 44, child: Center(child: art)),
          ),
          const SizedBox(width: 14),
          const VIconView(VIcon.chevron, size: 16, color: DColors.cFF8E8E93),
        ],
      ),
    ),
  );
}

/// Green fast / white slow bars of the メリハリウォーク card.
class _WalkArt extends StatelessWidget {
  const _WalkArt();

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 28,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < 8; i++) ...[
          if (i > 0) const SizedBox(width: 3),
          Container(
            width: 5,
            height: i.isEven ? 28 : 12,
            decoration: BoxDecoration(
              color: i.isEven ? DColors.cFF198046 : DColors.cFFFFFFFF,
              borderRadius: BorderRadius.circular(DRadius.r2_5),
            ),
          ),
        ],
      ],
    ),
  );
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
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(DRadius.r20),
    child: ColoredBox(
      color: DColors.cFFFFFFFF,
      child: Column(
        children: [
          for (final (i, r) in rows.indexed)
            MvTap(
              onTap: () => onTap(r),
              child: Padding(
                padding: const EdgeInsets.only(left: 16),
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
                    const SizedBox(width: 12),
                    Expanded(
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 66),
                        padding: const EdgeInsets.only(right: 14),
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
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text.rich(
                                    TextSpan(
                                      text: r.title,
                                      children: [
                                        if (r.auto) ...[
                                          const WidgetSpan(
                                            child: SizedBox(width: 6),
                                          ),
                                          TextSpan(
                                            text: '自動',
                                            style: DText.s12w500h22.tint(
                                              DColors.cFFA1A1A6,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: DText.s16w600h22.tint(
                                      DColors.cFF0A0A0C,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    r.when,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: DText.s13w400h18.tint(
                                      DColors.cFF6E6E73,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 84,
                              child: Text(
                                '約 ${r.kcal} kcal',
                                textAlign: TextAlign.right,
                                maxLines: 1,
                                softWrap: false,
                                overflow: TextOverflow.visible,
                                style: mvNum(DText.s15w400)
                                    .tint(DColors.cFF6E6E73),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const VIconView(
                              VIcon.chevron,
                              size: 16,
                              color: DColors.cFFC7C7CC,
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
  });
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

  Widget _chips(List<String> names, Color bg) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final n in names)
        MvTap(
          onTap: () => widget.onPick?.call(n),
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(DRadius.r20),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  n,
                  maxLines: 1,
                  style: DText.s14w400.tint(DColors.cFF0A0A0C),
                ),
              ],
            ),
          ),
        ),
    ],
  );

  Widget _label(String text, [String? trailing]) => Padding(
    padding: const EdgeInsets.fromLTRB(6, 10, 6, 0),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(
          child: Text(text, style: DText.s13w600h18.tint(DColors.cFF6E6E73)),
        ),
        if (trailing != null)
          Text(trailing, style: mvNum(DText.s12w400).tint(DColors.cFF6E6E73)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    const gap = SizedBox(height: 12);
    return MvText(
      child: ColoredBox(
        color: DColors.cFFF5F5F7,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 56, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MvNavBar(title: '運動を選ぶ', onBack: widget.onBack),
              const SizedBox(height: 6),
              gap,
              MvTap(
                onTap: widget.onSearch,
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: DColors.cFFFFFFFF,
                    borderRadius: BorderRadius.circular(DRadius.r14),
                  ),
                  child: Row(
                    children: [
                      const MvIcon(
                        MvIcons.search,
                        size: 18,
                        color: DColors.cFF6E6E73,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '種目を探す',
                        style: DText.s15w400.tint(DColors.cFF6E6E73),
                      ),
                    ],
                  ),
                ),
              ),
              gap,
              _label('よく使う'),
              gap,
              _chips(d.frequent, DColors.cFFFFFFFF),
              gap,
              _label('すべての種目', '${d.total}'),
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
                              margin: const EdgeInsets.only(left: 18),
                              constraints: const BoxConstraints(minHeight: 54),
                              padding: const EdgeInsets.fromLTRB(0, 12, 16, 12),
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
                                      c.name,
                                      style:
                                          (_open == i
                                                  ? DText.s16w600h22
                                                  : DText.s16w400h22)
                                              .tint(DColors.cFF0A0A0C),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${c.count}',
                                    style: mvNum(DText.s15w400)
                                        .tint(DColors.cFF6E6E73),
                                  ),
                                  const SizedBox(width: 8),
                                  MvIcon(
                                    _open == i
                                        ? MvIcons.chevronUp
                                        : MvIcons.chevronDown,
                                    size: 16,
                                    color: DColors.cFFC7C7CC,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (_open == i)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(18, 2, 16, 16),
                            child: _chips(c.sports, DColors.cFFF5F5F7),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
              gap,
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 2, 18, 0),
                child: Text(
                  '種目をタップすると、記録が始まります。',
                  style: DText.s12w400h18.tint(DColors.cFF6E6E73),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
