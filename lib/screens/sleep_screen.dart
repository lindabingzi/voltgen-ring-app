import 'package:material_ui/material_ui.dart';

import '../ring/models.dart';
import '../ring/ring_device.dart';
import '../theme/look.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import '../widgets/sleep_flow_card.dart';
import '../widgets/sub_page.dart';
import 'detail/all_data_screen.dart';
import 'home_screen.dart' show jpDate, hm;
import 'sleep_range_views.dart';

/// 睡眠 tab, day view. The title names the night that ended on [day]'s
/// 睡眠 tab. The day title names the night that ended on that morning,
/// so it shows the previous calendar day.
enum SleepRange { day, week, month }

class SleepScreen extends StatefulWidget {
  const SleepScreen({super.key, required this.ring, required this.day});
  final RingDevice ring;
  final DateTime day;

  @override
  State<SleepScreen> createState() => _SleepScreenState();
}

class _SleepScreenState extends State<SleepScreen> {
  SleepRange _range = SleepRange.day;

  @override
  Widget build(BuildContext context) {
    final day = widget.day;
    final eve = day.subtract(const Duration(days: 1));
    final from = DateTime(day.year, day.month, day.day - 6);
    final title = switch (_range) {
      SleepRange.day => '${jpDate(eve)} の夜',
      SleepRange.week =>
        '${from.month}月${from.day}日 – ${day.month}月${day.day}日',
      SleepRange.month => '${day.year}年${day.month}月',
    };
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          TabDate(title),
          _RangeSwitch(_range, (r) => setState(() => _range = r)),
          const SizedBox(height: 12),
          // A sync that ends while the tab is open is read in.
          SyncCount(
            ring: widget.ring,
            builder: (context, synced) => switch (_range) {
              SleepRange.day => _DayView(ring: widget.ring, day: day),
              SleepRange.week =>
                SleepWeekView(ring: widget.ring, today: day, synced: synced),
              SleepRange.month =>
                SleepMonthView(ring: widget.ring, today: day, synced: synced),
            },
          ),
          const SizedBox(height: 12),
          RowGroup([
            ListRow(
              key: const ValueKey('all-data'),
              icon: Icons.grid_view,
              label: 'すべてのデータ',
              trailing: const ValueChevron(null),
              onTap: () => pushSub(
                  context, AllDataScreen(ring: widget.ring, today: day)),
            ),
          ]),
        ],
      ),
    );
  }
}

class _RangeSwitch extends StatelessWidget {
  const _RangeSwitch(this.value, this.onChanged);
  final SleepRange value;
  final ValueChanged<SleepRange> onChanged;

