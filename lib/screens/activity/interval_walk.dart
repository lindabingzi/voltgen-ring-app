import 'dart:async';

import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../../store/workout_store.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import '../../widgets/confirm.dart';
import '../../widgets/nav.dart';
import '../../widgets/run_clock.dart';
import 'record_workout.dart' show NotSavedNote, TooShortNote, savedOrNot;

/// メリハリウォーク: brisk and easy walking in turns.
class IntervalPlan {
  const IntervalPlan({
    this.phase = const Duration(minutes: 3),
    this.rounds = 5,
  });

  /// Length of one brisk or one easy phase.
  final Duration phase;
  final int rounds;

  Duration get total => phase * (rounds * 2);
}

class IntervalIntroScreen extends StatelessWidget {
  const IntervalIntroScreen({
    super.key,
    this.plan = const IntervalPlan(),
    this.store,
  });
  final IntervalPlan plan;

  /// Where a finished walk is saved; null saves nothing.
  final WorkoutStore? store;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: FillScroll(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const BackCircle(),
                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    '早歩きと、ゆっくり歩きを\n${plan.phase.inMinutes} 分ずつ。',
                    style: const TextStyle(
                      fontSize: 26,
                      height: 34 / 26,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 56,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var i = 0; i < plan.rounds * 2; i++)
                        Expanded(
                          child: Container(
                            height: i.isEven ? 56 : 22,
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            decoration: BoxDecoration(
                              color: i.isEven ? Tk.activity : Tk.card,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const _Legend(Tk.activity, '早歩き ・ 黒い画面'),
                const SizedBox(height: 10),
                const _Legend(Tk.card, 'ゆっくり ・ 白い画面'),
                const Spacer(),
                PillButton(
                  'はじめる',
                  onTap: () => openSession(
                    context,
                    IntervalSessionScreen(plan: plan, store: store),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend(this.color, this.text);
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4),
    child: Row(
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
            border: color == Tk.card ? Border.all(color: Tk.grey3) : null,
          ),
        ),
        const SizedBox(width: 12),
        Flexible(child: Text(text, style: const TextStyle(fontSize: 15))),
      ],
    ),
  );
}

class IntervalSessionScreen extends StatefulWidget {
  const IntervalSessionScreen({super.key, required this.plan, this.store});
  final IntervalPlan plan;
  final WorkoutStore? store;

  @override
  State<IntervalSessionScreen> createState() => _IntervalSessionScreenState();
}

class _IntervalSessionScreenState extends State<IntervalSessionScreen> {
  static const _countdownFrom = 3;
  int _countdown = _countdownFrom;
  final _clock = RunClock();
  DateTime? _startedAt;
  bool _asking = false;
  Timer? _tick;

  bool get _paused => _countdown == 0 && !_clock.running;

  /// Whole seconds walked, never past the plan.
  Duration get _elapsed {
    final e = Duration(seconds: _clock.elapsed.inSeconds);
    return e > widget.plan.total ? widget.plan.total : e;
  }

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
  }

  void _onTick() {
    if (_countdown > 0) {
      setState(() => _countdown--);
      if (_countdown == 0) {
        _startedAt = clock.now();
        _clock.start();
      }
      return;
    }
    if (_paused) return;
    if (_clock.elapsed >= widget.plan.total) {
      _end(widget.plan.total);
    } else {
      setState(() {});
    }
  }

  void _togglePause() =>
      setState(() => _paused ? _clock.start() : _clock.pause());

  void _end(Duration walked) {
    _tick?.cancel();
    final saved = savedOrNot(
      widget.store?.add(
        kind: SessionKind.intervalWalk,
        sport: 'メリハリウォーク',
        start: _startedAt ?? clock.now(),
        duration: walked,
      ),
    );
    // The plan can run out while the question is up: close it first.
    if (_asking) Navigator.of(context).pop(false);
    Navigator.of(context).pushReplacement(
      fadeRoute<void>(
        IntervalSummaryScreen(plan: widget.plan, walked: walked, saved: saved),
      ),
    );
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Future<void> _leave() async {
    _asking = true;
    final discard = await confirmDiscard(context);
    _asking = false;
    if (discard && mounted) {
      // No tick while the page goes away: the plan must not end, and
      // save, after the session was thrown away.
      _tick?.cancel();
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    // Nothing is recorded during the countdown, so back just leaves.
    return PopScope<void>(
      canPop: _countdown > 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_asking) _leave();
      },
      child: _body(),
    );
  }

