import 'package:material_ui/material_ui.dart';

import '../../../theme/design_tokens.g.dart';
import '../../text.dart';
import '../../widgets/sh_common.dart';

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
}

class AllDataView extends StatelessWidget {
  const AllDataView({super.key, required this.data, this.onBack, this.onOpen});
  final AllDataValues data;
  final VoidCallback? onBack;

  /// Called with the design screen to go to (Kiroku, Detail, DetailSteps).
  final ValueChanged<String>? onOpen;

  /// Section label and its list (CSS: the label has margin-bottom -4).
  Widget _section(String t, List<ShRow> rows) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
        child: Semantics(
          header: true,
          child: Text(t, style: DText.s13w500h18.css.tint(DColors.cFF6E6E73)),
        ),
      ),
      const SizedBox(height: 6),
      ShList(rows: rows),
    ],
  );

  @override
  Widget build(BuildContext context) {
    void open(String s) => onOpen?.call(s);
    ShRow row(
      String icon,
      String title,
      String value,
      String unit,
      String to, {
      String? badge,
    }) => ShRow(
      icon: icon,
      title: title,
      value: value,
      unit: unit,
      badge: badge,
      onTap: () => open(to),
    );
    return ShPushedPage(
      title: 'すべてのデータ',
      onBack: onBack,
      gap: 10,
      children: [
        _section('睡眠と回復', [
          row(ShIcons.moon, '睡眠時間', data.sleep, '', 'Kiroku'),
          row(ShIcons.heart, '安静時心拍数', data.restingHr, 'bpm', 'Detail'),
          row(ShIcons.pulse, '心拍変動 (HRV)', data.hrv, 'ms', 'Detail'),
          row(ShIcons.drop, '血中酸素', data.spo2, '%', 'Detail'),
          row(ShIcons.thermo, '体表温', data.skinTemp, '℃', 'Detail'),
          row(ShIcons.sparkle, 'ストレス', data.stress, '', 'Detail'),
        ]),
        _section('活動', [
          row(ShIcons.steps, '歩数', data.steps, '歩', 'DetailSteps'),
          row(ShIcons.sun, '消費カロリー', data.calories, 'kcal', 'Detail'),
          row(ShIcons.distance, '距離', data.distance, 'km', 'Detail'),
          row(ShIcons.people, '運動', data.workouts, '回', 'Detail'),
        ]),
        _section('参考値', [
          row(
            ShIcons.heart,
            '血圧 (推定)',
            data.bloodPressure,
            '',
            'Detail',
            badge: '参考',
          ),
        ]),
        const ShFootnote(
          '表示される数値は参考値です。医療機器ではなく、病気の診断・治療・予防を目的としたものではありません。',
          color: DColors.cFFA1A1A6,
        ),
      ],
    );
  }
}
