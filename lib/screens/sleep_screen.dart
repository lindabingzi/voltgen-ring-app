import 'package:material_ui/material_ui.dart';

import '../ring/models.dart';
import '../ring/ring_device.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import '../widgets/sleep_flow_card.dart';
import 'home_screen.dart' show jpDate, hm;

/// 睡眠 tab, day view. The title names the night that ended on [day]'s
/// morning, so it shows the previous calendar day.
class SleepScreen extends StatelessWidget {
  const SleepScreen({super.key, required this.ring, required this.day});
  final RingDevice ring;
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: FutureBuilder<DailySummary>(
        future: ring.summaryFor(day),
        builder: (context, snap) {
          final night = snap.data?.night;
          final eve = day.subtract(const Duration(days: 1));
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              TabDate('${jpDate(eve)} の夜'),
              if (night != null) ...[
                _Hero(night),
                const SizedBox(height: 12),
                SleepFlowCard(night: night),
                const Padding(
                  padding: EdgeInsets.fromLTRB(4, 24, 4, 10),
                  child: Text('睡眠ステージ',
                      style: TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w700)),
                ),
                _StageGrid(night),
              ] else if (snap.connectionState == ConnectionState.done)
                const CardBox(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: Text('この夜の記録はありません',
                          style: TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w700)),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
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
    final m = night.asleepMinutes;
    final by = stageMinutes(night);
    const unit =
        TextStyle(fontSize: 17, fontWeight: FontWeight.w500, color: Tk.grey3);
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
      SleepStage.awake: Color(0xFF48484A),
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Tk.rHero),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Tk.heroTop, Tk.ink],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Text('睡眠時間',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Tk.grey3)),
            const Spacer(),
            Text('${hm(night.bedtime)} – ${hm(night.wakeTime)}',
                style: const TextStyle(fontSize: 13, color: Tk.grey3)),
          ]),
          const SizedBox(height: 8),
          Text.rich(TextSpan(
              style: const TextStyle(
                  fontSize: 48,
                  height: 52 / 48,
                  fontWeight: FontWeight.w600,
                  color: Colors.white),
              children: [
                TextSpan(text: '${m ~/ 60}'),
                const TextSpan(text: ' 時間 ', style: unit),
                TextSpan(text: '${m % 60}'),
                const TextSpan(text: ' 分', style: unit),
              ])),
          const SizedBox(height: 18),
          Semantics(
            label: '睡眠ステージの割合',
            child: Row(children: [
              for (final s in order)
                if (by[s]! > 0)
                  Expanded(
                    flex: by[s]!,
                    child: Container(
                      height: 5,
                      margin: const EdgeInsets.only(right: 3),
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
                  Text(it.$2,
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Tk.grey1)),
                  const Spacer(),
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
