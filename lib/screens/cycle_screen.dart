import 'dart:async';
import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../device_auth.dart';
import '../privacy_cover.dart';
import '../ring/cycle.dart';
import '../ring/cycle_store.dart';
import '../theme/look.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import '../widgets/nav.dart';
import '../widgets/sub_page.dart';

/// The one coloured accent of the women's version lives here: rose, and
/// only on cycle-related items.
class CycleCard extends StatelessWidget {
  const CycleCard({super.key, required this.store, required this.today});
  final CycleStore store;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final cycle = store.hasData ? store.info : null;
        final phase = cycle?.phaseOn(today);
        return Semantics(
          button: true,
          child: GestureDetector(
            key: const ValueKey('cycle-card'),
            onTap: () => Navigator.of(context)
                .push(pushRoute<void>(CycleScreen(store: store, today: today))),
            child: CardBox(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 72),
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
                      child: cycle == null || phase == null
                          ? const Text('生理周期を記録する',
                              style: TextStyle(fontSize: 15))
                          // A locked page does not show on home either.
                          : store.hideOnHome || store.lock
                          ? const Text('リズム', style: TextStyle(fontSize: 15))
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                    '${phaseLabel(cycle, today)} ・ ${cycle.dayOn(today)} 日目',
                                    style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: Tk.cycleDeep)),
                                const SizedBox(height: 4),
                                Text(phaseLine(cycle, today),
                                    style: const TextStyle(fontSize: 15)),
                              ],
                            ),
                    ),
                    const Chevron(),
                  ]),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// One ring, one sentence, one calendar. Tapping a day records a real
/// period day; the estimate follows what was recorded.
class CycleScreen extends StatefulWidget {
  const CycleScreen({super.key, required this.store, required this.today});
  final CycleStore store;
  final DateTime today;

  @override
  State<CycleScreen> createState() => _CycleScreenState();
}

