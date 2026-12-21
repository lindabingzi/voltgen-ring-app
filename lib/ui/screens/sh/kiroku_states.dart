import 'package:material_ui/material_ui.dart';

import '../../widgets/sh_common.dart';
import '../../widgets/sh_night_flow.dart';
import '../../widgets/sh_sleep.dart';
import '../../widgets/sleep_cards.dart';
import '../../widgets/tab_bar.dart';
import '../sleep_day.dart';

/// Sleep tab frame: title with arrows, 日 / 週 / 月, cards, tab bar.
class _SleepFrame extends StatelessWidget {
  const _SleepFrame({
    required this.title,
    required this.period,
    required this.children,
    this.bottom = 16,
    this.onPrev,
    this.onNext,
    this.onOpen,
    this.onTab,
    this.female = false,
  });
  final String title;
  final bool female;
  final int period;
  final List<Widget> children;
  final double bottom;
  final VoidCallback? onPrev, onNext;
  final ValueChanged<String>? onOpen;
  final ValueChanged<VTab>? onTab;

  @override
  Widget build(BuildContext context) => ShPage(
    female: female,
    child: Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(16, 62, 16, bottom),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                NightHeader(title: title, onPrev: onPrev, onNext: onNext),
                const SizedBox(height: 12),
                PeriodSwitch(
                  current: period,
                  onChanged: (i) {
                    if (i == period) return;
                    onOpen?.call(
                      const ['Kiroku', 'KirokuWeek', 'KirokuMonth'][i],
                    );
                  },
                ),
                for (final c in children) ...[const SizedBox(height: 12), c],
              ],
            ),
          ),
        ),
        VTabBar(current: VTab.sleep, female: female, onTap: onTab ?? (_) {}),
      ],
    ),
  );
}

/// A week of nights (design: KirokuWeek).
class SleepWeekData {
  const SleepWeekData({
    required this.title,
    required this.nightsSlept,
    required this.avgMinutes,
    required this.avgScore,
    required this.line,
    required this.nights,
    required this.spread,
    required this.bedWake,
    required this.bedLine,
    required this.compare,
  });
  final String title, line, spread, bedLine;
  final int nightsSlept;

  /// Null when no night of the week was recorded (shown as —).
  final int? avgMinutes, avgScore;
  final List<WeekNight> nights;
  final List<BedWake?> bedWake;
  final List<CompareRow> compare;
}

class SleepWeekView extends StatelessWidget {
  const SleepWeekView({
    super.key,
    this.female = false,
    required this.data,
    this.onTab,
    this.onOpen,
    this.onPrev,
    this.onNext,
  });
  final SleepWeekData data;
  final ValueChanged<VTab>? onTab;

  /// The female version (design: F*).
  final bool female;

  /// Called with the design screen to go to (Kiroku, KirokuMonth, KirokuLow).
  final ValueChanged<String>? onOpen;
  final VoidCallback? onPrev, onNext;

  @override
  Widget build(BuildContext context) => _SleepFrame(
    title: data.title,
    period: 1,
    bottom: 24,
    onPrev: onPrev,
    onNext: onNext,
    onOpen: onOpen,
    onTab: onTab,
    female: female,
    children: [
      ShPeriodHero(
        label: '今週の平均（${data.nightsSlept} 日）',
        number: [
          if (data.avgMinutes case final m?) ...[
            '${m ~/ 60}',
            '時間',
            (m % 60).toString().padLeft(2, '0'),
          ] else ...[
            '—',
            '時間',
            '—',
          ],
          '分',
        ],
        pill: ('平均スコア', data.avgScore?.toString() ?? '—'),
        line: data.line,
      ),
      ShWeekBarsCard(nights: data.nights, onOpen: onOpen),
      ShBedWakeCard(
        spread: data.spread,
        nights: data.bedWake,
        line: data.bedLine,
      ),
      const SectionTitle('先週と比べて'),
      CompareList(rows: data.compare),
    ],
  );
}

/// A month of scores (design: KirokuMonth).
class SleepMonthData {
  const SleepMonthData({
    required this.title,
    required this.month,
    required this.avgScore,
    required this.line,
    required this.days,
    required this.watcher,
  });
  final String title, line, watcher;
  final int month;

  /// Null when no night of the month was recorded (shown as —).
  final int? avgScore;
  final List<MonthDay> days;
}

class SleepMonthView extends StatelessWidget {
  const SleepMonthView({
    super.key,
    this.female = false,
    required this.data,
    this.onTab,
    this.onOpen,
    this.onPrev,
    this.onNext,
  });
  final SleepMonthData data;
  final ValueChanged<VTab>? onTab;

