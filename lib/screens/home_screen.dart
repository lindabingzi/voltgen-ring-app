import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../ring/cycle_store.dart';
import '../ring/models.dart';
import '../ring/ring_device.dart';
import '../sync_policy.dart';
import '../theme/look.dart';
import '../theme/tokens.dart';
import '../widgets/sleep_stage_chart.dart';
import '../widgets/sub_page.dart';
import 'detail/metric_detail_screen.dart';
import 'detail/metrics.dart';
import 'cycle_screen.dart';
import 'weekly_screen.dart';

String jpDate(DateTime d) {
  const w = ['月', '火', '水', '木', '金', '土', '日'];
  return '${d.month}月${d.day}日(${w[d.weekday - 1]})';
}

String hm(DateTime t) => '${t.hour}:${t.minute.toString().padLeft(2, '0')}';

class HomeScreen extends StatefulWidget {
  const HomeScreen(
      {super.key,
      required this.ring,
      required this.today,
      this.cycle,
      this.ringName});
  final RingDevice ring;
  final DateTime today;

  /// The name given at setup; the ring's own name when null.
  final String? ringName;

  /// Set for users who track their cycle; shows the cycle card.
  final CycleStore? cycle;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with WidgetsBindingObserver {
  late Future<DailySummary> _summary = widget.ring.summaryFor(widget.today);
  late final Stream<RingStatus> _status = widget.ring.status;
  late SyncPolicy _sync;
  RingLink? _lastLink;

  /// Counts finished syncs, so the weekly line is read again too.
  int _synced = 0;

  RingDevice get ring => widget.ring;
  DateTime get today => widget.today;
  CycleStore? get cycle => widget.cycle;

  @override
  void initState() {
    super.initState();
    _sync = SyncPolicy(widget.ring);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sync.dispose();
    super.dispose();
  }

  /// Back in the foreground: today's numbers are read from the ring
  /// again when they are old.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _sync.resumed();
  }

  @override
  void didUpdateWidget(HomeScreen old) {
    super.didUpdateWidget(old);
    if (old.ring != widget.ring) {
      _sync.dispose();
      _sync = SyncPolicy(widget.ring);
    }
    if (old.ring != widget.ring || old.today != widget.today) {
      _summary = widget.ring.summaryFor(widget.today);
    }
  }

  /// Reads the day again once a sync has finished.
  Future<DailySummary> _summaryAfter(RingLink? link) {
    if (link == RingLink.connected &&
        _lastLink != null &&
        _lastLink != RingLink.connected) {
      _summary = widget.ring.summaryFor(widget.today);
      _synced++;
    }
    _lastLink = link;
    return _summary;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: StreamBuilder<RingStatus>(
        stream: _status,
        builder: (context, st) => FutureBuilder<DailySummary>(
          future: _summaryAfter(st.data?.link),
          builder: (context, snap) {
            final status = st.data;
            final link = status?.link;
            final s = snap.data;
            final loaded = snap.connectionState == ConnectionState.done;
            // Only abnormal states are announced. A healthy link shows
            // nothing but the battery.
            final Widget top = switch (link) {
              RingLink.disconnected =>
                _OfflineCard(
                    name: widget.ringName ?? status?.name, onRetry: ring.sync),
              RingLink.syncing || RingLink.connecting => const _SyncingCard(),
              _ => s?.night != null
                  ? _SleepHero(s!.night!)
                  : loaded
                      ? const _NoNightHero()
                      : const SizedBox.shrink(),
            };
            // Pulling down asks the ring; the sync card shows the rest.
            return RefreshIndicator(
              color: Tk.ink,
              backgroundColor: Tk.card,
              onRefresh: () async => unawaited(_sync.refresh()),
              child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 0, 0, 12),
                  child: Row(
                    children: [
                      // Large text: the date shrinks before the row
                      // runs out of room.
                      Expanded(
                        child: Semantics(
                        container: true,
                        header: true,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(jpDate(today),
                                style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600)),
                          ),
                        ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (link == RingLink.disconnected)
                        const _OfflineChip()
                      else
                        // The ring reports its battery over a live link
                        // only; while it is being looked for, the last
                        // value is old.
                        _BatteryChip(link == RingLink.connecting
                            ? null
                            : status),
                    ],
                  ),
                ),
                top,
                const SizedBox(height: 12),
                if (cycle != null) ...[
                  CycleCard(store: cycle!, today: today),
                  const SizedBox(height: 12),
                ],
                Opacity(
                  opacity: link == RingLink.disconnected ? .45 : 1,
                  child: _StatsCard(
                      link == RingLink.syncing || link == RingLink.connecting
                          ? null
                          : s,
                      ring: ring,
                      today: today),
                ),
                if (link != RingLink.disconnected) ...[
                  const SizedBox(height: 12),
                  WeeklyRow(
                      key: ValueKey(_synced), ring: ring, today: today),
                ],
              ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _OfflineChip extends StatelessWidget {
  const _OfflineChip();

  // Its own node, read after the date.
  @override
  Widget build(BuildContext context) => Semantics(
        container: true,
        child: Container(
          constraints: const BoxConstraints(minHeight: 28),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
              color: Tk.heart.withValues(alpha: .08),
              borderRadius: BorderRadius.circular(14)),
          // The darker red reads at 4.6:1 on the tint (Tk.heart: 3.2).
          child: const Text('未接続',
              style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w600, color: Tk.alert)),
        ),
      );
}

class _OfflineCard extends StatelessWidget {
  const _OfflineCard({required this.name, required this.onRetry});
  final String? name;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
      decoration: BoxDecoration(
          color: Tk.card, borderRadius: BorderRadius.circular(Tk.rHero)),
      child: Column(children: [
        Text('${name ?? 'リング'}とつながっていません',
            style:
                const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
        const SizedBox(height: 16),
        Semantics(
          button: true,
          child: GestureDetector(
            onTap: onRetry,
            child: Container(
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  color: Tk.ink, borderRadius: BorderRadius.circular(24)),
              child: const Text('もう一度つなぐ',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white)),
            ),
          ),
        ),
      ]),
    );
  }
}

