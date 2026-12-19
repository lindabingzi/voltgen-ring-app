import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/tokens.dart';
import 'login_screen.dart';
import 'setup_flow.dart';
import 'setup_widgets.dart';

/// ようこそ: black page, a slowly turning ring, one line of promise.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key, required this.flow});
  final SetupFlow flow;

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  late final _spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _spin.stop();
    } else if (!_spin.isAnimating) {
      _spin.repeat();
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  void _login() {
    if (!onTop(context)) return;
    if (!widget.flow.login) return widget.flow.startWithoutLogin(context);
    Navigator.of(context).push(pushRoute<void>(LoginScreen(flow: widget.flow)));
  }

  @override
  Widget build(BuildContext context) {
    return SetupPage(
      dark: true,
      // One way in: a returning account is found after login.
      actions: [Pill('はじめる', style: PillStyle.light, onPressed: _login)],
      children: [
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: 1,
              child: AnimatedBuilder(
                animation: _spin,
                builder: (_, _) =>
                    CustomPaint(painter: _RingPainter(_spin.value)),
              ),
            ),
          ),
        ),
        const Text(
          '眠りを、\nわかりやすく。',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 32,
            height: 42 / 32,
            fontWeight: FontWeight.w700,
            letterSpacing: .6,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'リングをつけて眠るだけ。\n毎朝、昨夜の眠りをお伝えします。',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 15, height: 24 / 15, color: Tk.grey3),
        ),
        const SizedBox(height: 36),
      ],
    );
  }
}

/// A ring seen at an angle: a thick ellipse band with a highlight that
/// travels around it.
class _RingPainter extends CustomPainter {
  _RingPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final w = size.width * .62;
    final rect = Rect.fromCenter(center: c, width: w, height: w * .42);
    final band = size.width * .05;

    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = band
      ..color = Tk.heroTop;
    canvas.drawOval(rect, base);

    final a = t * 2 * math.pi;
    final shine = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = band
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        center: Alignment.center,
        transform: GradientRotation(a),
        colors: const [
          Colors.transparent,
          Tk.grey1,
          Colors.white,
          Tk.grey1,
          Colors.transparent,
        ],
        stops: const [0, .12, .2, .28, .45],
      ).createShader(rect);
    canvas.drawOval(rect, shine);

    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Tk.grey1.withValues(alpha: .5);
    canvas.drawOval(rect.inflate(band / 2), edge);
    canvas.drawOval(rect.deflate(band / 2), edge);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.t != t;
}
