import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../theme/design_tokens.g.dart';
import '../icons.dart';
import '../text.dart';
import 'sleep_flow.dart';

/// Date title and battery chip at the top of a tab root page.
class DateHeader extends StatelessWidget {
  const DateHeader({
    super.key,
    required this.date,
    this.battery,
    this.onBattery,
  });
  final String date;
  final int? battery;
  final VoidCallback? onBattery;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              date,
              maxLines: 1,
              style: DText.s15w700h26.css.tint(DColors.cFF0A0A0C),
            ),
          ),
        ),
        if (battery != null)
          GestureDetector(
            onTap: onBattery,
            child: Semantics(
              label: 'バッテリー $battery%',
              button: true,
              excludeSemantics: true,
              child: Container(
                height: 26,
                padding: const EdgeInsets.symmetric(horizontal: DSpace.s10),
                decoration: BoxDecoration(
                  color: DColors.cFFFFFFFF,
                  borderRadius: BorderRadius.circular(DRadius.r13),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const VIconView(
                      VIcon.battery,
                      size: 18,
                      color: DColors.cFF6E6E73,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '$battery%',
                      style: DText.s13w500.numeric.copyWith(
                        letterSpacing: 0,
                        color: DColors.cFF6E6E73,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// Last night on the home page: who watched, hours and minutes, one line, the
/// night as four lanes, and bed and wake times.
class SleepHeroCard extends StatelessWidget {
  const SleepHeroCard({
    super.key,
    required this.label,
    required this.hours,
    required this.minutes,
    required this.line,
    required this.parts,
    required this.bedtime,
    required this.wake,
    this.onTap,
  });
  final String label, line, bedtime, wake;
  final int hours, minutes;
  final List<FlowPart> parts;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final unit = DText.s19w500h64.copyWith(
      color: DColors.cFFC7C7CC,
      letterSpacing: 0,
    );
    final laneLabel = DText.s11w500h12.tint(DColors.cFFA9B8D6);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(DRadius.r28),
          gradient: const LinearGradient(
            // CSS 160deg
            begin: Alignment(-0.34, -0.94),
            end: Alignment(0.34, 0.94),
            colors: [DColors.cFF2F4C82, DColors.cFF1C2E5C],
          ),
        ),
        child: Stack(
          children: [
            const Positioned(
              right: -34,
              top: -38,
              width: 180,
              height: 180,
              child: _RingGlow(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 26, 24, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: DText.s13w600.tint(DColors.cFFC7C7CC)),
                  const SizedBox(height: 12),
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: '$hours'),
                        WidgetSpan(
                          alignment: PlaceholderAlignment.baseline,
                          baseline: TextBaseline.alphabetic,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(4, 0, 8, 0),
                            child: Text('時間', style: unit),
                          ),
                        ),
                        TextSpan(text: '$minutes'),
                        WidgetSpan(
                          alignment: PlaceholderAlignment.baseline,
                          baseline: TextBaseline.alphabetic,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(4, 0, 8, 0),
                            child: Text('分', style: unit),
                          ),
                        ),
                      ],
                    ),
                    style: DText.s60w600h64.numeric.css.tint(DColors.cFFFFFFFF),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    line,
                    style: DText.s19w600h27.css.tint(DColors.cFFFFFFFF),
                  ),
                  const SizedBox(height: 24),
                  ExcludeSemantics(
                    child: SizedBox(
                      height: 113,
                      child: Row(
                        children: [
                          SizedBox(
                            width: 36,
                            child: Stack(
                              children: [
                                for (final (i, t) in const [
                                  '覚醒',
                                  'レム',
                                  '浅い',
                                  '深い',
                                ].indexed)
                                  Positioned(
                                    top: 4 + 31.0 * i,
                                    left: 0,
                                    child: Text(t, style: laneLabel),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(child: SleepFlowChart(parts: parts)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.only(left: 42),
                    child: DefaultTextStyle.merge(
                      style: DText.s12w400.numeric.copyWith(
                        letterSpacing: 0.48,
                        color: DColors.cFFC7C7CC,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [Text(bedtime), Text(wake)],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The turning R1 behind the numbers (prototype: ring-spin video with
/// `mix-blend-mode: screen`, contrast(1.1) brightness(1.4) and a radial mask).
/// Shows the poster frame.
class _RingGlow extends StatefulWidget {
  const _RingGlow();
  static const image = AssetImage('assets/ring-spin.jpg');

  @override
  State<_RingGlow> createState() => _RingGlowState();
}

class _RingGlowState extends State<_RingGlow> {
  ImageStream? _stream;
  ImageInfo? _info;
  late final _listener = ImageStreamListener(
    (info, _) => setState(() => _info = info),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _stream?.removeListener(_listener);
    _stream = _RingGlow.image.resolve(createLocalImageConfiguration(context))
      ..addListener(_listener);
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      painter: _GlowPainter(_info?.image),
      size: Size.infinite,
    ),
  );
}

class _GlowPainter extends CustomPainter {
  _GlowPainter(this.image);
  final ui.Image? image;

  @override
  void paint(Canvas canvas, Size size) {
    final img = image;
    if (img == null) return;
    final r = Offset.zero & size;
    canvas.saveLayer(
      r,
      Paint()
        ..blendMode = BlendMode.screen
        ..color = DColors.cFF000000.withValues(alpha: 0.95),
    );
    canvas.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      r,
      Paint()
        ..filterQuality = FilterQuality.medium
        // contrast(1.1) then brightness(1.4)
        ..colorFilter = const ColorFilter.matrix([
          1.54, 0, 0, 0, -9.0, //
          0, 1.54, 0, 0, -9.0,
          0, 0, 1.54, 0, -9.0,
          0, 0, 0, 1, 0,
        ]),
    );
    canvas.drawRect(
      r,
      Paint()
        ..blendMode = BlendMode.dstIn
        ..shader = const RadialGradient(
          colors: [DColors.cFF000000, DColors.cFF000000, DColors.c00000000],
          stops: [0, 0.74, 1],
          radius: 0.5,
        ).createShader(r),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GlowPainter old) => old.image != image;
}

class Metric {
  const Metric(this.label, this.dot, this.value, this.unit, {this.onTap});
  final String label, value, unit;
  final Color dot;
  final VoidCallback? onTap;
}

/// Three numbers side by side in one white card.
class MetricTrio extends StatelessWidget {
  const MetricTrio({super.key, required this.metrics});
  final List<Metric> metrics;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 4),
    decoration: BoxDecoration(
      color: DColors.cFFFFFFFF,
      borderRadius: BorderRadius.circular(DRadius.r20),
    ),
    child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, m) in metrics.indexed)
            Expanded(
              child: GestureDetector(
                onTap: m.onTap,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 2,
                    horizontal: 12,
                  ),
                  decoration: i == 0
                      ? null
                      : const BoxDecoration(
                          border: Border(
                            left: BorderSide(
                              color: DColors.cFFE8E8ED,
                              width: 0.5,
                            ),
                          ),
                        ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: m.dot,
                              borderRadius: BorderRadius.circular(DRadius.r3),
                            ),
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              m.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: DText.s12w600h16.css.tint(
                                DColors.cFF6E6E73,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text.rich(
                        TextSpan(
                          text: m.value,
                          children: [
                            WidgetSpan(
                              alignment: PlaceholderAlignment.baseline,
                              baseline: TextBaseline.alphabetic,
                              child: Padding(
                                padding: const EdgeInsets.only(left: 2),
                                child: Text(
                                  m.unit,
                                  style: DText.s13w600.copyWith(
                                    height: 32 / 13,
                                    letterSpacing: 0,
                                    color: DColors.cFF6E6E73,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        maxLines: 1,
                        style: DText.s27w600h32.numeric.css.tint(
                          DColors.cFF0A0A0C,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

/// A 60-high white row: title, a short line, chevron.
class SummaryRow extends StatelessWidget {
  const SummaryRow({
    super.key,
    required this.title,
    required this.line,
    this.onTap,
  });
  final String title, line;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        color: DColors.cFFFFFFFF,
        borderRadius: BorderRadius.circular(DRadius.r20),
      ),
      child: Row(
        children: [
          Text(title, style: DText.s15w600.tint(DColors.cFF0A0A0C)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              line,
              maxLines: 1,
              style: DText.s13w400.tint(DColors.cFF6E6E73),
            ),
          ),
          const SizedBox(width: 10),
          const VIconView(VIcon.chevron, size: 16, color: DColors.cFFC7C7CC),
        ],
      ),
    ),
  );
}
