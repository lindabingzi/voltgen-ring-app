import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../../theme/design_tokens.g.dart';
import '../../text.dart';
import '../../widgets/mv_parts.dart';

/// The prototype's seeded random numbers (mulberry32), so the dots sit where
/// the design has them.
double Function() _mulberry32(int seed) {
  var s = seed;
  int imul(int a, int b) => (a * b) & 0xFFFFFFFF;
  return () {
    s = (s + 0x6D2B79F5) & 0xFFFFFFFF;
    var x = imul(s ^ (s >>> 15), 1 | s);
    x = ((x + imul(x ^ (x >>> 7), 61 | x)) & 0xFFFFFFFF) ^ x;
    return ((x ^ (x >>> 14)) & 0xFFFFFFFF) / 4294967296;
  };
}

/// One light dot, in prototype coordinates.
class RelaxDot {
  RelaxDot(this.x, this.y, this.warm);
  final double x, y;
  final bool warm;
}

/// Loose dots drifting on the RelaxStart card (342 x 184).
class _LooseDots {
  _LooseDots() {
    final rnd = _mulberry32(1217);
    for (var i = 0; i < 90; i++) {
      _p.add([
        14 + rnd() * 314,
        14 + rnd() * 156,
        0.08 + rnd() * 0.18,
        0.08 + rnd() * 0.18,
        rnd() * 6.283,
        rnd() * 6.283,
        8 + rnd() * 14,
        rnd() < 0.18 ? 1 : 0,
      ]);
    }
  }
  final _p = <List<double>>[];
  static final instance = _LooseDots();

  List<RelaxDot> at(double t) => [
    for (final p in _p)
      RelaxDot(
        p[0] + math.sin(t * p[2] * 6.283 + p[4]) * p[6],
        p[1] + math.cos(t * p[3] * 6.283 + p[5]) * p[6] * 0.6,
        p[7] == 1,
      ),
  ];
}

/// 「光の粒」: 170 dots that drift during the 3 s countdown, then gather into
/// a flock that grows and shrinks with the breath, slowing from 3 s / 3 s to
/// 5.5 s / 5.5 s over 55 s. Every value is a function of the time [t] since
/// the session opened, so a given time always looks the same.
class RelaxField {
  RelaxField._() {
    final rnd = _mulberry32(20261217);
    for (var i = 0; i < 170; i++) {
      _p.add([
        rnd() * 6.283, // a
        rnd(), // r
        0.2 + rnd() * 0.6, // s
        rnd() < 0.18 ? 1 : 0, // warm
        20 + rnd() * 350, // bx
        150 + rnd() * 520, // by
        0.08 + rnd() * 0.18, // s1
        0.08 + rnd() * 0.18, // s2
        rnd() * 6.283, // p1
        rnd() * 6.283, // p2
        10 + rnd() * 18, // amp
      ]);
    }
  }
  static final instance = RelaxField._();
  final _p = <List<double>>[];

  static const countdown = 3.0;

  /// How fast the dots turn, integrated over time.
  static double _turn(double t) {
    if (t <= countdown) return 0.85 * t;
    final ts = t - countdown;
    final cycles = (ts / 70).floor();
    final c = ts - cycles * 70;
    final inCycle = c <= 55
        ? 0.85 * c - 0.6 * c * c / 110
        : 0.85 * 55 - 0.6 * 55 * 55 / 110 + 0.25 * (c - 55);
    return 0.85 * countdown + cycles * 34 + inCycle;
  }

  /// Breath phase 0..1 (0 = out, 0.5 = in).
  static double phase(double t) {
    if (t <= countdown) return 0;
    final ts = t - countdown;
    final full = 11 * math.log(11 / 6) + 15 / 11;
    final cycles = (ts / 70).floor();
    final c = ts - cycles * 70;
    final inCycle = c <= 55
        ? 11 * math.log((6 + 5 * c / 55) / 6)
        : 11 * math.log(11 / 6) + (c - 55) / 11;
    final ph = cycles * full + inCycle;
    return ph - ph.floorToDouble();
  }

  static double _jit(double t) {
    final ts = math.max(0.0, t - countdown) % 70;
    return 1 - math.min(ts / 55, 1);
  }

  /// すって / はいて.
  static String cue(double t) => phase(t) < 0.5 ? 'すって' : 'はいて';

  static double cueOpacity(double t) {
    if (t < countdown) return 0;
    final ph = phase(t);
    final edge = math.min((ph - 0.5).abs(), math.min(ph, 1 - ph));
    return math.min(1.0, edge * 8) * math.min(1.0, t - countdown);
  }

