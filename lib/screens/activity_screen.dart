import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../ring/activity.dart';
import '../store/workout_store.dart';
import '../theme/look.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import '../widgets/nav.dart';
import 'activity/interval_walk.dart';
import 'activity/record_workout.dart';
import 'activity/relax.dart';
import 'activity/sports.dart';
import 'activity/workout_detail.dart';
import 'home_screen.dart' show jpDate, hm;

/// 運動＆休息. 最近の運動 comes from the [WorkoutStore]; [recent] are demo
/// rows for the mock ring and are listed along with what was saved.
class ActivityScreen extends StatefulWidget {
  const ActivityScreen({
    super.key,
    required this.today,
    this.recent = const [],
    this.store,
  });
  final DateTime today;
  final List<Workout> recent;

  /// Defaults to the app's own store, opened on first use.
  final WorkoutStore? store;

  /// 最近の運動 shows this many at most.
  static const maxRecent = 30;

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  WorkoutStore? _own;
  Future<WorkoutStore>? _opening;
  bool _gone = false;

  WorkoutStore? get _store => widget.store ?? _own;

  @override
  void initState() {
    super.initState();
    if (widget.store == null) {
      _opening = openWorkoutStore()
        ..then((s) {
          if (_gone) {
            s.close();
          } else {
            setState(() => _own = s);
          }
        });
    }
  }

  /// Opens a session page once the store is there, so that a session
  /// started right after launch is saved like any other.
  Future<void> _open(Widget Function(WorkoutStore? store) page) async {
    final store = _store ?? await _opening;
    if (!mounted) return;
    Navigator.of(context).push(pushRoute<void>(page(store)));
  }

  @override
  void dispose() {
    _gone = true;
    _own?.close();
    super.dispose();
  }

  List<WorkoutRecord> _rows() {
    final rows = [
      ...?_store?.all,
      for (final w in widget.recent) WorkoutRecord.fixture(w),
    ]..sort((a, b) {
        // Same start: the one saved last first, as in the store.
        final t = b.start.compareTo(a.start);
        return t != 0 ? t : (b.id ?? 0).compareTo(a.id ?? 0);
      });
    return rows.take(ActivityScreen.maxRecent).toList();
  }

  @override
  Widget build(BuildContext context) {
    final today = widget.today;
    final store = _store;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          TabDate(jpDate(today)),
          _Entry('おすすめ ・ 30 分', 'メリハリウォーク', const _Bars(),
              onTap: () => _open((s) => IntervalIntroScreen(store: s))),
          const SizedBox(height: 12),
          _Entry(
            '1・3・5 分',
            'リラックスの時間',
            const _GradientRing(),
            onTap: () =>
                Navigator.of(context)
                    .push(pushRoute<void>(const RelaxStartScreen())),
          ),
          const SizedBox(height: 12),
          _Entry('${allSports.length} 種目', '運動を記録', const _Streaks(),
              onTap: () => _open((s) => SportPickerScreen(store: s))),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 24, 4, 10),
            child: Semantics(
              container: true,
              header: true,
              child: const Text(
                '最近の運動',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
            ),
          ),
          ListenableBuilder(
            listenable: store ?? const _Never(),
            builder: (context, _) => _recent(_rows()),
          ),
        ],
      ),
    );
  }

  Widget _recent(List<WorkoutRecord> rows) {
    // The kcal column is there for every row or for none.
    final kcal = rows.any((w) => w.kcal != null);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CardBox(
          child: rows.isEmpty
              ? const SizedBox(
                  height: 66,
                  child: Center(
                    child: Text(
                      'まだ記録がありません',
                      style: TextStyle(fontSize: 15, color: Tk.grey1),
                    ),
                  ),
                )
              : Column(
                  children: [
                    for (var i = 0; i < rows.length; i++)
                      _WorkoutRow(rows[i], first: i == 0, kcal: kcal),
                  ],
                ),
        ),
        // Its own node, read after the rows.
        if (kcal)
          Semantics(
            container: true,
            child: const Padding(
              padding: EdgeInsets.fromLTRB(18, 10, 18, 0),
              child: Text(
                '消費カロリーは推定値です。',
                style: TextStyle(fontSize: 12, color: Tk.grey1),
              ),
            ),
          ),
      ],
    );
  }
}

/// Stands in until the store is open.
class _Never implements Listenable {
  const _Never();

  @override
  void addListener(VoidCallback listener) {}

  @override
  void removeListener(VoidCallback listener) {}
}

/// The three entries are peers: same card, same height.
class _Entry extends StatelessWidget {
  const _Entry(this.label, this.title, this.graphic, {this.onTap});
  final String label, title;
  final Widget graphic;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    // The name first, then the small line above it: 「メリハリウォーク、
    // おすすめ ・ 30 分」.
    return Semantics(
      container: true,
      button: true,
      label: '$title、$label',
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        excludeFromSemantics: true,
        onTap: onTap,
        child: Container(
          constraints: BoxConstraints(minHeight: 92),
          padding: EdgeInsets.fromLTRB(20, 14, 16, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(look.heroRadius - 4),
            gradient: look.hero,
        boxShadow: look.heroShadow,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: look.onHeroSub,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: look.onHero,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 64, height: 44, child: Center(child: graphic)),
              SizedBox(width: 8),
              Chevron(color: look.onHeroSub),
            ],
          ),
        ),
      ),
    );
  }
}

