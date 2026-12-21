import 'package:material_ui/material_ui.dart';

import '../../../theme/design_tokens.g.dart';
import '../../css.dart';
import '../../text.dart' hide CssText, CssLine, CssRun;
import '../../widgets/sh_common.dart';
import '../../widgets/sh_home.dart';
import '../../widgets/sh_look.dart';

const _periods = ['日', '週', '月', '6か月'];

/// Resting heart rate over one day (design: Detail).
class HeartDetailData {
  const HeartDetailData({
    required this.value,
    required this.hourly,
    required this.status,
    required this.line,
    this.cycle,
  });
  final String value, status, line;

  /// 周期と心拍 (female only): the cycle phase and a line.
  final ({String phase, String line})? cycle;

  /// Bar heights in px, one per hour from 0時.
  final List<double> hourly;
}

class HeartDetailView extends StatefulWidget {
  const HeartDetailView({
    super.key,
    required this.data,
    this.onBack,
    this.onMeasure,
    this.onPeriod,
    this.onOpen,
    this.female = false,
  });
  final HeartDetailData data;
  final VoidCallback? onBack, onMeasure;
  final ValueChanged<int>? onPeriod;

  /// Called with the design screen to go to (Cycle).
  final ValueChanged<String>? onOpen;

  /// The female version (design: FDetail).
  final bool female;

  @override
  State<HeartDetailView> createState() => _HeartDetailViewState();
}

class _HeartDetailViewState extends State<HeartDetailView> {
  int period = 0;

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final f = widget.female;
    final k = f ? ShInk.female : ShInk.male;
    final cycle = f ? d.cycle : null;
    final axis = DText.s11w400.numeric.copyWith(
      letterSpacing: 0,
      color: k.faint,
    );
    return ShPushedPage(
      title: '安静時心拍数',
      onBack: widget.onBack,
      female: f,
      children: [
        ShSegment(
          labels: _periods,
          current: period,
          onChanged: (i) {
            setState(() => period = i);
            widget.onPeriod?.call(i);
          },
        ),
        ShCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CssText('今日の安静時心拍数', style: DText.s13w600.tint(k.sub)),
              const SizedBox(height: 4),
              ShBigNumber(value: d.value, unit: 'bpm'),
              const SizedBox(height: 14),
              ExcludeSemantics(
                child: ShBars(
                  heights: d.hourly,
                  color: DColors.cFFE5484D,
                  height: 140,
                  gap: 3,
                  radius: DRadius.r2,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final t in const ['0時', '6時', '12時', '18時'])
                    CssText(t, style: axis),
                ],
              ),
            ],
          ),
        ),
        ShCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 9),
                decoration: BoxDecoration(
                  color: f ? k.soft : k.page,
                  borderRadius: BorderRadius.circular(DRadius.r10),
                ),
                child: CssText(
                  d.status,
                  style: DText.s12w600h16.css.tint(k.ink),
                ),
              ),
              const SizedBox(height: 12),
              CssText(d.line, style: DText.s15w400h23.css.tint(k.sub)),
            ],
          ),
        ),
        if (cycle != null)
          ShCycleNoteCard(
            label: '周期と心拍',
            phase: cycle.phase,
            line: cycle.line,
            radius: DRadius.r20,
            onTap: () => widget.onOpen?.call('Cycle'),
          ),
        ShPillButton(
          icon: ShIcons.heartBold,
          label: f ? 'いま記録する' : 'いま測る',
          onTap: widget.onMeasure,
        ),
      ],
    );
  }
}

/// Steps over one week (design: DetailSteps).
class StepsDetailData {
  const StepsDetailData({
    required this.caption,
    required this.average,
    required this.bars,
    required this.days,
    required this.insight,
    required this.insightNote,
    required this.calories,
    required this.distance,
  });
  final String caption, average, insight, insightNote, calories, distance;
  final List<double> bars;
  final List<String> days;
}

class StepsDetailView extends StatefulWidget {
  const StepsDetailView({
    super.key,
    required this.data,
    this.onBack,
    this.onPeriod,
    this.female = false,
  });
  final StepsDetailData data;

  /// The female version (design: FDetailSteps).
  final bool female;
  final VoidCallback? onBack;
  final ValueChanged<int>? onPeriod;

  @override
  State<StepsDetailView> createState() => _StepsDetailViewState();
}

class _StepsDetailViewState extends State<StepsDetailView> {
  int period = 1;

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final f = widget.female;
    return ShPushedPage(
      title: '歩数',
      onBack: widget.onBack,
      female: f,
      children: [
        ShSegment(
          labels: _periods,
          current: period,
          onChanged: (i) {
            setState(() => period = i);
            widget.onPeriod?.call(i);
          },
        ),
        ShCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CssText(
                d.caption,
                style: DText.s13w600.tint(
                  f ? ShInk.female.sub : ShInk.male.sub,
                ),
              ),
              const SizedBox(height: 4),
              ShBigNumber(value: d.average, unit: '歩'),
              const SizedBox(height: 16),
              ExcludeSemantics(
                child: ShBars(
                  heights: d.bars,
                  labels: d.days,
                  color: DColors.cFFF2662F,
                  height: 160,
                  gap: 12,
                  radius: DRadius.r6,
                ),
              ),
            ],
          ),
        ),
        ShTextCard(label: '歩数と眠り', body: d.insight, note: d.insightNote),
        ShList(
          rows: [
            ShRow(
              icon: ShIcons.sun,
              title: '消費カロリー',
              value: d.calories,
              numeric: false,
              chevron: false,
            ),
            ShRow(
              icon: ShIcons.distance,
              title: '距離',
              value: d.distance,
              numeric: false,
              chevron: false,
            ),
          ],
        ),
        ShInfoNote(f ? '歩数は、手の動きから数えた目安だよ。' : '歩数は、手の動きから数えた目安です。'),
      ],
    );
  }
}
