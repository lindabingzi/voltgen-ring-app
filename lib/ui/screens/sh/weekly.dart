import 'package:material_ui/material_ui.dart';

import '../../../theme/design_tokens.g.dart';
import '../../text.dart';
import '../../widgets/sh_common.dart';

/// One number of the week (平均睡眠 7:02 先週より +18分).
class WeekFigure {
  const WeekFigure(
    this.label,
    this.dot,
    this.value,
    this.note, {
    this.unit = '',
    this.noteDark = false,
  });
  final String label, value, unit, note;
  final Color dot;

  /// The note is a plain fact rather than a comparison, shown darker.
  final bool noteDark;
}

/// The week in short (design: Weekly).
class WeeklyData {
  const WeeklyData({
    required this.range,
    required this.headline,
    required this.line,
    required this.figures,
    required this.watcher,
    required this.advice,
  });
  final String range, headline, line, watcher, advice;
  final List<WeekFigure> figures;
}

class WeeklyView extends StatelessWidget {
  const WeeklyView({super.key, required this.data, this.onBack, this.onOpen});
  final WeeklyData data;
  final VoidCallback? onBack;

  /// Called with the design screen to go to (DataAI).
  final ValueChanged<String>? onOpen;

  Widget _figure(WeekFigure f) => ShCard(
    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: f.dot,
                borderRadius: BorderRadius.circular(DRadius.r4),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                f.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DText.s13w600.tint(DColors.cFF6E6E73),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text.rich(
          TextSpan(
            text: f.value,
            children: [
              // Even an empty unit span (margin-left 2) raises the CSS line box.
              WidgetSpan(
                alignment: PlaceholderAlignment.baseline,
                baseline: TextBaseline.alphabetic,
                child: Padding(
                  padding: const EdgeInsets.only(left: 2),
                  child: Text(
                    // An empty Text has no line metrics; a zero-width space does.
                    f.unit.isEmpty ? '\u200b' : f.unit,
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
          style: DText.s28w600h32.numeric.css.tint(DColors.cFF0A0A0C),
        ),
        const SizedBox(height: 6),
        Text(
          f.note,
          style: DText.s12w400.tint(
            f.noteDark ? DColors.cFF6E6E73 : DColors.cFFA1A1A6,
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => ShPushedPage(
    title: '今週のまとめ',
    onBack: onBack,
    children: [
      Container(
        padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(DRadius.r20),
          gradient: const LinearGradient(
            begin: Alignment(-0.34, -0.94),
            end: Alignment(0.34, 0.94),
            colors: [DColors.cFF1C1C1E, DColors.cFF0A0A0C],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(data.range, style: DText.s13w600.tint(DColors.cFFC7C7CC)),
            const SizedBox(height: 10),
            Text(
              data.headline,
              style: DText.s22w700h31.css.tint(DColors.cFFFFFFFF),
            ),
            const SizedBox(height: 10),
            Text(
              data.line,
              style: DText.s14w400h21.css.tint(DColors.cFFEDEDF0),
            ),
          ],
        ),
      ),
      Column(
        children: [
          for (var r = 0; r < data.figures.length; r += 2) ...[
            if (r > 0) const SizedBox(height: 10),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _figure(data.figures[r])),
                  const SizedBox(width: 10),
                  Expanded(
                    child: r + 1 < data.figures.length
                        ? _figure(data.figures[r + 1])
                        : const SizedBox(),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
      ShTextCard(label: '${data.watcher}から、来週のおすすめ', body: data.advice),
      ShPillButton(
        icon: ShIcons.sparkleBold,
        label: '自分の AI で詳しく見る',
        onTap: () => onOpen?.call('DataAI'),
      ),
    ],
  );
}