class _CycleScreenState extends State<CycleScreen>
    with WidgetsBindingObserver {
  late bool _open = !widget.store.lock;
  late DateTime _month = DateTime(widget.today.year, widget.today.month);

  /// The device has no passcode or biometrics, so nothing can lock.
  bool _noPasscode = false;

  CycleStore get store => widget.store;

  /// The page is a route of its own and is not rebuilt when the app's
  /// day changes, so it counts the days since it was opened itself.
  late DateTime _openedOn = clock.now();
  Timer? _midnight;

  DateTime get today {
    final t = widget.today;
    final n = CycleInfo.daysBetween(_openedOn, clock.now());
    return n <= 0 ? t : DateTime(t.year, t.month, t.day + n, t.hour, t.minute);
  }

  /// Wakes the page just after the next midnight.
  void _arm() {
    _midnight?.cancel();
    final now = clock.now();
    final next = DateTime(now.year, now.month, now.day + 1);
    _midnight = Timer(next.difference(now) + const Duration(seconds: 1), () {
      if (mounted) setState(_follow);
      _arm();
    });
  }

  /// Month of the day the page last showed as today.
  late DateTime _todayMonth =
      DateTime(widget.today.year, widget.today.month);

  /// A calendar on today's month moves on with today; a month she went
  /// to herself stays.
  void _follow() {
    final m = DateTime(today.year, today.month);
    if (m == _todayMonth) return;
    if (_month == _todayMonth) _month = m;
    _todayMonth = m;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _arm();
    store.addListener(_secure);
    _secure();
  }

  /// Keeps a private page out of the app switcher and screenshots.
  void _secure() => setSecureScreen(store.lock || store.hideOnHome);

  @override
  void didUpdateWidget(CycleScreen old) {
    super.didUpdateWidget(old);
    if (old.today != widget.today) _openedOn = clock.now();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _midnight?.cancel();
    store.removeListener(_secure);
    setSecureScreen(false);
    super.dispose();
  }

  /// Leaving the app closes the page again. Only `paused` counts: the
  /// unlock prompt makes the app inactive, and coming back from the
  /// passcode screen passes through hidden and inactive after the
  /// unlock has already succeeded.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && _open && store.lock) {
      setState(() => _open = false);
    }
    if (state == AppLifecycleState.resumed) {
      // The day may have changed while the app was away.
      setState(() {
        _arm();
        _follow();
      });
      if (_noPasscode) _recheck();
    }
  }

  /// Back from the device settings: a passcode may be there now.
  Future<void> _recheck() async {
    if (!await deviceAuthAvailable() || !mounted) return;
    setState(() => _noPasscode = false);
  }

  /// A prompt is up; a second tap must not ask again.
  bool _asking = false;

  /// Never opens on a plain tap: without a callback from the store the
  /// device prompt is asked directly. An error counts as refused.
  Future<void> _unlock() async {
    if (_asking) return;
    _asking = true;
    var ok = false;
    try {
      ok = await (store.authenticate?.call() ??
          deviceAuthenticate(reason: cycleUnlockReason));
    } catch (_) {
    } finally {
      _asking = false;
    }
    final none = !ok && !await deviceAuthAvailable();
    if (!mounted) return;
    setState(() {
      if (ok) _open = true;
      _noPasscode = none;
    });
  }

  /// The switch only turns on when the device can really lock.
  Future<void> _setLock(bool v) async {
    final none = v && !await deviceAuthAvailable();
    if (!mounted) return;
    if (_noPasscode != none) setState(() => _noPasscode = none);
    if (!none) store.lock = v;
  }

  @override
  Widget build(BuildContext context) {
    if (!_open) {
      return SubPage(title: '生理周期', children: [
        const SizedBox(height: 120),
        const Center(child: _LockMark()),
        const SizedBox(height: 28),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: PillButton('ロックを解除',
              key: const ValueKey('cycle-unlock'), onTap: _unlock),
        ),
        if (_noPasscode) const Center(child: FootNote(_noPasscodeLine)),
      ]);
    }
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final on = store.isRecorded(today);
        return SubPage(title: '生理周期', children: [
          if (store.hasData)
            _Hero(
                cycle: store.info,
                today: today,
                next: store.info.nextStart(today),
                spread: store.estimate.spread)
          else
            const _Start(),
          const SizedBox(height: 12),
          // Seven 44 pt days need 308 pt: on a narrow phone the card
          // gives up its inner and then its outer margins first.
          FullWidth(
            child: LayoutBuilder(builder: (context, c) {
              final side = ((c.maxWidth - 7 * 44) / 2).clamp(0.0, 28.0);
              final outer = side.clamp(0.0, 16.0);
              return Padding(
                padding: EdgeInsets.symmetric(horizontal: outer),
                child: CardBox(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                        side - outer, 12, side - outer, 16),
                    child: _Calendar(
                      month: _month,
                      today: today,
                      store: store,
                      onMonth: (m) => setState(() => _month = m),
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 12),
          PillButton(on ? '今日の記録を消す' : '今日、生理がきた',
              key: const ValueKey('cycle-today'),
              dark: !on,
              onTap: () => store.toggle(today, today: today)),
          const SizedBox(height: 20),
          RowGroup([
            _StepRow(
              id: 'cycle-len',
              label: '周期',
              value: store.cycleLength,
              onChanged: store.setCycleLength,
            ),
            _StepRow(
              id: 'period-len',
              label: '生理の日数',
              value: store.periodLength,
              onChanged: store.setPeriodLength,
            ),
          ]),
          const SizedBox(height: 12),
          RowGroup([
            _SwitchRow(
              id: 'cycle-hide',
              label: 'ホームで内容を隠す',
              value: store.hideOnHome,
              onChanged: (v) => store.hideOnHome = v,
            ),
            _SwitchRow(
              id: 'cycle-lock',
              label: '開くときにロック',
              value: store.lock,
              onChanged: _setLock,
            ),
          ]),
          if (_noPasscode) const FootNote(_noPasscodeLine),
          const FootNote('日にちは目安です。'),
        ]);
      },
    );
  }
}

/// Shown by the system unlock prompt.
const cycleUnlockReason = '生理周期を開きます';

const _noPasscodeLine = '端末のパスコードを設定してください。';

/// Nothing recorded yet: one line asking for the first day.
class _Start extends StatelessWidget {
  const _Start();

