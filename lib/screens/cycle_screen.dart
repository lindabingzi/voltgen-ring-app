import 'package:material_ui/material_ui.dart';

import '../ring/cycle.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import '../widgets/nav.dart';

const _roseDeep = Color(0xFFA63D55);

/// The one coloured accent of the women's version lives here: rose, and
/// only on cycle-related items.
class CycleCard extends StatelessWidget {
  const CycleCard({super.key, required this.cycle, required this.today});
  final CycleInfo cycle;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final phase = cycle.phaseOn(today);
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: () => Navigator.of(context)
            .push(pushRoute<void>(CycleScreen(cycle: cycle, today: today))),
        child: CardBox(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 12, 16),
            child: Row(children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                    color: Tk.cycle, shape: BoxShape.circle),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${phase.label} ・ ${cycle.dayOn(today)} 日目',
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _roseDeep)),
                    const SizedBox(height: 4),
                    Text(phase.note, style: const TextStyle(fontSize: 15)),
                  ],
                ),
              ),
              const Chevron(),
            ]),
          ),
        ),
      ),
    );
  }
}

class CycleScreen extends StatelessWidget {
  const CycleScreen({super.key, required this.cycle, required this.today});
  final CycleInfo cycle;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final day = cycle.dayOn(today);
    final now = cycle.phaseOn(today);
    final next = cycle.nextStart(today);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            const Row(children: [
              BackCircle(),
              Expanded(
                child: Center(
                  child: Text('生理周期',
                      style: TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w700)),
                ),
              ),
              SizedBox(width: 36),
            ]),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
              decoration: BoxDecoration(
                color: Tk.cycle.withValues(alpha: .16),
                borderRadius: BorderRadius.circular(Tk.rHero),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(now.label,
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _roseDeep)),
                  const SizedBox(height: 6),
                  Text.rich(TextSpan(children: [
                    TextSpan(
                        text: '$day',
                        style: const TextStyle(
                            fontSize: 48,
                            height: 52 / 48,
                            fontWeight: FontWeight.w600)),
                    const TextSpan(
                        text: ' 日目',
                        style: TextStyle(fontSize: 17, color: Tk.grey1)),
                  ])),
                  const SizedBox(height: 16),
                  Row(children: [
                    for (final (p, a, b) in cycle.ranges)
                      Expanded(
                        flex: b - a + 1,
                        child: Container(
                          height: 5,
                          margin: const EdgeInsets.only(right: 3),
                          decoration: BoxDecoration(
                            color: p == now
                                ? Tk.cycle
                                : Tk.cycle.withValues(alpha: .28),
                            borderRadius: BorderRadius.circular(2.5),
                          ),
                        ),
                      ),
                  ]),
                  const SizedBox(height: 14),
                  Text(
                      '次の生理は ${next.month}月${next.day}日ごろ。'
                      'あと ${cycle.daysUntilNext(today)} 日です。',
                      style: const TextStyle(fontSize: 15)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            CardBox(
              child: Column(children: [
                for (final (p, a, b) in cycle.ranges)
                  Container(
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
                    decoration: BoxDecoration(
                      color: p == now ? Tk.cycle.withValues(alpha: .1) : null,
                      border: p == cycle.ranges.first.$1
                          ? null
                          : const Border(
                              top: BorderSide(color: Tk.line, width: .5)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Text(p.label,
                              style: const TextStyle(
                                  fontSize: 15, fontWeight: FontWeight.w700)),
                          const SizedBox(width: 8),
                          Text('$a〜$b 日目',
                              style: const TextStyle(
                                  fontSize: 12, color: Tk.grey1)),
                        ]),
                        const SizedBox(height: 4),
                        Text(p.note,
                            style: const TextStyle(
                                fontSize: 14, color: Tk.grey1)),
                      ],
                    ),
                  ),
              ]),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(18, 10, 18, 0),
              child: Text('日にちは目安です。',
                  style: TextStyle(fontSize: 12, color: Tk.grey1)),
            ),
          ],
        ),
      ),
    );
  }
}