  @override
  Widget build(BuildContext context) {
    const labels = {
      SleepRange.day: '日',
      SleepRange.week: '週',
      SleepRange.month: '月',
    };
    return Container(
      height: 36,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
          color: Tk.line, borderRadius: BorderRadius.circular(10)),
      child: Row(children: [
        for (final r in SleepRange.values)
          Expanded(
            child: Semantics(
              button: true,
              selected: r == value,
              child: GestureDetector(
                key: ValueKey('range-${r.name}'),
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(r),
                child: AnimatedContainer(
                  duration: Tk.tabFade,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: r == value ? Tk.card : Tk.card.withValues(alpha: 0),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(labels[r]!,
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight:
                              r == value ? FontWeight.w700 : FontWeight.w500,
                          color: r == value ? Tk.ink : Tk.grey1)),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

class _DayView extends StatelessWidget {
  const _DayView({required this.ring, required this.day});
  final RingDevice ring;
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DailySummary>(
      future: ring.summaryFor(day),
      builder: (context, snap) {
        final night = snap.data?.night;
        if (night == null) {
          if (snap.connectionState != ConnectionState.done) {
            return const SizedBox.shrink();
          }
          return const CardBox(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Text('この夜の記録はありません',
                    style:
                        TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              ),
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Hero(night),
            const SizedBox(height: 12),
            SleepFlowCard(night: night),
            const Padding(
              padding: EdgeInsets.fromLTRB(4, 24, 4, 10),
              child: Text('睡眠ステージ',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            ),
            _StageGrid(night),
          ],
        );
      },
    );
  }
}

Map<SleepStage, int> stageMinutes(SleepNight n) {
  final m = {for (final s in SleepStage.values) s: 0};
  for (final s in n.segments) {
    m[s.stage] = m[s.stage]! + s.minutes;
  }
  return m;
}

class _Hero extends StatelessWidget {
  const _Hero(this.night);
  final SleepNight night;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final m = night.asleepMinutes;
    final by = stageMinutes(night);
    final unit = TextStyle(fontSize: 17, fontWeight: FontWeight.w500, color: look.onHeroSub);
    const order = [
      SleepStage.deep,
      SleepStage.light,
      SleepStage.rem,
      SleepStage.awake,
    ];
    const colors = {
      SleepStage.deep: Tk.sleepDeep,
      SleepStage.light: Tk.sleepLight,
      SleepStage.rem: Tk.sleepRem,
      SleepStage.awake: Tk.grey2,
    };
    return Container(
      padding: EdgeInsets.fromLTRB(22, 22, 22, 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(look.heroRadius),
        gradient: look.hero,
        boxShadow: look.heroShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Text('睡眠時間',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: look.onHeroSub)),
            Spacer(),
            Text('${hm(night.bedtime)} – ${hm(night.wakeTime)}',
                style: TextStyle(fontSize: 13, color: look.onHeroSub)),
          ]),
          SizedBox(height: 8),
          Text.rich(TextSpan(
              style: TextStyle(
                  fontSize: 48,
                  height: 52 / 48,
                  fontWeight: FontWeight.w600,
                  color: look.onHero),
              children: [
                TextSpan(text: '${m ~/ 60}'),
                TextSpan(text: ' 時間 ', style: unit),
                TextSpan(text: '${m % 60}'),
                TextSpan(text: ' 分', style: unit),
              ])),
          SizedBox(height: 18),
          Semantics(
            label: '睡眠ステージの割合',
            child: Row(children: [
              for (final s in order)
                if (by[s]! > 0)
                  Expanded(
                    flex: by[s]!,
                    child: Container(
                      height: 5,
                      margin: EdgeInsets.only(right: 3),
                      decoration: BoxDecoration(
                        color: colors[s],
                        borderRadius: BorderRadius.circular(2.5),
                      ),
                    ),
                  ),
            ]),
          ),
        ],
      ),
    );
  }
}

class _StageGrid extends StatelessWidget {
  const _StageGrid(this.night);
  final SleepNight night;

  @override
  Widget build(BuildContext context) {
    final by = stageMinutes(night);
    final span = night.spanMinutes;
    const items = [
      (SleepStage.deep, '深い睡眠', Tk.hrv),
      (SleepStage.light, '浅い睡眠', Tk.sleepLight),
      (SleepStage.rem, 'レム睡眠', Tk.sleepRem),
      (SleepStage.awake, '覚醒', Tk.grey3),
    ];
    Widget tile((SleepStage, String, Color) it) {
      final m = by[it.$1]!;
      final pct = span == 0 ? 0 : (m * 100 / span).round();
      return Expanded(
        child: CardBox(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                          color: it.$3, shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(it.$2,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Tk.grey1)),
                  ),
                  const SizedBox(width: 4),
                  Text('$pct%',
                      style:
                          const TextStyle(fontSize: 12, color: Tk.grey2)),
                ]),
                const SizedBox(height: 10),
                Text(
                    m >= 60 ? '${m ~/ 60} 時間 ${m % 60} 分' : '$m 分',
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      );
    }

    return Column(children: [
      Row(children: [tile(items[0]), const SizedBox(width: 12), tile(items[1])]),
      const SizedBox(height: 12),
      Row(children: [tile(items[2]), const SizedBox(width: 12), tile(items[3])]),
    ]);
  }
}