  @override
  Widget build(BuildContext context) {
    const look = Look.soft;
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 28, 22, 28),
      decoration: BoxDecoration(
        gradient: look.hero,
        borderRadius: BorderRadius.circular(look.heroRadius),
        boxShadow: look.heroShadow,
      ),
      child: const Text('最後の生理が始まった日を\n選んでください。',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16, height: 1.5, fontWeight: FontWeight.w600)),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero(
      {required this.cycle,
      required this.today,
      required this.next,
      required this.spread});
  final int spread;
  final CycleInfo cycle;
  final DateTime today;
  final DateTime next;

  @override
  Widget build(BuildContext context) {
    final day = cycle.dayOn(today);
    final late = cycle.lateDays(today) > 0;
    final label = phaseLabel(cycle, today);
    const look = Look.soft;
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 28, 22, 24),
      decoration: BoxDecoration(
        gradient: look.hero,
        borderRadius: BorderRadius.circular(look.heroRadius),
        boxShadow: look.heroShadow,
      ),
      child: Column(children: [
        Semantics(
          label: '周期 $day 日目、$label',
          child: SizedBox(
            width: 196,
            height: 196,
            child: CustomPaint(
              painter: _RingPainter(cycle, day),
              child: Center(
                child: ExcludeSemantics(
                  // Stays inside the ring with large text or a long count.
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child:
                          Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(label,
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Tk.cycleDeep)),
                    Text.rich(TextSpan(children: [
                      TextSpan(
                          text: '$day',
                          style: const TextStyle(
                              fontSize: 52,
                              height: 60 / 52,
                              fontWeight: FontWeight.w600)),
                      const TextSpan(
                          text: ' 日目',
                          style: TextStyle(fontSize: 14, color: Tk.grey1)),
                    ])),
                  ]),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 22),
        Text(phaseLine(cycle, today),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        // Late: the count above is the whole message.
        if (!late) ...[
          const SizedBox(height: 6),
          Text(nextLine(cycle, today, spread),
              style: const TextStyle(fontSize: 13, color: Tk.grey1)),
        ],
      ]),
    );
  }
}

String _md(DateTime d) => '${d.month}月${d.day}日';

/// What today is called. Past the estimated day with no period recorded
/// it is no longer 生理前: nothing says a period is about to come.
String phaseLabel(CycleInfo cycle, DateTime today) =>
    cycle.lateDays(today) > 0 ? '予定日のあと' : cycle.phaseOn(today).label;

/// The one sentence under the label. Late: the count, nothing else.
String phaseLine(CycleInfo cycle, DateTime today) => cycle.lateDays(today) > 0
    ? nextLine(cycle, today, 0)
    : cycle.phaseOn(today).note;

/// One line about the next period: a day when her cycle is steady, a
/// span when it moves, and a plain count when it is late.
String nextLine(CycleInfo cycle, DateTime today, int spread) {
  final late = cycle.lateDays(today);
  if (late > 0) return '予定から $late 日たっています';
  final next = cycle.nextStart(today);
  if (spread < 2) return '次の生理は ${_md(next)}ごろ';
  final a = DateTime(next.year, next.month, next.day - spread);
  final b = DateTime(next.year, next.month, next.day + spread);
  return '次の生理は ${_md(a)}〜${_md(b)}ごろ';
}

/// The cycle as one circle, clockwise from the top. The period is the
/// solid arc; today is the dot.
class _RingPainter extends CustomPainter {
  _RingPainter(this.cycle, this.day);
  final CycleInfo cycle;
  final int day;

