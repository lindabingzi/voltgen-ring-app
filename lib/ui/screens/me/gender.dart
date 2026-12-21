import 'package:material_ui/material_ui.dart';

import 'choice.dart';

enum MeGender { female, male }

/// 性別 (design: Gender).
class GenderView extends StatelessWidget {
  const GenderView({
    super.key,
    this.gender = MeGender.male,
    this.onBack,
    this.onSelect,
  });
  final MeGender gender;
  final VoidCallback? onBack;

  /// Called with the choice; the prototype then opens FToday or Today.
  final ValueChanged<MeGender>? onSelect;

  @override
  Widget build(BuildContext context) => MeChoicePage(
    title: '性別',
    gap: 10,
    lede: '記録の計算と、ホームに表示する項目に使います。',
    options: const ['女性', '男性'],
    selected: gender.index,
    note: '女性を選ぶと、生理周期が表示されます。あとからいつでも変更できます。',
    onBack: onBack,
    onSelect: (i) => onSelect?.call(MeGender.values[i]),
  );
}