class _SyncingCard extends StatelessWidget {
  const _SyncingCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
      decoration: BoxDecoration(
          color: Tk.card, borderRadius: BorderRadius.circular(Tk.rHero)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('昨夜の記録を\n同期しています',
              style: TextStyle(
                  fontSize: 19, height: 27 / 19, fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: const LinearProgressIndicator(
              minHeight: 3,
              color: Tk.ink,
              backgroundColor: Tk.line,
            ),
          ),
        ],
      ),
    );
  }
}

class _NoNightHero extends StatelessWidget {
  const _NoNightHero();

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(24, 26, 24, 26),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(look.heroRadius),
        gradient: look.hero,
        boxShadow: look.heroShadow,
      ),
      child: Text('昨夜の記録は\nありません',
          style: TextStyle(
              fontSize: 22,
              height: 30 / 22,
              fontWeight: FontWeight.w700,
              color: look.onHero)),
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
    return Semantics(
      container: true,
      child: Container(
      constraints: const BoxConstraints(minHeight: 28),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      alignment: Alignment.center,
      decoration: BoxDecoration(
          color: Tk.card, borderRadius: BorderRadius.circular(14)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        CustomPaint(size: const Size(20, 10), painter: _BatteryPainter(b)),
        const SizedBox(width: 6),
        Text('$b%',
            semanticsLabel: 'バッテリー $b%',
            style: const TextStyle(
                fontSize: 13, fontWeight: FontWeight.w500, color: Tk.grey1)),
      ]),
      ),
    );
  }
}

class _BatteryPainter extends CustomPainter {
  _BatteryPainter(this.percent);
  final int percent;

  @override
  void paint(Canvas canvas, Size size) {
    final body = RRect.fromRectAndRadius(
        Rect.fromLTWH(.6, .6, size.width - 3.6, size.height - 1.2),
        const Radius.circular(2.6));
    canvas.drawRRect(
        body,
        Paint()
          ..color = Tk.grey1
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(size.width - 2, size.height / 2 - 1.6, 1.6, 3.2),
            const Radius.circular(.8)),
        Paint()..color = Tk.grey1);
    final w = (size.width - 6.6) * percent.clamp(0, 100) / 100;
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(2.1, 2.1, w, size.height - 4.2),
            const Radius.circular(1.2)),
        Paint()..color = percent <= 20 ? Tk.heart : Tk.grey1);
  }

  @override
  bool shouldRepaint(_BatteryPainter old) => old.percent != percent;
}

