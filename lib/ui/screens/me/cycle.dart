import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../theme/design_tokens.g.dart';
import '../../../theme/tokens.dart';
import '../../css.dart';
import '../../text.dart' hide CssText, CssLine, CssRun;
import '../../widgets/me_icons.dart';
import '../../widgets/me_settings.dart';

/// 生理周期 (design: Cycle).
class CycleData {
  const CycleData({
    required this.phase,
    required this.day,
    required this.line,
    required this.next,
    required this.phaseEnds,
    required this.phaseOpacity,
    required this.today,
    required this.periodDays,
    required this.predictedDays,
    required this.cycleLength,
    required this.periodLength,
    this.hideOnHome = false,
    this.lockOnOpen = false,
    this.spottedDays = const {},
  });

  /// 生理のあと
  final String phase;

  /// Day of the cycle (11 → 11日目).
  final int day;

  /// 体が軽く感じやすいころだよ。 / 次の生理は 12月30日ごろ
  final String line, next;

  /// Cycle days where each ring phase ends (the last is the cycle length),
  /// and how strongly each phase is drawn.
  final List<int> phaseEnds;
  final List<double> phaseOpacity;
  final DateTime today;
  final Set<DateTime> periodDays, predictedDays;

  /// Days of light bleeding (少量の出血): a record only, not a period.
  final Set<DateTime> spottedDays;
  final int cycleLength, periodLength;
  final bool hideOnHome, lockOnOpen;
}

class CycleView extends StatefulWidget {
  const CycleView({
    super.key,
    required this.data,
    this.onBack,
    this.onPeriodToday,
    this.onDay,
    this.onChanged,
  });
  final CycleData data;
  final VoidCallback? onBack;

  /// 今日、生理がきた
  final ValueChanged<DateTime>? onPeriodToday;

  /// A past day or today was tapped and set to [mark] (a day ahead cannot
  /// be recorded).
  final void Function(DateTime day, CycleMark mark)? onDay;

  /// A setting changed: cycleLength / periodLength (int), hideOnHome /
  /// lockOnOpen (bool).
  final void Function(String key, Object value)? onChanged;

  @override
  State<CycleView> createState() => _CycleViewState();
}

class _CycleViewState extends State<CycleView> {
  late DateTime _month = DateTime(
    widget.data.today.year,
    widget.data.today.month,
  );
  late int _cycle = widget.data.cycleLength;
  late int _period = widget.data.periodLength;
  late bool _hide = widget.data.hideOnHome;
  late bool _lock = widget.data.lockOnOpen;
  late final Set<DateTime> _periodDays = {...widget.data.periodDays};
  late final Set<DateTime> _spotted = {...widget.data.spottedDays};

  Future<void> _pickDay(DateTime day) async {
    final now = _periodDays.contains(day)
        ? CycleMark.period
        : _spotted.contains(day)
        ? CycleMark.spotting
        : CycleMark.none;
    final mark = await showModalBottomSheet<CycleMark>(
      context: context,
      backgroundColor: DColors.c00000000,
      builder: (_) => _DaySheet(day: day, current: now),
    );
    if (mark == null || mark == now || !mounted) return;
    setState(() {
      _periodDays.remove(day);
      _spotted.remove(day);
      if (mark == CycleMark.period) _periodDays.add(day);
      if (mark == CycleMark.spotting) _spotted.add(day);
    });
    widget.onDay?.call(day, mark);
  }