  @override
  void paint(Canvas canvas, Size size) {
    const w = 9.0;
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - w;
    final rect = Rect.fromCircle(center: c, radius: r);
    final n = cycle.cycleLength;
    double at(num d) => -math.pi / 2 + 2 * math.pi * d / n;
    const gap = .09;
    for (final (p, a, b) in cycle.ranges) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..strokeCap = StrokeCap.round
        ..color = Tk.cycle.withValues(
            alpha: switch (p) {
          CyclePhase.period => 1,
          CyclePhase.beforePeriod => .42,
          _ => .2,
        });
      canvas.drawArc(
          rect, at(a - 1) + gap, at(b) - at(a - 1) - 2 * gap, false, paint);
    }
    final t = at(math.min(day, n) - .5);
    final dot = c + Offset(math.cos(t), math.sin(t)) * r;
    canvas.drawCircle(
        dot,
        w + 3,
        Paint()
          ..color = Tk.cycleDeep.withValues(alpha: .22)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
    canvas.drawCircle(dot, w, Paint()..color = Tk.card);
    canvas.drawCircle(dot, w - 4, Paint()..color = Tk.cycleDeep);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.day != day ||
      old.cycle.cycleLength != cycle.cycleLength ||
      old.cycle.periodLength != cycle.periodLength;
}

class _Calendar extends StatelessWidget {
  const _Calendar({
    required this.month,
    required this.today,
    required this.store,
    required this.onMonth,
  });
  final DateTime month;
  final DateTime today;
  final CycleStore store;
  final ValueChanged<DateTime> onMonth;

  static const _week = ['日', '月', '火', '水', '木', '金', '土'];

  @override
  Widget build(BuildContext context) {
    final lead = DateTime(month.year, month.month, 1).weekday % 7;
    final days = DateTime(month.year, month.month + 1, 0).day;
    final rows = ((lead + days) / 7).ceil();
    return Column(children: [
      Row(children: [
        _MonthArrow(
            key: const ValueKey('cycle-prev'),
            icon: Icons.chevron_left,
            label: '前の月',
            onTap: () => onMonth(DateTime(month.year, month.month - 1))),
        Expanded(
          child: Text('${month.year}年${month.month}月',
              semanticsLabel: '${month.year}年${month.month}月のカレンダー',
              textAlign: TextAlign.center,
              style:
                  const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        ),
        _MonthArrow(
            key: const ValueKey('cycle-next'),
            icon: Icons.chevron_right,
            label: '次の月',
            onTap: () => onMonth(DateTime(month.year, month.month + 1))),
      ]),
      const SizedBox(height: 6),
      // Each day says its date and state: the weekday row and the
      // legend are not read.
      ExcludeSemantics(
          child: Row(children: [
        for (final w in _week)
          Expanded(
            child: Center(
              child: Text(w,
                  style: const TextStyle(fontSize: 11, color: Tk.grey2)),
            ),
          ),
      ])),
      const SizedBox(height: 4),
      for (var r = 0; r < rows; r++)
        Row(children: [
          for (var c = 0; c < 7; c++)
            Expanded(child: _cell(context, r * 7 + c - lead + 1, days)),
        ]),
      const SizedBox(height: 10),
      const ExcludeSemantics(
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          _Legend('生理', filled: true),
          SizedBox(width: 18),
          _Legend('予定', filled: false),
          SizedBox(width: 18),
          _Legend('少量', filled: false, dot: true),
        ]),
      ),
    ]);
  }

  Widget _cell(BuildContext context, int d, int days) {
    if (d < 1 || d > days) return const SizedBox(height: 44);
    final date = DateTime(month.year, month.month, d);
    final isToday = date == DateTime(today.year, today.month, today.day);
    final recorded = store.isRecorded(date);
    final expected = store.isExpected(date);
    final spotted = store.isSpotted(date);
    final ahead = date.isAfter(today);
    return Semantics(
      // One node per day, also for days ahead that cannot be tapped.
      container: true,
      button: !ahead,
      label: '${month.month}月$d日${isToday ? '、今日' : ''}'
          '${recorded ? '、生理の記録あり' : spotted ? '、少量の出血' : expected ? '、生理の予定' : ''}',
      child: GestureDetector(
        key: ValueKey('cycle-day-${month.month}-$d'),
        behavior: HitTestBehavior.opaque,
        onTap: ahead ? null : () => _pickMark(context, store, date, today),
        child: SizedBox(
          height: 44,
          child: Center(
            child: Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: recorded
                    ? Tk.cycle
                    : expected
                        ? Tk.cycle.withValues(alpha: .16)
                        : null,
                border: isToday && !recorded
                    ? Border.all(color: Tk.ink, width: 1.5)
                    : null,
              ),
              child: ExcludeSemantics(
                child: Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    if (spotted)
                      const Positioned(
                        bottom: -1,
                        child: _SpotDot(),
                      ),
                    Text('$d',
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight:
                            isToday || recorded ? FontWeight.w700 : null,
                        // Ink on the rose fill: white reads at 2.8:1.
                        color: recorded
                            ? Tk.ink
                            : expected
                                ? Tk.cycleDeep
                                : ahead
                                    ? Tk.grey2
                                    : Tk.ink)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A marked day is cleared with one tap. An empty day asks which it was.
Future<void> _pickMark(
    BuildContext context, CycleStore store, DateTime date, DateTime today) async {
  if (store.isRecorded(date)) return store.toggle(date, today: today);
  if (store.isSpotted(date)) return store.toggleSpot(date, today: today);
  final pick = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Tk.card,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Tk.rCard))),
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Semantics(
            header: true,
            child: Text('${date.month}月${date.day}日',
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(height: 16),
          PillButton('生理',
              key: const ValueKey('cycle-mark-period'),
              dark: true,
              onTap: () => Navigator.of(context).pop(true)),
          const SizedBox(height: 8),
          PillButton('少量の出血',
              key: const ValueKey('cycle-mark-spot'),
              onTap: () => Navigator.of(context).pop(false)),
        ]),
      ),
    ),
  );
  if (pick == true) store.toggle(date, today: today);
  if (pick == false) store.toggleSpot(date, today: today);
}

