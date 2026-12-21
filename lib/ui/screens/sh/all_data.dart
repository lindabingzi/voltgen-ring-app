import 'package:material_ui/material_ui.dart';

import '../../../theme/design_tokens.g.dart';
import '../../css.dart';
import '../../text.dart' hide CssText, CssLine, CssRun;
import '../../widgets/sh_common.dart';
import '../../widgets/sh_look.dart';

/// Latest values of every measure (design: AllData).
class AllDataValues {
  const AllDataValues({
    required this.sleep,
    required this.restingHr,
    required this.hrv,
    required this.spo2,
    required this.skinTemp,
    required this.stress,
    required this.steps,
    required this.calories,
    required this.distance,
    required this.workouts,
    required this.bloodPressure,
    this.cycleDay,
    this.cyclePhase,
  });
  final String sleep,
      restingHr,
      hrv,
      spo2,
      skinTemp,
      stress,
      steps,
      calories,
      distance,
      workouts,
      bloodPressure;

  /// 生理周期 row (female only): day of the cycle and its phase.
  final String? cycleDay, cyclePhase;
}

class AllDataView extends StatelessWidget {
  const AllDataView({
    super.key,
    required this.data,
    this.onBack,
    this.onOpen,
    this.female = false,
  });
  final AllDataValues data;
  final VoidCallback? onBack;

  /// The female version (design: FAllData).
  final bool female;

  /// Called with the design screen to go to (Kiroku, Detail, DetailSteps).
  final ValueChanged<String>? onOpen;

  /// Section label and its list (CSS: the label has margin-bottom -4).
  Widget _section(ShInk k, String t, List<ShRow> rows) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
        child: Semantics(
          header: true,
          child: CssText(t, style: DText.s13w500h18.css.tint(k.sub)),
        ),
      ),
      const SizedBox(height: 6),
      // The prototype keeps the male ink and hairlines here on FAllData too.
      ShList(rows: rows, line: DColors.cFFE8E8ED),
    ],
  );

  @override
  Widget build(BuildContext context) {
    void open(String s) => onOpen?.call(s);
    final k = female ? ShInk.female : ShInk.male;
    final cycleDay = female ? data.cycleDay : null;
    ShRow row(
      String icon,
      String title,
      String value,
      String unit,
      String to, {
      String? badge,
    }) => ShRow(
      icon: icon,
      iconColor: DColors.cFF0A0A0C,
      title: title,
      value: value,
      unit: unit,
      badge: badge,
      onTap: () => open(to),
    );
    return ShPushedPage(
      title: 'すべてのデータ',
      onBack: onBack,
      female: female,
      gap: 10,
      children: [
        _section(k, '睡眠と回復', [
          row(ShIcons.moon, '睡眠時間', data.sleep, '', 'Kiroku'),
          row(ShIcons.heart, '安静時心拍数', data.restingHr, 'bpm', 'Detail'),
          row(ShIcons.pulse, '心拍変動 (HRV)', data.hrv, 'ms', 'Detail'),
          row(ShIcons.drop, '血中酸素', data.spo2, '%', 'Detail'),
          row(ShIcons.thermo, '体表温', data.skinTemp, '℃', 'Detail'),
          row(ShIcons.sparkle, 'ストレス', data.stress, '', 'Detail'),
        ]),
        if (cycleDay != null)
          _section(k, 'からだのリズム', [
            ShRow(
              icon: ShIcons.cycle,
              iconColor: DFColors.cFFA63D55,
              title: '生理周期',
              phase: data.cyclePhase,
              value: cycleDay,
              unit: '日目',
              onTap: () => open('Cycle'),
            ),
          ]),
        _section(k, '活動', [
          row(ShIcons.steps, '歩数', data.steps, '歩', 'DetailSteps'),
          row(ShIcons.sun, '消費カロリー', data.calories, 'kcal', 'Detail'),
          row(ShIcons.distance, '距離', data.distance, 'km', 'Detail'),
          row(ShIcons.people, '運動', data.workouts, '回', 'Detail'),
        ]),
        _section(k, '参考値', [
          row(
            ShIcons.heart,
            '血圧 (推定)',
            data.bloodPressure,
            '',
            'Detail',
            badge: '参考',
          ),
        ]),
        ShFootnote(
          '表示される数値は参考値です。医療機器ではなく、病気の診断・治療・予防を目的としたものではありません。',
          color: female ? k.sub : k.faint,
        ),
      ],
    );
  }
}