  void _set(String key, Object v, VoidCallback f) {
    setState(f);
    widget.onChanged?.call(key, v);
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    return MePage(
      title: '生理周期',
      gap: 10,
      female: true,
      onBack: widget.onBack,
      children: [
        _Hero(data: d),
        _Calendar(
          month: _month,
          today: d.today,
          periodDays: _periodDays,
          spottedDays: _spotted,
          predictedDays: d.predictedDays,
          onMonth: (m) => setState(() => _month = m),
          onDay: widget.onDay == null ? null : _pickDay,
        ),
        MePillButton(
          label: '今日、生理がきた',
          background: DColors.cFF3D2438,
          color: DColors.cFFFFFFFF,
          style: DText.s16w700,
          onTap: () {
            final t = DateTime(d.today.year, d.today.month, d.today.day);
            setState(() {
              _periodDays.add(t);
              _spotted.remove(t);
            });
            widget.onPeriodToday?.call(t);
          },
        ),
        // The prototype's empty spacer: one more gap.
        const SizedBox.shrink(),
        _Card(
          rows: [
            _Stepper(
              label: '周期',
              value: _cycle,
              min: 21,
              max: 45,
              onChanged: (v) => _set('cycleLength', v, () => _cycle = v),
            ),
            _Stepper(
              label: '生理の日数',
              value: _period,
              min: 2,
              max: 10,
              onChanged: (v) => _set('periodLength', v, () => _period = v),
            ),
          ],
        ),
        _Card(
          rows: [
            _ToggleRow(
              label: 'ホームで内容を隠す',
              value: _hide,
              onChanged: (v) => _set('hideOnHome', v, () => _hide = v),
            ),
            _ToggleRow(
              label: '開くときにロック',
              value: _lock,
              onChanged: (v) => _set('lockOnOpen', v, () => _lock = v),
            ),
          ],
        ),
        const MeNote('日にちは目安だよ。', strong: true),
      ],
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.data});
  final CycleData data;

  @override
  Widget build(BuildContext context) {
    final unit = DText.s14w400.copyWith(
      height: 60 / 14,
      letterSpacing: 0,
      leadingDistribution: TextLeadingDistribution.even,
      color: DColors.cFF7B6A70,
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 28, 22, 24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(DRadius.r32),
        // CSS 135deg on a 358 × 318 box.
        gradient: const LinearGradient(
          begin: Alignment(-0.944, -1.063),
          end: Alignment(0.944, 1.063),
          colors: [DColors.cFFFFFFFF, DColors.cFFFCEFF2],
        ),
        boxShadow: const [
          BoxShadow(
            color: DColors.c14A63D55,
            offset: Offset(0, 8),
            blurRadius: 19.9,
          ),
        ],
      ),
      child: Column(
        children: [
          SizedBox(
            width: 196,
            height: 196,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _CyclePainter(
                      ends: data.phaseEnds,
                      opacity: data.phaseOpacity,
                      // The marker sits mid-day.
                      at: data.day - 0.5,
                    ),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CssText(
                      data.phase,
                      style: DText.s12w700h16.css.tint(DColors.cFFA63D55),
                    ),
                    CssInline([
                      CssRun(
                        '${data.day}',
                        style: DText.s52w600h60.numeric.css.tint(
                          DColors.cFF33262B,
                        ),
                      ),
                      CssRun(
                        '日目',
                        style: unit,
                        padding: const EdgeInsets.only(left: 6),
                      ),
                    ]),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          CssText(
            data.line,
            textAlign: TextAlign.center,
            style: DText.s16w600h24.css.tint(DColors.cFF33262B),
          ),
          const SizedBox(height: 6),
          CssText(
            data.next,
            textAlign: TextAlign.center,
            style: DText.s13w400h18.css.tint(DColors.cFF7B6A70),
          ),
        ],
      ),
    );
  }
}

/// Phase arcs on a 196 ring (r 89, stroke 9) and the today marker.
class _CyclePainter extends CustomPainter {
  _CyclePainter({required this.ends, required this.opacity, required this.at});
  final List<int> ends;
  final List<double> opacity;
  final double at;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    const r = 89.0;
    final total = ends.last.toDouble();
    // 8 px of ring left free on each side of a phase boundary.
    const pad = 8 / r;
    double angle(double day) => -math.pi / 2 + day / total * 2 * math.pi;
    final rect = Rect.fromCircle(center: c, radius: r);
    var start = 0;
    for (final (i, end) in ends.indexed) {
      final a0 = angle(start.toDouble()) + pad;
      final a1 = angle(end.toDouble()) - pad;
      canvas.drawArc(
        rect,
        a0,
        a1 - a0,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9
          ..strokeCap = StrokeCap.round
          ..color = DColors.cFFE5788F.withValues(alpha: opacity[i]),
      );
      start = end;
    }
    final a = angle(at);
    final p = c + Offset(math.cos(a), math.sin(a)) * r;
    canvas
      ..drawCircle(
        p,
        12,
        Paint()
          ..color = DColors.cFFA63D55.withValues(alpha: 0.18)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      )
      ..drawCircle(p, 9, Paint()..color = DColors.cFFFFFFFF)
      ..drawCircle(p, 5, Paint()..color = DColors.cFFA63D55);
  }

  @override
  bool shouldRepaint(_CyclePainter old) =>
      old.at != at || old.ends != ends || old.opacity != opacity;
}

