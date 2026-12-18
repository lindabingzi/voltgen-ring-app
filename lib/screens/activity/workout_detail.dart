import 'package:material_ui/material_ui.dart';

import '../../store/workout_store.dart';
import '../../theme/tokens.dart';
import '../home_screen.dart' show jpDate, hm;
import '../../widgets/sub_page.dart';

/// One finished workout.
class WorkoutDetailScreen extends StatelessWidget {
  const WorkoutDetailScreen({super.key, required this.workout});
  final WorkoutRecord workout;

  @override
  Widget build(BuildContext context) {
    final w = workout;
    Widget row(String label, String value) => ListRow(
          label: label,
          trailing: Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Text(value,
                style: const TextStyle(fontSize: 15, color: Tk.grey1)),
          ),
        );
    return SubPage(title: w.sport, children: [
      RowGroup([
        row('日時', '${jpDate(w.start)} ${hm(w.start)}'),
        row('時間', '${w.minutes} 分'),
        // No value from the ring yet: a dash, never a made-up number.
        row('消費カロリー', w.kcal == null ? '—' : '約 ${w.kcal} kcal'),
        row('記録', w.auto ? '自動' : '手動'),
      ]),
      if (w.kcal != null) const FootNote('消費カロリーは推定値です。'),
    ]);
  }
}