  /// Dots at [t]; [hold] 0..1 pulls them towards [focus] (finger down).
  List<RelaxDot> at(
    double t, {
    double hold = 0,
    Offset focus = const Offset(195, 380),
  }) {
    final jit = _jit(t), b = (1 - math.cos(phase(t) * 2 * math.pi)) / 2;
    final gg = ((t - countdown) / 1.8).clamp(0.0, 1.0);
    final g = gg * gg * (3 - 2 * gg);
    final ease = hold * hold * (3 - 2 * hold);
    const cx = 195.0;
    final cy = 380 - b * 76, big = 43 + (1 - b) * 119;
    final turn = _turn(t);
    return [
      for (final p in _p)
        () {
          final a = p[0] + p[2] * turn;
          final rr =
              big * (0.35 + 0.65 * p[1]) +
              math.sin(t * 1.7 + a * 3) * (6.5 + jit * 28);
          final lx = p[4] + math.sin(t * p[6] * 6.283 + p[8]) * p[10];
          final ly = p[5] + math.cos(t * p[7] * 6.283 + p[9]) * p[10] * 0.6;
          final ox = lx + (cx + math.cos(a) * rr - lx) * g;
          final oy = ly + (cy + math.sin(a) * rr * 0.8 - ly) * g;
          final fr = (18 + (1 - b) * 34) * (0.35 + 0.65 * p[1]);
          final tx = focus.dx + math.cos(a) * fr;
          final ty = focus.dy + math.sin(a) * fr * 0.8;
          return RelaxDot(
            ox + (tx - ox) * ease,
            oy + (ty - oy) * ease,
            p[3] == 1,
          );
        }(),
    ];
  }
}

class _DotsPainter extends CustomPainter {
  _DotsPainter(
    this.dots, {
    required this.small,
    required this.width,
    required this.look,
  });
  final MvLook look;
  final List<RelaxDot> dots;
  final bool small;

  /// Width of the prototype's drawing; scaled to the real width.
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / width);
    final warm = Paint()..color = look.warm.withValues(alpha: 0.95);
    final cool = Paint()..color = look.cool.withValues(alpha: 0.75);
    for (final d in dots) {
      // The prototype rounds positions to 0.1.
      final o = Offset(
        (d.x * 10).roundToDouble() / 10,
        (d.y * 10).roundToDouble() / 10,
      );
      final r = small ? (d.warm ? 2.2 : 1.6) : (d.warm ? 3.4 : 2.4);
      canvas.drawCircle(o, r, d.warm ? warm : cool);
    }
  }

  @override
  bool shouldRepaint(_DotsPainter old) => true;
}

/// Choosing the length (design: RelaxStart).
class RelaxStartView extends StatefulWidget {
  const RelaxStartView({
    super.key,
    required this.watcher,
    this.time = 0.98,
    this.animate = false,
    this.onBack,
    this.onStart,
    this.initialMinutes = 3,
    this.female = false,
  });
  final String watcher;

  /// Seconds into the drift of the card's dots (fixed unless [animate]).
  final double time;
  final bool animate;
  final VoidCallback? onBack;

  /// はじめる with the chosen minutes (design: RelaxSession).
  final ValueChanged<int>? onStart;
  final int initialMinutes;

  /// Female look (F* design screens).
  final bool female;

  @override
  State<RelaxStartView> createState() => _RelaxStartViewState();
}