class _Calendar extends StatelessWidget {
  const _Calendar({
    required this.month,
    required this.today,
    required this.periodDays,
    required this.predictedDays,
    required this.onMonth,
    this.spottedDays = const {},
    this.onDay,
  });
  final DateTime month, today;
  final Set<DateTime> periodDays, predictedDays, spottedDays;
  final ValueChanged<DateTime> onMonth;
  final ValueChanged<DateTime>? onDay;

  static const _weekdays = ['日', '月', '火', '水', '木', '金', '土'];

  Widget _arrow(MeIcon icon, String label, int delta) => Semantics(
    button: true,
    label: label,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onMonth(DateTime(month.year, month.month + delta)),
      child: SizedBox(
        width: 44,
        height: 40,
        child: Center(
          child: MeIconView(icon, size: 20, color: DColors.cFF7B6A70),
        ),
      ),
    ),
  );

  Widget _day(int n) {
    final date = DateTime(month.year, month.month, n);
    final t = DateTime(today.year, today.month, today.day);
    final period = periodDays.contains(date);
    final predicted = !period && predictedDays.contains(date);
    final isToday = date == t;
    final future = date.isAfter(t);
    var style = DText.s14w400.numeric.tint(DColors.cFF33262B);
    Color? fill;
    Border? border;
    if (period) {
      fill = DColors.cFFE5788F;
      style = style.copyWith(
        color: DColors.cFFFFFFFF,
        fontWeight: FontWeight.w700,
        fontVariations: const [FontVariation.weight(700)],
      );
    } else if (predicted) {
      fill = DColors.c29E5788F;
      style = style.tint(DColors.cFFA63D55);
    } else if (isToday) {
      border = Border.all(color: DColors.cFF3D2438, width: cssBorder(1.5));
      style = style.copyWith(
        fontWeight: FontWeight.w700,
        fontVariations: const [FontVariation.weight(700)],
      );
    } else if (future) {
      style = style.tint(DColors.cFFA89AA0);
    }
    final spotted = !period && spottedDays.contains(date);
    final cell = SizedBox(
      height: 42,
      child: Center(
        child: Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: fill,
            border: border,
            borderRadius: BorderRadius.circular(DRadius.r17),
          ),
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              CssText('$n', maxLines: 1, softWrap: false, style: style),
              // 少量の出血: a small dot under the number.
              if (spotted)
                Positioned(
                  bottom: 3,
                  child: Container(
                    width: 4,
                    height: 4,
                    decoration: BoxDecoration(
                      color: DColors.cFFE5788F,
                      borderRadius: BorderRadius.circular(DRadius.r2),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (future || onDay == null) return cell;
    return Semantics(
      button: true,
      label: '${date.month}月${date.day}日',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onDay!(date),
        child: cell,
      ),
    );
  }

  Widget _legend(Color c, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          color: c,
          borderRadius: BorderRadius.circular(DRadius.r4),
        ),
      ),
      const SizedBox(width: 6),
      CssText(label, style: DText.s12w400h16.css.tint(DColors.cFF7B6A70)),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final lead = DateTime(month.year, month.month).weekday % 7;
    final count = DateTime(month.year, month.month + 1, 0).day;
    final cells = [
      for (var i = 0; i < lead; i++) null,
      for (var n = 1; n <= count; n++) n,
    ];
    while (cells.length % 7 != 0) {
      cells.add(null);
    }
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
      decoration: BoxDecoration(
        color: DColors.cFFFFFFFF,
        borderRadius: BorderRadius.circular(DRadius.r20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _arrow(MeIcon.monthPrev, '前の月', -1),
              Expanded(
                child: CssText(
                  '${month.year}年${month.month}月',
                  textAlign: TextAlign.center,
                  style: DText.s15w600.tint(DColors.cFF33262B),
                ),
              ),
              _arrow(MeIcon.monthNext, '次の月', 1),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (final w in _weekdays)
                Expanded(
                  child: CssText(
                    w,
                    textAlign: TextAlign.center,
                    style: DText.s11w400h14.css.tint(DColors.cFFA89AA0),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.2,
            child: Column(
              children: [
                for (var r = 0; r < cells.length; r += 7)
                  Row(
                    children: [
                      for (final n in cells.sublist(r, r + 7))
                        Expanded(
                          child: n == null
                              ? const SizedBox(height: 42)
                              : _day(n),
                        ),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _legend(DColors.cFFE5788F, '生理'),
              const SizedBox(width: 18),
              _legend(DColors.c47E5788F, '予定'),
            ],
          ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.rows});
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: DColors.cFFFFFFFF,
      borderRadius: BorderRadius.circular(DRadius.r20),
    ),
    child: Column(
      children: [
        for (final (i, r) in rows.indexed)
          Container(
            // CSS height 54 + the border (content-box).
            constraints: BoxConstraints(
              minHeight: i == 0 ? 54 : 54 + cssHairline,
            ),
            padding: const EdgeInsets.fromLTRB(18, 0, 12, 0),
            decoration: i == 0
                ? null
                : const BoxDecoration(
                    border: Border(
                      top: BorderSide(
                        color: DColors.cFFEFE3DE,
                        width: cssHairline,
                      ),
                    ),
                  ),
            child: r,
          ),
      ],
    ),
  );
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });
  final String label;
  final int value, min, max;
  final ValueChanged<int> onChanged;

  Widget _button(MeIcon icon, String label, int to) {
    final enabled = to >= min && to <= max;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: GestureDetector(
        onTap: enabled ? () => onChanged(to) : null,
        child: Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: DColors.cFFFAF3EF,
            borderRadius: BorderRadius.circular(DRadius.r16),
          ),
          child: MeIconView(
            icon,
            size: 16,
            color: enabled ? DColors.cFF33262B : DColors.cFFA89AA0,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: CssText(label, style: DText.s16w400.tint(DColors.cFF33262B)),
      ),
      _button(MeIcon.minus, '$labelを減らす', value - 1),
      SizedBox(
        width: 58,
        child: CssText(
          '$value 日',
          textAlign: TextAlign.center,
          maxLines: 1,
          softWrap: false,
          style: DText.s16w600.numeric
              .copyWith(letterSpacing: 0)
              .tint(DColors.cFF33262B),
        ),
      ),
      _button(MeIcon.plus, '$labelを増やす', value + 1),
    ],
  );
}

/// The cycle page's switch: 50 × 30, knob 24.
class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final d = Tk.motion(context, Tk.tabFade);
    return Row(
      children: [
        Expanded(
          child: CssText(label, style: DText.s16w400.tint(DColors.cFF33262B)),
        ),
        const SizedBox(width: 8),
        Semantics(
          label: label,
          toggled: value,
          button: true,
          child: GestureDetector(
            onTap: () => onChanged(!value),
            child: AnimatedContainer(
              duration: d,
              width: 50,
              height: 30,
              padding: const EdgeInsets.symmetric(horizontal: 3),
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              decoration: BoxDecoration(
                color: value ? DColors.cFFE5788F : DColors.cFFE8DAD8,
                borderRadius: BorderRadius.circular(DRadius.r15),
              ),
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: DColors.cFFFFFFFF,
                  borderRadius: BorderRadius.circular(DRadius.r12),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// What a calendar day is recorded as.
enum CycleMark { period, spotting, none }

/// The choice for one day: 生理 / 少量の出血 / 記録しない.
class _DaySheet extends StatelessWidget {
  const _DaySheet({required this.day, required this.current});
  final DateTime day;
  final CycleMark current;

  static const _labels = {
    CycleMark.period: '生理',
    CycleMark.spotting: '少量の出血',
    CycleMark.none: '記録しない',
  };

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
      decoration: BoxDecoration(
        color: DColors.cFFFFFFFF,
        borderRadius: BorderRadius.circular(DRadius.r20),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CssText(
            '${day.month}月${day.day}日',
            textAlign: TextAlign.center,
            style: DText.s15w600.tint(DColors.cFF33262B),
          ),
          const SizedBox(height: 8),
          for (final m in CycleMark.values)
            Semantics(
              button: true,
              selected: m == current,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.of(context).pop(m),
                child: SizedBox(
                  height: 52,
                  child: Row(
                    children: [
                      Expanded(
                        child: CssText(
                          _labels[m]!,
                          style: DText.s16w400.tint(DColors.cFF33262B),
                        ),
                      ),
                      if (m == current)
                        const Icon(
                          Icons.check,
                          size: 20,
                          color: DColors.cFFA63D55,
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