class _SpotDot extends StatelessWidget {
  const _SpotDot();

  @override
  Widget build(BuildContext context) => Container(
        width: 5,
        height: 5,
        decoration:
            const BoxDecoration(color: Tk.cycleDeep, shape: BoxShape.circle),
      );
}

class _MonthArrow extends StatelessWidget {
  const _MonthArrow(
      {super.key,
      required this.icon,
      required this.label,
      required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox(
              width: 44,
              height: 44,
              child: Icon(icon, size: 22, color: Tk.grey1)),
        ),
      );
}

class _Legend extends StatelessWidget {
  const _Legend(this.text, {required this.filled, this.dot = false});
  final String text;
  final bool filled;

  /// Drawn like a 少量 day: a small dot.
  final bool dot;

  @override
  Widget build(BuildContext context) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        if (dot) const _SpotDot() else Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: filled ? Tk.cycle : Tk.cycle.withValues(alpha: .28),
          ),
        ),
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(fontSize: 12, color: Tk.grey1)),
      ]);
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.id,
    required this.label,
    required this.value,
    required this.onChanged,
  });
  final String id;
  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  Widget _btn(String key, IconData icon, String say, int to) => Semantics(
        button: true,
        label: '$labelを$say',
        child: GestureDetector(
          key: ValueKey(key),
          behavior: HitTestBehavior.opaque,
          onTap: () => onChanged(to),
          // 44 pt to touch around the 32 pt circle.
          child: SizedBox(
            width: 44,
            height: 44,
            child: Center(
              child: Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                    color: Tk.ground, shape: BoxShape.circle),
                child: Icon(icon, size: 18, color: Tk.ink),
              ),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => ListRow(
        label: label,
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          _btn('$id-minus', Icons.remove, '短く', value - 1),
          SizedBox(
            width: 58,
            child: Text('$value 日',
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          ),
          _btn('$id-plus', Icons.add, '長く', value + 1),
        ]),
      );
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.id,
    required this.label,
    required this.value,
    required this.onChanged,
  });
  final String id;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => ListRow(
        key: ValueKey(id),
        label: label,
        trailing: Switch(
          value: value,
          onChanged: onChanged,
          activeTrackColor: Tk.cycleDeep,
          activeThumbColor: Tk.card,
          inactiveTrackColor: Tk.line,
          inactiveThumbColor: Tk.card,
          trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
        ),
        onTap: () => onChanged(!value),
      );
}

/// A closed ring with a keyhole dot.
class _LockMark extends StatelessWidget {
  const _LockMark();

  @override
  Widget build(BuildContext context) => Container(
        width: 72,
        height: 72,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Tk.cycle, width: 2),
        ),
        child: Container(
          width: 10,
          height: 10,
          decoration:
              const BoxDecoration(color: Tk.cycleDeep, shape: BoxShape.circle),
        ),
      );
}