  /// The female version (design: F*).
  final bool female;

  /// Called with the design screen to go to (Kiroku, KirokuWeek, KirokuNone,
  /// KirokuLow).
  final ValueChanged<String>? onOpen;
  final VoidCallback? onPrev, onNext;

  @override
  Widget build(BuildContext context) => _SleepFrame(
    title: data.title,
    period: 2,
    onPrev: onPrev,
    onNext: onNext,
    onOpen: onOpen,
    onTab: onTab,
    female: female,
    children: [
      ShPeriodHero(
        label: '今月の睡眠スコア（平均）',
        number: [data.avgScore?.toString() ?? '—', '点'],
        line: data.line,
      ),
      ShMonthCard(month: data.month, days: data.days, onOpen: onOpen),
      ShFootnote(
        female
            ? '${data.watcher}をつけずに眠った夜は「記録なし」になるよ。\n'
                  '平均には入らないから、気にしなくて大丈夫。'
            : '${data.watcher}をつけずに眠った夜は「記録なし」になります。\n平均には入りません。',
      ),
    ],
  );
}

/// A night with no record (design: KirokuNone).
class SleepNoneView extends StatelessWidget {
  const SleepNoneView({
    super.key,
    this.female = false,
    required this.title,
    this.watcher = 'ルナ',
    this.onTab,
    this.onOpen,
    this.onPrev,
    this.onNext,
  });
  final String title, watcher;
  final ValueChanged<VTab>? onTab;

  /// The female version (design: F*).
  final bool female;

  /// Called with the design screen to go to (KirokuWeek, KirokuMonth, Help).
  final ValueChanged<String>? onOpen;
  final VoidCallback? onPrev, onNext;

  @override
  Widget build(BuildContext context) => _SleepFrame(
    title: title,
    period: 0,
    onPrev: onPrev,
    onNext: onNext,
    onOpen: onOpen,
    onTab: onTab,
    female: female,
    children: [
      ShNoRecordCard(watcher: watcher),
      ShFootnote(female ? '記録のない夜は、今月の平均には入らないよ。' : '記録のない夜は、今月の平均には入りません。'),
      ShList(
        rows: [
          ShRow(
            icon: ShIcons.info,
            title: 'つけていたのに記録がないとき',
            onTap: () => onOpen?.call('Help'),
          ),
        ],
      ),
    ],
  );
}

/// A short night with one suggestion for tonight (design: KirokuLow).
class SleepLowData {
  const SleepLowData({
    required this.night,
    required this.tipTitle,
    required this.tipLine,
    required this.remindAt,
    required this.ticks,
  });
  final NightData night;
  final String tipTitle, tipLine, remindAt;

  /// Hour marks on the night chart (minutes after midnight).
  final List<int> ticks;
}

class SleepLowView extends StatelessWidget {
  const SleepLowView({
    super.key,
    this.female = false,
    required this.data,
    this.onTab,
    this.onOpen,
    this.onPrev,
    this.onNext,
    this.onRemind,
  });
  final SleepLowData data;
  final ValueChanged<VTab>? onTab;

  /// The female version (design: F*).
  final bool female;

  /// Called with the design screen to go to (KirokuWeek, KirokuMonth,
  /// RelaxStart).
  final ValueChanged<String>? onOpen;
  final VoidCallback? onPrev, onNext;
  final ValueChanged<bool>? onRemind;

  String _clock(int m) {
    final t = m % 1440;
    return '${t ~/ 60}:${(t % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final n = data.night;
    return _SleepFrame(
      title: n.title,
      period: 0,
      bottom: 24,
      onPrev: onPrev,
      onNext: onNext,
      onOpen: onOpen,
      onTab: onTab,
      female: female,
      children: [
        NightHeroCard(
          range: '${_clock(n.bedMinute)} – ${_clock(n.bedMinute + n.total)}',
          hours: n.asleep ~/ 60,
          minutes: n.asleep % 60,
          score: n.score,
          shares: n.shares,
          line: n.line,
        ),
        ShTipCard(
          title: data.tipTitle,
          line: data.tipLine,
          remindAt: data.remindAt,
          onRemind: onRemind,
          onRelax: () => onOpen?.call('RelaxStart'),
        ),
        ShNightFlowCard(
          blocks: n.blocks,
          total: n.total,
          bedMinute: n.bedMinute,
          ticks: data.ticks,
        ),
        const SectionTitle('睡眠ステージ'),
        StageGrid(stats: n.stats),
        const SectionTitle('いつもと比べて'),
        CompareList(rows: n.compare),
      ],
    );
  }
}