  Widget _body() {
    if (_countdown > 0) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$_countdown',
                style: const TextStyle(
                  fontSize: 120,
                  height: 1,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                '早歩きから始まります',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      );
    }
    final p = widget.plan.phase.inSeconds;
    // At the very end stay on the last phase with nothing left.
    final over = _elapsed >= widget.plan.total;
    final index = over ? widget.plan.rounds * 2 - 1 : _elapsed.inSeconds ~/ p;
    final brisk = index.isEven;
    final left = over ? 0 : p - _elapsed.inSeconds % p;
    final fg = brisk ? Colors.white : Tk.ink;
    return Scaffold(
      backgroundColor: brisk ? Colors.black : Colors.white,
      body: AnimatedContainer(
        duration: Tk.motion(context, const Duration(milliseconds: 500)),
        decoration: BoxDecoration(
          // Brisk phases carry a low orange glow; easy phases stay plain.
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const [.62, 1],
            colors: brisk
                ? [Colors.black, Color.lerp(Colors.black, Tk.activity, .5)!]
                : [Colors.white, Colors.white],
          ),
        ),
        child: SafeArea(
          child: FillScroll(
            child: Column(
              children: [
                const SizedBox(height: 20),
                Text(
                  '${index ~/ 2 + 1} / ${widget.plan.rounds}',
                  style: TextStyle(
                    fontSize: 15,
                    color: fg.withValues(alpha: .6),
                  ),
                ),
                const Spacer(),
                // Large text: the two big lines shrink to the width
                // instead of breaking.
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      _paused ? '一時停止中' : (brisk ? '早歩き' : 'ゆっくり'),
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 56,
                        fontWeight: FontWeight.w700,
                        color: fg,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${left ~/ 60}:${(left % 60).toString().padLeft(2, '0')}',
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.w600,
                      color: fg,
                    ),
                  ),
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: _Outline(
                          _paused ? '再開する' : '一時停止',
                          fg,
                          _togglePause,
                        ),
                      ),
                      if (_paused) ...[
                        const SizedBox(width: 12),
                        Expanded(
                          child: _Outline('終了する', fg, () => _end(_elapsed)),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Outline extends StatelessWidget {
  const _Outline(this.label, this.color, this.onTap);
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: color.withValues(alpha: .5)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ),
    ),
  );
}

class IntervalSummaryScreen extends StatelessWidget {
  const IntervalSummaryScreen({
    super.key,
    required this.plan,
    required this.walked,
    this.saved,
  });
  final IntervalPlan plan;
  final Duration walked;

  /// False when the write failed.
  final Future<bool>? saved;

  /// Brisk phases fully or partly walked.
  int get briskRounds {
    final p = plan.phase.inSeconds;
    return ((walked.inSeconds + p * 2 - 1) ~/ (p * 2)).clamp(0, plan.rounds);
  }

  @override
  Widget build(BuildContext context) {
    final m = walked.inMinutes, s = walked.inSeconds % 60;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 48, 16, 16),
          child: FillScroll(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    'おつかれさまでした',
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 20,
                    horizontal: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Tk.card,
                    borderRadius: BorderRadius.circular(Tk.rCard),
                  ),
                  child: Row(
                    children: [
                      _Fig('$m:${s.toString().padLeft(2, '0')}', '時間',
                          spoken: '$m 分 $s 秒'),
                      _Fig('$briskRounds 回', '早歩き'),
                    ],
                  ),
                ),
                if (!WorkoutStore.keeps(walked)) const TooShortNote(),
                NotSavedNote(saved),
                const Spacer(),
                PillButton('閉じる', onTap: () => Navigator.of(context).pop()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Fig extends StatelessWidget {
  const _Fig(this.value, this.label, {this.spoken});
  final String value, label;

  /// [value] as said aloud, when the shown form reads badly.
  final String? spoken;

  // Read label first: 「時間 30 分 0 秒」.
  @override
  Widget build(BuildContext context) => Expanded(
    child: Semantics(
      container: true,
      label: '$label ${spoken ?? value}',
      excludeSemantics: true,
      child: Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 12, color: Tk.grey1)),
      ],
      ),
    ),
  );
}