/// One sentence about the night. Compares against a 7-hour guide until
/// the personal baseline is available.
String nightSentence(int asleepMinutes) => asleepMinutes >= 420
    ? 'よく眠れた夜でした。'
    : asleepMinutes >= 360
        ? 'いつも通りの夜でした。'
        : '少し短めの夜でした。';

class _SleepHero extends StatelessWidget {
  const _SleepHero(this.night);
  final SleepNight night;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final m = night.asleepMinutes;
    final unit = TextStyle(
        fontSize: 19, fontWeight: FontWeight.w500, color: look.onHeroSub);
    final num = TextStyle(
        fontSize: 60, height: 64 / 60, fontWeight: FontWeight.w600,
        color: look.onHero);
    return Container(
      padding: EdgeInsets.fromLTRB(24, 26, 24, 22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(look.heroRadius),
        gradient: look.hero,
        boxShadow: look.heroShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('昨夜の眠り',
              style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w600, color: look.onHeroSub)),
          SizedBox(height: 12),
          Text.rich(TextSpan(style: num, children: [
            TextSpan(text: '${m ~/ 60}'),
            TextSpan(text: ' 時間 ', style: unit),
            TextSpan(text: '${m % 60}'),
            TextSpan(text: ' 分', style: unit),
          ])),
          SizedBox(height: 10),
          Text(nightSentence(m),
              style: TextStyle(
                  fontSize: 19,
                  height: 27 / 19,
                  fontWeight: FontWeight.w600,
                  color: look.onHero)),
          SizedBox(height: 26),
          SleepStageChart(night: night, height: 124),
          SizedBox(height: 10),
          // Said by the chart's label.
          ExcludeSemantics(
            child: Padding(
            padding: EdgeInsets.only(left: 42),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final t in [night.bedtime, night.wakeTime])
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(hm(t),
                          style: TextStyle(
                              fontSize: 12, color: look.onHeroSub)),
                    ),
                  ),
              ],
            ),
          ),
          ),
        ],
      ),
    );
  }
}

class _StatsCard extends StatelessWidget {
  const _StatsCard(this.s, {required this.ring, required this.today});
  final DailySummary? s;
  final RingDevice ring;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    String v(int? n) => n == null ? '—' : n.toString();
    final steps = s?.steps;
    final stepsText = steps == null
        ? '—'
        : steps.toString().replaceAllMapped(
            RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');
    // Large text: the three numbers stack, one per line, so each keeps
    // its size instead of shrinking to a third of the card.
    final stack = MediaQuery.textScalerOf(context).scale(10) > 13;
    final stats = [
      _Stat('安静時心拍数', v(s?.restingHeartRate), 'bpm', Tk.heart,
          expand: !stack,
          onTap: () => pushSub(
              context,
              MetricDetailScreen(
                  ring: ring, today: today, metric: Metric.rhr))),
      _Stat('HRV', v(s?.hrvMs), 'ms', Tk.hrv,
          expand: !stack,
          onTap: () => pushSub(
              context,
              MetricDetailScreen(
                  ring: ring, today: today, metric: Metric.hrv))),
      _Stat('歩数', stepsText, '歩', Tk.activity,
          expand: !stack,
          onTap: () => pushSub(
              context,
              MetricDetailScreen(
                  ring: ring, today: today, metric: Metric.steps))),
    ];
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 4),
      decoration: BoxDecoration(
          color: Tk.card, borderRadius: BorderRadius.circular(Tk.rCard)),
      child: stack
          ? Column(children: [
              for (var i = 0; i < stats.length; i++) ...[
                if (i > 0) const SizedBox(height: 14),
                stats[i],
              ],
            ])
          : Row(children: stats),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, this.unit, this.color,
      {this.onTap, this.expand = true});
  final String label, value, unit;
  final Color color;
  final VoidCallback? onTap;

  /// A third of the row; false when the stats stack.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final body = MergeSemantics(
        child: Semantics(
        button: true,
        child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        // Large text shrinks the number; the target stays 44 pt tall.
        child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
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
      ),
      ),
      ),
    );
    return expand ? Expanded(child: body) : body;
  }
}
