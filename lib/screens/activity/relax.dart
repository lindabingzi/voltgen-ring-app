import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/tokens.dart';
import '../../widgets/nav.dart';
import '../../widgets/run_clock.dart';

/// One breath: 4 s in, 6 s out.
const breathIn = Duration(seconds: 4);
const breathOut = Duration(seconds: 6);

class RelaxStartScreen extends StatefulWidget {
  const RelaxStartScreen({super.key});

  @override
  State<RelaxStartScreen> createState() => _RelaxStartScreenState();
}

class _RelaxStartScreenState extends State<RelaxStartScreen> {
  int _minutes = 3;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const BackCircle(),
              const SizedBox(height: 20),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  'リラックスの時間',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                height: 150,
                decoration: BoxDecoration(
                  color: Tk.ink,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Center(child: BreathRing(scale: .8, size: 110)),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  for (final m in const [1, 3, 5])
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Semantics(
                          button: true,
                          selected: m == _minutes,
                          child: GestureDetector(
                            key: ValueKey('relax-$m'),
                            onTap: () => setState(() => _minutes = m),
                            child: AnimatedContainer(
                              duration: Tk.motion(context, Tk.tabFade),
                              constraints:
                                  const BoxConstraints(minHeight: 48),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: m == _minutes ? Tk.ink : Tk.card,
                                borderRadius: BorderRadius.circular(24),
                              ),
                              child: Text(
                                '$m 分',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: m == _minutes ? Colors.white : Tk.ink,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const Spacer(),
              PillButton(
                'はじめる',
                onTap: () => openSession(
                  context,
                  RelaxSessionScreen(total: Duration(minutes: _minutes)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A thin gradient ring with a soft halo. [scale] 0..1 follows the breath.
class BreathRing extends StatelessWidget {
  const BreathRing({super.key, required this.scale, this.size = 220});
  final double scale;
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _BreathPainter(scale));
}

class _BreathPainter extends CustomPainter {
  _BreathPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 * (.56 + .38 * t);
    final shader = const SweepGradient(
      colors: [
        Tk.sleepDeep,
        Tk.sleepLight,
        Tk.sleepRem,
        Tk.sleepDeep,
      ],
      transform: GradientRotation(-math.pi / 2),
    ).createShader(Rect.fromCircle(center: c, radius: r));
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = shader
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14)
        ..color = Colors.white.withValues(alpha: .5 + .3 * t),
    );
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = shader
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_BreathPainter old) => old.t != t;
}

class RelaxSessionScreen extends StatefulWidget {
  const RelaxSessionScreen({super.key, required this.total});
  final Duration total;

  @override
  State<RelaxSessionScreen> createState() => _RelaxSessionScreenState();
}

class _RelaxSessionScreenState extends State<RelaxSessionScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _breath =
      AnimationController(
        vsync: this,
        duration: breathIn,
        reverseDuration: breathOut,
        // It sets the pace of 吸って / 吐いて: reduced motion must not
        // run it 20 times faster, as it does by default.
        animationBehavior: AnimationBehavior.preserve,
      )..addStatusListener((s) {
        if (s == AnimationStatus.completed) _breath.reverse();
        if (s == AnimationStatus.dismissed) _breath.forward();
        if (mounted) setState(() {});
      });
  final _clock = RunClock();
  Timer? _tick;

  Duration get _left {
    final d = widget.total - _clock.elapsed;
    // Round up so the first second reads as the full length.
    return Duration(
      seconds: (d.inMilliseconds / 1000).ceil().clamp(0, 1 << 31),
    );
  }

  @override
  void initState() {
    super.initState();
    _breath.forward();
    _clock.start();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_clock.elapsed >= widget.total) {
        _finish();
      } else {
        setState(() {});
      }
    });
  }

  void _finish() {
    _tick?.cancel();
    // Left with back just before the end: the page is only fading out.
    if (ModalRoute.of(context)?.isCurrent == false) return;
    Navigator.of(
      context,
    ).pushReplacement(fadeRoute<void>(RelaxResultScreen(done: widget.total)));
  }

  @override
  void dispose() {
    _tick?.cancel();
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final inhale =
        _breath.status == AnimationStatus.forward ||
        _breath.status == AnimationStatus.completed;
    final mm = _left.inMinutes, ss = _left.inSeconds % 60;
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 20),
            Text(
              '$mm:${ss.toString().padLeft(2, '0')}',
              style: const TextStyle(fontSize: 15, color: Tk.grey3),
            ),
            Expanded(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Reduced motion: the ring stays still and only the
                  // words 吸って / 吐いて keep the pace.
                  if (MediaQuery.disableAnimationsOf(context))
                    const BreathRing(scale: .6, size: 300)
                  else
                    AnimatedBuilder(
                      animation: _breath,
                      builder: (_, _) => BreathRing(
                        scale: Curves.easeInOut.transform(_breath.value),
                        size: 300,
                      ),
                    ),
                  AnimatedSwitcher(
                    duration:
                        Tk.motion(context, const Duration(milliseconds: 600)),
                    child: Text(
                      inhale ? '吸って' : '吐いて',
                      key: ValueKey(inhale),
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Inset like the buttons of the other sessions.
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Semantics(
                button: true,
                child: GestureDetector(
                  onTap: () {
                    _tick?.cancel();
                    Navigator.of(context).pop();
                  },
                  child: Container(
                    key: const ValueKey('relax-end'),
                    height: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(color: Tk.grey1),
                    ),
                    child: const Text(
                      'おわる',
                      style: TextStyle(fontSize: 15, color: Tk.grey3),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class RelaxResultScreen extends StatelessWidget {
  const RelaxResultScreen({super.key, required this.done});
  final Duration done;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 48, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  'リラックスの時間 ・ ${done.inMinutes} 分',
                  style: const TextStyle(fontSize: 13, color: Tk.grey1),
                ),
              ),
              const SizedBox(height: 6),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  'おつかれさまでした',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
                ),
              ),
              const Spacer(),
              PillButton('閉じる', onTap: () => Navigator.of(context).pop()),
            ],
          ),
        ),
      ),
    );
  }
}
