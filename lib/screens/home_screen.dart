import 'package:material_ui/material_ui.dart';

import '../ring/models.dart';
import '../ring/ring_device.dart';
import '../theme/tokens.dart';
import '../widgets/sleep_stage_chart.dart';

String jpDate(DateTime d) {
  const w = ['月', '火', '水', '木', '金', '土', '日'];
  return '${d.month}月${d.day}日(${w[d.weekday - 1]})';
}

String hm(DateTime t) => '${t.hour}:${t.minute.toString().padLeft(2, '0')}';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.ring, required this.today});
  final RingDevice ring;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: FutureBuilder<DailySummary>(
        future: ring.summaryFor(today),
        builder: (context, snap) {
          final s = snap.data;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 0, 12),
                child: Row(
                  children: [
                    Text(jpDate(today),
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w600)),
                    const Spacer(),
                    StreamBuilder<RingStatus>(
                      stream: ring.status,
                      builder: (_, st) => _BatteryChip(st.data),
                    ),
                  ],
                ),
              ),
              if (s?.night != null) _SleepHero(s!.night!),
              const SizedBox(height: 12),
              _StatsCard(s),
            ],
          );
        },
      ),
    );
  }
}

class _BatteryChip extends StatelessWidget {
  const _BatteryChip(this.status);
  final RingStatus? status;

  @override
  Widget build(BuildContext context) {
    final b = status?.batteryPercent;
    if (b == null) return const SizedBox(height: 28);
    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      alignment: Alignment.center,
      decoration: BoxDecoration(
          color: Tk.card, borderRadius: BorderRadius.circular(14)),
      child: Text('$b%',
          style: const TextStyle(
              fontSize: 13, fontWeight: FontWeight.w500, color: Tk.grey1)),
    );
  }
}

class _SleepHero extends StatelessWidget {
  const _SleepHero(this.night);
  final SleepNight night;

  @override
  Widget build(BuildContext context) {
    final m = night.asleepMinutes;
    const unit = TextStyle(
        fontSize: 19, fontWeight: FontWeight.w500, color: Tk.grey3);
    const num = TextStyle(
        fontSize: 60, height: 64 / 60, fontWeight: FontWeight.w600,
        color: Colors.white);
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 26, 24, 22),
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
          const Text('昨夜の眠り',
              style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w600, color: Tk.grey3)),
          const SizedBox(height: 12),
          Text.rich(TextSpan(style: num, children: [
            TextSpan(text: '${m ~/ 60}'),
            const TextSpan(text: ' 時間 ', style: unit),
            TextSpan(text: '${m % 60}'),
            const TextSpan(text: ' 分', style: unit),
          ])),
          const SizedBox(height: 24),
          SleepStageChart(night: night),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.only(left: 42),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final t in [night.bedtime, night.wakeTime])
                  Text(hm(t),
                      style: const TextStyle(fontSize: 12, color: Tk.grey3)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsCard extends StatelessWidget {
  const _StatsCard(this.s);
  final DailySummary? s;

  @override
  Widget build(BuildContext context) {
    String v(int? n) => n == null ? '—' : n.toString();
    final steps = s?.steps;
    final stepsText = steps == null
        ? '—'
        : steps.toString().replaceAllMapped(
            RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 4),
      decoration: BoxDecoration(
          color: Tk.card, borderRadius: BorderRadius.circular(Tk.rCard)),
      child: Row(
        children: [
          _Stat('安静時心拍数', v(s?.restingHeartRate), 'bpm', Tk.heart),
          _Stat('HRV', v(s?.hrvMs), 'ms', Tk.hrv),
          _Stat('歩数', stepsText, '歩', Tk.activity),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, this.unit, this.color);
  final String label, value, unit;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Container(
                  width: 6,
                  height: 6,
                  decoration:
                      BoxDecoration(color: color, shape: BoxShape.circle)),
              const SizedBox(width: 5),
              Flexible(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.clip,
                    softWrap: false,
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Tk.grey1)),
              ),
            ]),
            const SizedBox(height: 10),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text.rich(TextSpan(children: [
                TextSpan(
                    text: value,
                    style: const TextStyle(
                        fontSize: 27, fontWeight: FontWeight.w600)),
                TextSpan(
                    text: ' $unit',
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Tk.grey1)),
              ])),
            ),
          ],
        ),
      ),
    );
  }
}
