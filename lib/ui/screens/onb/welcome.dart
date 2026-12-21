import 'dart:ui' as ui;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../../theme/design_tokens.g.dart';
import '../../text.dart';
import '../../widgets/onb_parts.dart';
import '../../widgets/v_page.dart';

/// The night drawn under the ring on the welcome page (23:40 → 6:52).
const _flowPath =
    'M0.0,4 L6.8,4 L6.8,26 L41.0,26 L41.0,37 L85.5,37 L85.5,26 L112.9,26 L112.9,15 L140.2,15 L140.2,26 L174.4,26 L174.4,37 L198.4,37 L198.4,26 L232.6,26 L232.6,15 L266.8,15 L266.8,4 L273.6,4 L273.6,26 L307.8,26 L307.8,15 L338.6,15 L338.6,4 L342.0,4';

const _flowSvg =
    '<svg width="342" height="56" viewBox="0 0 342 56"><defs><linearGradient id="hg" x1="0" x2="1"><stop offset="0" stop-color="#6E6AF0" stop-opacity=".5"/><stop offset=".5" stop-color="#9C98FF"/><stop offset="1" stop-color="#64D2FF"/></linearGradient></defs><path d="$_flowPath" fill="none" stroke="url(#hg)" stroke-width="1.6" stroke-linejoin="round" stroke-linecap="round"/></svg>';

/// The poster's `filter: contrast(1.15) brightness(1.1)`.
const _posterFilter = ColorFilter.matrix([
  1.265, 0, 0, 0, -21.04, //
  0, 1.265, 0, 0, -21.04,
  0, 0, 1.265, 0, -21.04,
  0, 0, 0, 1, 0,
]);

/// Welcome page (design: Main, ようこそ).
class WelcomeView extends StatelessWidget {
  const WelcomeView({super.key, this.onOpen});

  /// Called with 'OnbLogin' for both はじめる and ログイン.
  final ValueChanged<String>? onOpen;

  @override
  Widget build(BuildContext context) {
    return VPage(
      color: DColors.cFF000000,
      child: CustomScrollView(
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Stack(
              children: [
                Positioned(
                  left: 10,
                  top: 95,
                  width: 370,
                  height: 370,
                  child: ExcludeSemantics(
                    child: ShaderMask(
                      blendMode: BlendMode.dstIn,
                      shaderCallback: (r) => const RadialGradient(
                        radius: 0.5,
                        colors: [DColors.cFF000000, DColors.c00000000],
                        stops: [0.74, 1],
                      ).createShader(r),
                      child: const ColorFiltered(
                        colorFilter: _posterFilter,
                        child: Image(
                          image: AssetImage('assets/ring-spin.jpg'),
                          width: 370,
                          height: 370,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  top: 305,
                  height: 240,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          DColors.c00000000,
                          DColors.cE6000000,
                          DColors.cFF000000,
                        ],
                        stops: [0, 0.4, 0.62],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 62, 24, 30),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Spacer(),
                      const _NightLine(),
                      const SizedBox(height: DSpace.s100),
                      CssText(
                        '眠りを、\nわかりやすく。',
                        textAlign: TextAlign.center,
                        style: DText.s32w700h42
                            .tint(DColors.cFFF5F5F7)
                            .copyWith(letterSpacing: 0.02 * 32),
                      ),
                      const SizedBox(height: DSpace.s12),
                      CssText(
                        'リングをつけて眠るだけ。\n毎朝、昨夜の眠りをひとことで伝えます。',
                        textAlign: TextAlign.center,
                        style: DText.s15w400h24.tint(DColors.cFFA1A1A6),
                      ),
                      const SizedBox(height: DSpace.s34),
                      OnbPill(
                        'はじめる',
                        tone: OnbPillTone.white,
                        onTap: () => onOpen?.call('OnbLogin'),
                      ),
                      const SizedBox(height: DSpace.s4),
                      OnbTextLink(
                        'ログインして記録を引き継ぐ',
                        color: DColors.cFF9A9AA2,
                        onTap: () => onOpen?.call('OnbLogin'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NightLine extends StatelessWidget {
  const _NightLine();

  @override
  Widget build(BuildContext context) {
    final times = DText.s11w400
        .tint(DColors.cFF6E6E73)
        .numeric
        .copyWith(letterSpacing: 0.04 * 11);
    return ExcludeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 56,
            child: FittedBox(
              fit: BoxFit.fill,
              child: SizedBox(
                width: 342,
                height: 56,
                child: Stack(
                  children: [
                    // SVG glow: feGaussianBlur(3) merged under the line.
                    ImageFiltered(
                      imageFilter: ui.ImageFilter.blur(sigmaX: 3, sigmaY: 3),
                      child: SvgPicture.string(_flowSvg),
                    ),
                    SvgPicture.string(_flowSvg),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: DSpace.s10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              CssText('23:40', style: times),
              CssText('6:52', style: times),
            ],
          ),
        ],
      ),
    );
  }
}
