import 'package:material_ui/material_ui.dart';

import 'choice.dart';

/// 心拍数: how often the ring measures (design: HeartRate, FHeartRate).
class HeartRateView extends StatelessWidget {
  const HeartRateView({
    super.key,
    this.minutes = 30,
    this.female = false,
    this.onBack,
    this.onSelect,
  });

  /// Current interval in minutes; 0 = off.
  final int minutes;

  /// Plum colours and friendly copy (design: FHeartRate).
  final bool female;
  final VoidCallback? onBack;

  /// Called with the chosen interval in minutes (0 = off); the prototype
  /// then goes back to Monitoring.
  final ValueChanged<int>? onSelect;

  static const intervals = [0, 5, 10, 15, 20, 30, 60];

  @override
  Widget build(BuildContext context) => MeChoicePage(
    title: '心拍数',
    female: female,
    lede: female ? '心拍を自動で記録する間隔を選んでね。' : '心拍を自動で測る間隔を選びます。',
    options: [for (final m in intervals) m == 0 ? 'オフにする' : '$m 分ごと'],
    selected: intervals.indexOf(minutes),
    note: female
        ? '間隔を短くすると、バッテリーの減りが早くなるよ。オフにすると、心拍は自動では記録されないよ。'
        : '間隔を短くすると、バッテリーの減りが早くなります。オフにすると、心拍は自動では記録されません。',
    onBack: onBack,
    onSelect: (i) => onSelect?.call(intervals[i]),
  );
}