class _RelaxStartViewState extends State<RelaxStartView>
    with SingleTickerProviderStateMixin {
  late int _minutes = widget.initialMinutes;
  late double _t = widget.time;
  Ticker? _ticker;

  @override
  void initState() {
    super.initState();
    if (widget.animate) {
      _ticker = createTicker(
        (d) => setState(() => _t = widget.time + d.inMicroseconds / 1e6),
      )..start();
    }
  }

  @override
  void dispose() {
    _ticker?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final k = MvLook.pick(widget.female);
    return MvLookScope(
      look: k,
      child: MvPage(
        color: k.bg,
        padding: EdgeInsets.fromLTRB(24, 56, 24, 30),
        children: [
          SizedBox(
            height: 44,
            child: Align(
              alignment: Alignment.centerLeft,
              child: MvRoundButton(onTap: widget.onBack),
            ),
          ),
          SizedBox(height: 20),
          Text('運動＆休憩', style: DText.s13w600h18.tint(k.dim)),
          SizedBox(height: 10),
          Semantics(
            header: true,
            child: Text('リラックスの時間', style: DText.s28w700h36.tint(k.ink)),
          ),
          SizedBox(height: 10),
          Text(
            k.say(
              '光の粒をながめながら、ゆっくり息をします。はじめは速め、だんだんゆっくりになります。',
              '光の粒をながめながら、ゆっくり息をしよう。はじめは速め、だんだんゆっくりになるよ。',
            ),
            style: DText.s15w400h23.tint(k.dim),
          ),
          SizedBox(height: 14),
          Semantics(
            label: '光の粒が、ゆらゆらと漂う',
            child: Container(
              height: 184,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(DRadius.r28),
                gradient: LinearGradient(
                  begin: Alignment(-0.34, -0.94),
                  end: Alignment(0.34, 0.94),
                  colors: [k.relaxTop, k.relaxBottom],
                ),
              ),
              child: CustomPaint(
                painter: _DotsPainter(
                  _LooseDots.instance.at(_t),
                  small: true,
                  look: k,
                  width: 342,
                ),
              ),
            ),
          ),
          SizedBox(height: 18),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 4),
            child: Text('時間', style: DText.s13w600.tint(k.dim)),
          ),
          SizedBox(height: 8),
          Row(
            children: [
              for (final (i, m) in [1, 3, 5].indexed) ...[
                if (i > 0) SizedBox(width: 8),
                Expanded(
                  child: Semantics(
                    inMutuallyExclusiveGroup: true,
                    checked: m == _minutes,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(() => _minutes = m),
                      child: Container(
                        height: 48,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: m == _minutes ? k.primary : DColors.cFFFFFFFF,
                          borderRadius: BorderRadius.circular(DRadius.r16),
                        ),
                        child: Text(
                          '$m 分',
                          style: DText.s16w600.tint(
                            m == _minutes ? DColors.cFFFFFFFF : k.primary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          SizedBox(height: 14),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: DColors.cFFFFFFFF,
              borderRadius: BorderRadius.circular(DRadius.r18),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.only(top: 1),
                  child: MvIcon(
                    MvIcons.heartThin,
                    size: 20,
                    color: k.relaxHeart,
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    k.say(
                      '${widget.watcher}が心拍と HRV を見守ります。終わったあとに、はじめとの変化をお知らせします。',
                      '${widget.watcher}が心拍と HRV を見守るね。終わったら、はじめとの変化を教えるよ。',
                    ),
                    style: DText.s14w400h21.tint(DColors.cFF3A3A3C),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 14),
          Expanded(child: SizedBox()),
          SizedBox(height: 14),
          Text(
            '気分が悪くなったら、すぐにやめてください。',
            textAlign: TextAlign.center,
            style: DText.s12w400h18.tint(k.dim),
          ),
          SizedBox(height: 14),
          MvPrimaryButton('はじめる', onTap: () => widget.onStart?.call(_minutes)),
        ],
      ),
    );
  }
}

/// The breathing session (design: RelaxSession). [time] is seconds since the
/// session opened; the first 3 s count down.
class RelaxSessionView extends StatelessWidget {
  const RelaxSessionView({
    super.key,
    required this.minutes,
    required this.time,
    this.hold = 0,
    this.focus = const Offset(195, 380),
    this.onEnd,
    this.onHoldStart,
    this.onHoldMove,
    this.onHoldEnd,
    this.female = false,
  });

  /// Female look (F* design screens).
  final bool female;
  final int minutes;
  final double time;

  /// 0..1 how far the dots have gathered under the finger at [focus].
  final double hold;
  final Offset focus;

  /// おわる (design: RelaxResult).
  final VoidCallback? onEnd;
  final ValueChanged<Offset>? onHoldStart, onHoldMove;
  final VoidCallback? onHoldEnd;

  @override
  Widget build(BuildContext context) {
    final k = MvLook.pick(female);
    final t = time;
    final counting = t < RelaxField.countdown;
    final rem = math.max(
      0,
      minutes * 60 - math.max(0, t - RelaxField.countdown).floor(),
    );
    return MvLookScope(
      look: k,
      child: LayoutBuilder(
        builder: (context, box) {
          // Touch area in prototype coordinates: 130 from the top, 170 from
          // the bottom of 844.
          Offset toField(Offset local) => Offset(
            local.dx * 390 / box.maxWidth,
            130 + local.dy * 544 / math.max(1, box.maxHeight - 300),
          );
          return MvText(
            child: ColoredBox(
              color: k.relaxBottom,
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: box.maxHeight * 0.42,
                    child: ColoredBox(color: k.relaxLow),
                  ),
                  Positioned.fill(
                    child: Semantics(
                      label: '光の粒が、呼吸にあわせて集まり、ほどける',
                      child: CustomPaint(
                        painter: _DotsPainter(
                          RelaxField.instance.at(t, hold: hold, focus: focus),
                          small: false,
                          look: k,
                          width: 390,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 130,
                    bottom: 170,
                    child: Semantics(
                      label: '指をあてると、光が集まります',
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onPanDown: (d) =>
                            onHoldStart?.call(toField(d.localPosition)),
                        onPanUpdate: (d) =>
                            onHoldMove?.call(toField(d.localPosition)),
                        onPanEnd: (_) => onHoldEnd?.call(),
                        onPanCancel: () => onHoldEnd?.call(),
                      ),
                    ),
                  ),
                  if (counting)
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 300,
                      child: IgnorePointer(
                        child: Semantics(
                          liveRegion: true,
                          child: Column(
                            children: [
                              Text(
                                'まもなくはじまります',
                                style: DText.s15w600h22.tint(k.cool),
                              ),
                              SizedBox(height: 6),
                              Text(
                                '${3 - t.floor()}',
                                style: mvNum(DText.s80w600h88)
                                    .tint(DColors.cFFFFFFFF),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  Positioned.fill(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(24, 70, 24, 40),
                      child: Column(
                        children: [
                          Text(
                            'リラックスの時間',
                            style: DText.s13w600h18.tint(k.cool),
                          ),
                          SizedBox(height: 4),
                          Text(
                            mvClock(Duration(seconds: rem)),
                            style: mvNum(DText.s17w600h22)
                                .tint(DColors.cFFFFFFFF),
                          ),
                          Spacer(),
                          Semantics(
                            liveRegion: true,
                            child: Opacity(
                              opacity: RelaxField.cueOpacity(t),
                              child: Text(
                                RelaxField.cue(t),
                                style: DText.s24w600h32.tint(DColors.cFFFFFFFF),
                              ),
                            ),
                          ),
                          SizedBox(height: 36),
                          MvButton(
                            'おわる',
                            height: 44,
                            padding: EdgeInsets.symmetric(horizontal: 28),
                            foreground: k.cool,
                            border: k.relaxBorder,
                            style: DText.s15w500,
                            onTap: onEnd,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Runs a session: time, breath, finger hold; ends by itself.
class RelaxSessionFlow extends StatefulWidget {
  const RelaxSessionFlow({
    super.key,
    required this.minutes,
    this.onEnd,
    this.female = false,
  });

  /// Female look (F* design screens).
  final bool female;
  final int minutes;

  /// Called when the time is up or おわる is tapped.
  final VoidCallback? onEnd;

  @override
  State<RelaxSessionFlow> createState() => _RelaxSessionFlowState();
}

class _RelaxSessionFlowState extends State<RelaxSessionFlow>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;
  double _t = 0, _k = 0;
  bool _held = false, _done = false;
  Offset _focus = const Offset(195, 380);

  void _tick(Duration d) {
    final dt = math.min((d - _last).inMicroseconds / 1e6, 0.1);
    _last = d;
    setState(() {
      _t = d.inMicroseconds / 1e6;
      _k = _held ? math.min(1, _k + dt / 1.2) : math.max(0, _k - dt / 2.5);
    });
    if (!_done && _t >= RelaxField.countdown + widget.minutes * 60) _end();
  }

  @override
  void initState() {
    super.initState();
    _ticker.start();
  }

  void _end() {
    _done = true;
    _ticker.stop();
    widget.onEnd?.call();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RelaxSessionView(
      female: widget.female,
      minutes: widget.minutes,
      time: _t,
      hold: _k,
      focus: _focus,
      onEnd: _done ? null : _end,
      onHoldStart: (o) => setState(() {
        _held = true;
        _focus = o;
      }),
      onHoldMove: (o) => setState(() => _focus = o),
      onHoldEnd: () => setState(() => _held = false),
    );
  }
}

/// One before / after value of RelaxResult.
class RelaxChange {
  const RelaxChange({
    required this.label,
    required this.from,
    required this.to,
    required this.unit,
    required this.scale,
  });
  final String label, unit;
  final int from, to;

  /// The value of a full bar.
  final int scale;
}

/// After the session (design: RelaxResult).
class RelaxResultData {
  const RelaxResultData({
    required this.minutes,
    required this.line,
    required this.heart,
    required this.hrv,
  });
  final int minutes;
  final String line;
  final RelaxChange heart, hrv;
}

class RelaxResultView extends StatelessWidget {
  const RelaxResultView({
    super.key,
    required this.data,
    this.onClose,
    this.onAgain,
    this.female = false,
  });

  /// Female look (F* design screens).
  final bool female;
  final RelaxResultData data;

  /// とじる (design: Sport).
  final VoidCallback? onClose;

  /// もう一度 (design: RelaxStart).
  final VoidCallback? onAgain;

  Widget _bar(MvLook k, String label, double f, Color c) => Row(
    children: [
      SizedBox(width: 44, child: Text(label, style: DText.s12w400.tint(k.dim))),
      SizedBox(width: 10),
      Expanded(
        child: Container(
          height: 8,
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(
            color: DColors.cFFF0F0F3,
            borderRadius: BorderRadius.circular(DRadius.r4),
          ),
          child: FractionallySizedBox(
            widthFactor: f.clamp(0, 1),
            child: Container(
              decoration: BoxDecoration(
                color: c,
                borderRadius: BorderRadius.circular(DRadius.r4),
              ),
            ),
          ),
        ),
      ),
    ],
  );

  Widget _card(MvLook k, RelaxChange c, Color dot) {
    final diff = c.to - c.from;
    final num = DText.s30w600h34.numeric.css.tint(k.ink);
    final line = num.fontSize! * num.height!;
    TextStyle unit(TextStyle s) => s.copyWith(
      height: line / s.fontSize!,
      letterSpacing: 0,
      leadingDistribution: TextLeadingDistribution.even,
    );
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        color: DColors.cFFFFFFFF,
        borderRadius: BorderRadius.circular(DRadius.r20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: MvDotLabel(c.label, color: dot)),
              Text(
                '${diff.abs()} ${diff < 0 ? k.say('下がりました', '下がったよ') : k.say('上がりました', '上がったよ')}',
                style: DText.s13w600.tint(k.accent),
              ),
            ],
          ),
          SizedBox(height: 12),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: '${c.from}'),
                WidgetSpan(
                  alignment: PlaceholderAlignment.baseline,
                  baseline: TextBaseline.alphabetic,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      '→',
                      style: unit(DText.s18w600h34).tint(DColors.cFFA1A1A6),
                    ),
                  ),
                ),
                TextSpan(text: '${c.to}'),
                WidgetSpan(
                  alignment: PlaceholderAlignment.baseline,
                  baseline: TextBaseline.alphabetic,
                  child: Padding(
                    padding: EdgeInsets.only(left: 4),
                    child: Text(c.unit, style: unit(DText.s13w600).tint(k.dim)),
                  ),
                ),
              ],
            ),
            maxLines: 1,
            style: num,
          ),
          SizedBox(height: 12),
          _bar(k, 'はじめ', c.from / c.scale, DColors.cFFC7C7CC),
          SizedBox(height: 6),
          _bar(k, 'おわり', c.to / c.scale, k.relaxBar),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final k = MvLook.pick(female);
    return MvLookScope(
      look: k,
      child: MvPage(
        color: k.bg,
        padding: EdgeInsets.fromLTRB(24, 62, 24, 30),
        children: [
          SizedBox(height: 24),
          Text(
            'リラックスの時間 ・ ${data.minutes} 分',
            style: DText.s13w600h18.tint(k.dim),
          ),
          SizedBox(height: 10),
          Semantics(
            header: true,
            child: Text(
              k.say('おつかれさまでした', 'おつかれさま'),
              style: DText.s28w700h36.tint(k.ink),
            ),
          ),
          SizedBox(height: 10),
          Text(data.line, style: DText.s15w400h23.tint(k.dim)),
          SizedBox(height: 14),
          _card(k, data.heart, DColors.cFFE5484D),
          SizedBox(height: 14),
          _card(k, data.hrv, DColors.cFF7A5AE0),
          SizedBox(height: 14),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              '数値は目安です。HRV が高いほど、からだがゆったりしている傾向があります。',
              style: DText.s12w400h18.tint(k.dim),
            ),
          ),
          SizedBox(height: 14),
          Expanded(child: SizedBox()),
          SizedBox(height: 14),
          MvPrimaryButton('とじる', onTap: onClose),
          SizedBox(height: 6),
          MvTextButton('もう一度', onTap: onAgain),
        ],
      ),
    );
  }
}
