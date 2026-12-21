import 'package:material_ui/material_ui.dart';

import '../../widgets/me_settings.dart';

/// A page with a lead line, one radio list and a note (HeartRate, Gender).
class MeChoicePage extends StatefulWidget {
  const MeChoicePage({
    super.key,
    required this.title,
    required this.lede,
    required this.options,
    required this.selected,
    required this.note,
    this.gap = 12,
    this.female = false,
    this.onBack,
    this.onSelect,
  });
  final String title, lede, note;
  final List<String> options;
  final int selected;
  final double gap;
  final bool female;
  final VoidCallback? onBack;
  final ValueChanged<int>? onSelect;

  @override
  State<MeChoicePage> createState() => _MeChoicePageState();
}

class _MeChoicePageState extends State<MeChoicePage> {
  late int _selected = widget.selected;

  @override
  Widget build(BuildContext context) => MePage(
    title: widget.title,
    gap: widget.gap,
    female: widget.female,
    onBack: widget.onBack,
    children: [
      MeLede(widget.lede),
      MeGroup(
        radio: true,
        items: [
          for (final (i, o) in widget.options.indexed)
            MeItem(
              o,
              trailing: MeTrailing.check,
              on: i == _selected,
              onTap: () {
                setState(() => _selected = i);
                widget.onSelect?.call(i);
              },
            ),
        ],
      ),
      MeNote(widget.note),
    ],
  );
}