class _Bars extends StatelessWidget {
  const _Bars();

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      for (var i = 0; i < 9; i++)
        Container(
          width: 4,
          height: i.isEven ? 28 : 12,
          margin: const EdgeInsets.symmetric(horizontal: 1.5),
          decoration: BoxDecoration(
            color: i.isEven ? Tk.activity : Look.of(context).easyBar,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
    ],
  );
}

class _GradientRing extends StatelessWidget {
  const _GradientRing();

  @override
  Widget build(BuildContext context) =>
      const CustomPaint(size: Size(40, 40), painter: _RingPainter());
}

class _RingPainter extends CustomPainter {
  const _RingPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final shader = const SweepGradient(
      colors: [
        Tk.sleepDeep,
        Tk.sleepLight,
        Tk.sleepRem,
        Tk.sleepDeep,
      ],
      transform: GradientRotation(-math.pi / 2),
    ).createShader(rect);
    final c = size.center(Offset.zero), r = size.width / 2 - 2;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = shader
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = shader
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => false;
}

class _Streaks extends StatelessWidget {
  const _Streaks();

  @override
  Widget build(BuildContext context) =>
      const CustomPaint(size: Size(46, 30), painter: _StreakPainter());
}

class _StreakPainter extends CustomPainter {
  const _StreakPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..shader = LinearGradient(
        colors: [Tk.activity.withValues(alpha: 0), Tk.activity],
      ).createShader(Rect.fromLTWH(4, 0, 38, size.height))
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(18, 6.5), const Offset(42, 6.5), p);
    canvas.drawLine(const Offset(5, 15), const Offset(36, 15), p);
    canvas.drawLine(const Offset(15, 23.5), const Offset(29, 23.5), p);
  }

  @override
  bool shouldRepaint(_StreakPainter old) => false;
}

/// Every row has the same height and the same trailing elements, so the
/// kcal values line up in one column. A row without a value shows 「—」.
class _WorkoutRow extends StatelessWidget {
  const _WorkoutRow(this.w, {required this.first, required this.kcal});
  final WorkoutRecord w;
  final bool first;

  /// Whether the list has a kcal column.
  final bool kcal;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        key: ValueKey('workout-${w.id ?? w.start.toIso8601String()}'),
        behavior: HitTestBehavior.opaque,
        onTap: () => Navigator.of(context)
            .push(pushRoute<void>(WorkoutDetailScreen(workout: w))),
        child: _row(),
      ),
    );
  }

  Widget _row() {
    // 66 high; taller, and every row alike, only when large text needs it.
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 66),
      child: IntrinsicHeight(child: Row(
        children: [
          const SizedBox(width: 16),
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Tk.activity.withValues(alpha: .12),
              shape: BoxShape.circle,
            ),
            child: CustomPaint(painter: _GlyphPainter(_glyph(w))),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: first
                    ? null
                    : const Border(top: BorderSide(color: Tk.line, width: .5)),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(0, 6, 12, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  w.sport,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              if (w.auto)
                                const Padding(
                                  padding: EdgeInsets.only(left: 6),
                                  child: Text(
                                    '自動',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: Tk.grey2,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          // Wraps with large text, so the minutes at the
                          // end are not cut off.
                          Text(
                            '${jpDate(w.start)} ${hm(w.start)} ・ ${w.minutes} 分',
                            style: const TextStyle(
                              fontSize: 13,
                              color: Tk.grey1,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (kcal)
                      SizedBox(
                        width: 84,
                        child: Text(
                          w.kcal == null ? '—' : '約 ${w.kcal} kcal',
                          textAlign: TextAlign.right,
                          style: const TextStyle(fontSize: 15, color: Tk.grey1),
                        ),
                      ),
                    const SizedBox(width: 4),
                    const Chevron(),
                  ],
                ),
              ),
            ),
          ),
        ],
      )),
    );
  }
}

/// Sports without a glyph of their own share the running streaks.
WorkoutKind _glyph(WorkoutRecord w) {
  if (w.kind == SessionKind.intervalWalk) return WorkoutKind.intervalWalk;
  return switch (w.sport) {
    '筋力トレーニング' => WorkoutKind.strength,
    'ウォーキング' => WorkoutKind.walking,
    _ => WorkoutKind.running,
  };
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.kind);
  final WorkoutKind kind;

  @override
  void paint(Canvas canvas, Size size) {
    // Glyphs are drawn on a 24 box scaled to 20, centred in the circle.
    canvas.translate((size.width - 20) / 2, (size.height - 20) / 2);
    canvas.scale(20 / 24);
    final p = Paint()
      ..color = Tk.activity
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    void l(double x1, double y1, double x2, double y2) =>
        canvas.drawLine(Offset(x1, y1), Offset(x2, y2), p);
    switch (kind) {
      case WorkoutKind.intervalWalk:
        l(5.5, 18, 5.5, 7);
        l(10, 18, 10, 12);
        l(14.5, 18, 14.5, 7);
        l(19, 18, 19, 12);
      case WorkoutKind.strength:
        l(3.5, 10, 3.5, 14);
        l(7, 7.5, 7, 16.5);
        l(17, 7.5, 17, 16.5);
        l(20.5, 10, 20.5, 14);
        l(7, 12, 17, 12);
      case WorkoutKind.walking:
        for (final o in const [Offset(6.6, 3.8), Offset(12.8, 10.8)]) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              o & const Size(4.6, 9.4),
              const Radius.circular(2.3),
            ),
            p,
          );
        }
      case WorkoutKind.running:
        l(10, 7, 20.5, 7);
        l(4, 12, 18, 12);
        l(9, 17, 16, 17);
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter old) => old.kind != kind;
}
