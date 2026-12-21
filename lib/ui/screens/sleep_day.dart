import 'package:material_ui/material_ui.dart';

import '../../theme/design_tokens.g.dart';
import '../icons.dart';
import '../widgets/sh_home.dart';
import '../widgets/sh_look.dart';
import '../widgets/sleep_cards.dart';
import '../widgets/tab_bar.dart';
import '../widgets/v_page.dart';

/// One night on the sleep tab (design: Kiroku).
class NightData {
  const NightData({
    required this.title,
    required this.bedMinute,
    required this.total,
    required this.score,
    required this.shares,
    required this.line,
    required this.blocks,
    required this.stats,
    required this.compare,
    this.nap,
    this.cycle,
    int? asleep,
  }) : asleep = asleep ?? total;

  /// 12月11日(金) の夜
  final String title;

  /// Bedtime in minutes after midnight, and the night's length in minutes.
  final int bedMinute, total;

  /// Minutes asleep (the night less time awake): the big number, the same
  /// as on ホーム.
  final int asleep;
  final int score;

  /// Percent in deep, light, REM and awake.
  final List<int> shares;
  final String line;
  final List<StageBlock> blocks;
  final List<StageStat> stats;
  final List<CompareRow> compare;
  final ({String when, String line, int minutes})? nap;

  /// 周期と眠り (female sleep page only): the phase and a line.
  final ({String phase, String line})? cycle;
}

class SleepDayView extends StatelessWidget {
  const SleepDayView({
    super.key,
    required this.data,
    this.onTab,
    this.onOpen,
    this.onPrev,
    this.onNext,
    this.female = false,
  });
  final NightData data;

  /// The female sleep page (design: FKiroku).
  final bool female;
  final ValueChanged<VTab>? onTab;

  /// Called with the design screen to go to (KirokuWeek, KirokuMonth, AllData).
  final ValueChanged<String>? onOpen;
  final VoidCallback? onPrev, onNext;

  String _clock(int m) {
    final t = m % 1440;
    return '${t ~/ 60}:${(t % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    void open(String s) => onOpen?.call(s);
    const gap = SizedBox(height: 12);
    final nap = data.nap;
    final cycle = female ? data.cycle : null;
    return ShLook(
      female: female,
      child: VPage(
        color: female ? DFColors.cFFFAF3EF : DColors.cFFF5F5F7,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 62, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    NightHeader(
                      title: data.title,
                      onPrev: onPrev,
                      onNext: onNext,
                    ),
                    gap,
                    PeriodSwitch(
                      current: 0,
                      onChanged: (i) {
                        if (i == 1) open('KirokuWeek');
                        if (i == 2) open('KirokuMonth');
                      },
                    ),
                    gap,
                    NightHeroCard(
                      range:
                          '${_clock(data.bedMinute)} – '
                          '${_clock(data.bedMinute + data.total)}',
                      hours: data.asleep ~/ 60,
                      minutes: data.asleep % 60,
                      score: data.score,
                      shares: data.shares,
                      line: data.line,
                    ),
                    gap,
                    NightFlowCard(
                      blocks: data.blocks,
                      total: data.total,
                      bedMinute: data.bedMinute,
                    ),
                    if (cycle != null) ...[
                      gap,
                      ShCycleNoteCard(
                        label: '周期と眠り',
                        phase: cycle.phase,
                        line: cycle.line,
                        onTap: () => open('Cycle'),
                      ),
                    ],
                    if (nap != null) ...[
                      gap,
                      NapCard(
                        when: nap.when,
                        line: nap.line,
                        minutes: nap.minutes,
                      ),
                    ],
                    gap,
                    const SectionTitle('睡眠ステージ'),
                    gap,
                    StageGrid(stats: data.stats),
                    gap,
                    const SectionTitle('いつもと比べて'),
                    gap,
                    CompareList(rows: data.compare),
                    gap,
                    const SizedBox(height: 6),
                    gap,
                    LinkRow(
                      icon: VIcon.sparkle,
                      title: 'すべてのデータ',
                      onTap: () => open('AllData'),
                    ),
                  ],
                ),
              ),
            ),
            VTabBar(
              current: VTab.sleep,
              female: female,
              onTap: onTab ?? (_) {},
            ),
          ],
        ),
      ),
    );
  }
}
