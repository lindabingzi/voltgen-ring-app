import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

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

class _WelcomeScreenState extends State<WelcomeScreen> {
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
            child: FractionallySizedBox(
              widthFactor: .95,
              child: AspectRatio(aspectRatio: 1, child: RingVideo()),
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

/// The R1, turning slowly: the same render as the design. The still
/// frame shows first, and stays when motion is reduced or the video
/// cannot play. The edges fade into the page like the prototype's mask.
class RingVideo extends StatefulWidget {
  const RingVideo({super.key});

  static const video = 'assets/ring-spin.mp4', still = 'assets/ring-spin.jpg';

  @override
  State<RingVideo> createState() => _RingVideoState();
}

class _RingVideoState extends State<RingVideo> {
  VideoPlayerController? _video;
  bool _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.disableAnimationsOf(context);
    if (still) {
      _video?.pause();
    } else if (_video == null) {
      _start();
    } else if (_ready) {
      _video!.play();
    }
  }

  Future<void> _start() async {
    final v = VideoPlayerController.asset(
      RingVideo.video,
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    _video = v;
    try {
      await v.initialize();
      await v.setLooping(true);
      await v.setVolume(0);
      if (!mounted) return;
      if (!MediaQuery.disableAnimationsOf(context)) await v.play();
      if (mounted) setState(() => _ready = true);
    } catch (_) {
      // No video on this platform: the still frame stays.
    }
  }

  @override
  void dispose() {
    _video?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (r) => const RadialGradient(
        colors: [Colors.white, Colors.white, Colors.transparent],
        stops: [0, .74, 1],
      ).createShader(r),
      // The design's brightness(1.1) contrast(1.15).
      child: ColorFiltered(
        colorFilter: const ColorFilter.matrix([
          1.265, 0, 0, 0, -19, //
          0, 1.265, 0, 0, -19, //
          0, 0, 1.265, 0, -19, //
          0, 0, 0, 1, 0,
        ]),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(RingVideo.still, fit: BoxFit.cover),
            if (_ready) VideoPlayer(_video!),
          ],
        ),
      ),
    ),
  );
}
