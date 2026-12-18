import 'package:material_ui/material_ui.dart';

import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import 'setup_flow.dart';
import 'setup_services.dart';
import 'setup_widgets.dart';

/// 1 / 6 性別: required, no あとで. A tap moves on straight away.
class GenderScreen extends StatelessWidget {
  const GenderScreen({super.key, required this.flow});
  final SetupFlow flow;

  @override
  Widget build(BuildContext context) {
    return SetupPage(
      children: [
        const StepHeading(1, '性別を選ぶ', lead: '記録の計算と、ホームの表示に使います。'),
        const Spacer(),
        Semantics(
          label: '性別',
          child: Column(
            children: [
              _Choice('女性', () => flow.chooseGender(context, Gender.female)),
              const SizedBox(height: 10),
              _Choice('男性', () => flow.chooseGender(context, Gender.male)),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'あとから、マイページで変更できます',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: Tk.grey1),
        ),
        const Spacer(),
        const SizedBox(height: 72),
      ],
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice(this.label, this.onTap);
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    inMutuallyExclusiveGroup: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 72,
        padding: const EdgeInsets.fromLTRB(22, 0, 18, 0),
        decoration: BoxDecoration(
          color: Tk.card,
          borderRadius: BorderRadius.circular(Tk.rCard),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const Chevron(),
          ],
        ),
      ),
    ),
  );
}
