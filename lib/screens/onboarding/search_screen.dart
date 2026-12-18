import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../theme/tokens.dart';
import 'setup_flow.dart';
import 'setup_services.dart';
import 'setup_widgets.dart';

/// 3 / 6 探す: pulses while scanning and moves on by itself as soon as a
/// ring shows up. After [timeout] it offers to try again.
class SearchScreen extends StatefulWidget {
  const SearchScreen({
    super.key,
    required this.flow,
    this.timeout = const Duration(seconds: 20),
  });

  final SetupFlow flow;
  final Duration timeout;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  );
  StreamSubscription<List<FoundRing>>? _sub;
  Timer? _timer;
  bool _missing = false;

  @override
  void initState() {
    super.initState();
    _scan();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _animate();
  }

  void _animate() {
    if (MediaQuery.disableAnimationsOf(context) || _missing) {
      _pulse.stop();
    } else if (!_pulse.isAnimating) {
      _pulse.repeat();
    }
  }

  void _scan() {
    _sub?.cancel();
    _timer?.cancel();
    _sub = widget.flow.rings.scan().listen((list) {
      if (list.isEmpty || !mounted) return;
      _stop();
      widget.flow.found(context, list);
    });
    _timer = Timer(widget.timeout, () {
      _stop();
      setState(() => _missing = true);
      _animate();
    });
  }

  void _stop() {
    _sub?.cancel();
    _sub = null;
    _timer?.cancel();
  }

  void _retry() {
    setState(() => _missing = false);
    _animate();
    _scan();
  }

  @override
  void dispose() {
    _stop();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SetupPage(
      actions: [
        if (_missing) ...[
          Pill('もう一度探す', onPressed: _retry),
          const SizedBox(height: 4),
          QuietButton('あとで', onPressed: () => widget.flow.skipRing(context)),
        ] else
          const SizedBox(height: 100),
      ],
      children: [
        StepHeading(
          3,
          _missing ? 'リングが\n見つかりません' : 'リングを\n探しています',
          lead: '充電ケースから出して、スマホの近くに置いてください。',
        ),
        const Spacer(),
        Center(
          child: SizedBox(
            width: 220,
            height: 220,
            child: AnimatedBuilder(
              animation: _pulse,
              builder: (_, _) => CustomPaint(
                painter: _PulsePainter(_missing ? 0 : _pulse.value),
                child: const Center(child: RingMark(size: 88, fill: Tk.card)),
              ),
            ),
          ),
        ),
        const Spacer(),
        const Text(
          '見つからないときは、充電ケースに 3 秒戻してから出してください',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, height: 19 / 13, color: Tk.grey1),
        ),
      ],
    );
  }
}

class _PulsePainter extends CustomPainter {
  _PulsePainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    for (final shift in [0.0, .5]) {
      final p = (t + shift) % 1;
      final r = 44 + p * (size.width / 2 - 44);
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = Tk.ink.withValues(alpha: (1 - p) * .35),
      );
    }
  }

  @override
  bool shouldRepaint(_PulsePainter old) => old.t != t;
}
