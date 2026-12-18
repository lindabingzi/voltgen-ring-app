import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../ring/ring_device.dart' show BluetoothOffException;
import '../../theme/tokens.dart';
import 'ring_steps.dart';
import 'setup_services.dart';
import 'setup_widgets.dart';

/// 3 / 6 探す: pulses while scanning and moves on by itself as soon as a
/// ring shows up. After [timeout] it offers to try again.
class SearchScreen extends StatefulWidget {
  const SearchScreen({
    super.key,
    required this.flow,
    this.timeout = const Duration(seconds: 20),
    this.settle = const Duration(seconds: 2),
  });

  final RingSteps flow;
  final Duration timeout;

  /// How long to keep collecting after the first ring is seen.
  final Duration settle;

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
  Timer? _settle;
  bool _missing = false;

  /// The scan failed because Bluetooth is off.
  bool _off = false;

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
    if (MediaQuery.disableAnimationsOf(context) || _missing || _off) {
      _pulse.stop();
    } else if (!_pulse.isAnimating) {
      _pulse.repeat();
    }
  }

  void _scan() {
    _sub?.cancel();
    _timer?.cancel();
    List<FoundRing> seen = const [];
    void show() {
      if (!mounted || seen.isEmpty) return;
      _stop();
      widget.flow.found(context, seen);
    }

    // Rings answer one by one. Wait a moment after the first so that
    // the list is not just whichever ring answered fastest.
    _sub = widget.flow.rings.scan().listen(
      (list) {
        if (list.isEmpty || !mounted) return;
        final first = seen.isEmpty;
        seen = list;
        if (first) _settle = Timer(widget.settle, show);
      },
      onDone: show,
      onError: (Object e) {
        if (e is! BluetoothOffException || !mounted) return;
        _stop();
        setState(() => _off = true);
        _animate();
      },
    );
    _timer = Timer(widget.timeout, () {
      // A ring answered just before the end: show it, do not say
      // that nothing was found.
      if (seen.isNotEmpty) return show();
      _stop();
      setState(() => _missing = true);
      _animate();
    });
  }

  void _stop() {
    _sub?.cancel();
    _sub = null;
    _settle?.cancel();
    _timer?.cancel();
  }

  void _retry() {
    setState(() => _missing = _off = false);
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
      top: widget.flow.top(context),
      actions: [
        if (_missing || _off) ...[
          Pill('もう一度探す', onPressed: _retry),
          const SizedBox(height: 4),
          QuietButton('あとで', onPressed: () => widget.flow.skipRing(context)),
        ] else
          const SizedBox(height: 100),
      ],
      children: [
        widget.flow.heading(
          3,
          _off
              ? 'Bluetooth が\nオフです'
              : _missing
              ? 'リングが\n見つかりません'
              : 'リングを\n探しています',
          lead: _off
              ? 'スマホの Bluetooth をオンにしてください。'
              : '充電ケースから出して、スマホの近くに置いてください。',
        ),
        const Spacer(),
        Center(
          child: SizedBox(
            width: 220,
            height: 220,
            child: AnimatedBuilder(
              animation: _pulse,
              builder: (_, _) => CustomPaint(
                painter: _PulsePainter(_missing || _off ? 0 : _pulse.value),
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
