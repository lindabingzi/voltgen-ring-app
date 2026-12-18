import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'common.dart';
import 'nav.dart';

/// Push a page one level down (0.34 s slide, see [pushRoute]).
Future<T?> pushSub<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push<T>(pushRoute<T>(page));

/// Lower-level page: round back button and a centred 17 px title.
/// A swipe from the left edge goes back.
class SubPage extends StatelessWidget {
  const SubPage({super.key, required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          SafeArea(
            bottom: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(0, 6, 0, 32),
              children: [
                for (final c in [
                  _header(),
                  const SizedBox(height: 10),
                  ...children,
                ])
                  c is FullWidth
                      ? c
                      : Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: c),
              ],
            ),
          ),
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: 20,
            // The back button does this for screen readers.
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              excludeFromSemantics: true,
              onHorizontalDragEnd: (d) {
                if ((d.primaryVelocity ?? 0) > 300) {
                  Navigator.of(context).maybePop();
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _header() => ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Row(
        children: [
          const BackCircle(key: ValueKey('back')),
          Expanded(
            child: Semantics(
              container: true,
              header: true,
              child: Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(width: 44),
        ],
      ),
    );
}

/// A [SubPage] child that gets the whole width of the page and sets its
/// own side margins, for a grid that needs more room than the page
/// margins leave on a narrow phone.
class FullWidth extends StatelessWidget {
  const FullWidth({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// Grey label above a group.
class GroupLabel extends StatelessWidget {
  const GroupLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: Tk.grey1,
      ),
    ),
  );
}

/// Small grey note under a group.
class FootNote extends StatelessWidget {
  const FootNote(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
    child: Text(
      text,
      style: const TextStyle(fontSize: 12, height: 1.5, color: Tk.grey1),
    ),
  );
}

/// One card of rows with hairlines between them.
class RowGroup extends StatelessWidget {
  const RowGroup(this.rows, {super.key});
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => CardBox(
    child: Column(
      children: [
        for (var i = 0; i < rows.length; i++)
          DecoratedBox(
            decoration: BoxDecoration(
              border: i == 0
                  ? null
                  : const Border(top: BorderSide(color: Tk.line, width: .5)),
            ),
            child: rows[i],
          ),
      ],
    ),
  );
}

/// A list row. Every row of one group should get the same kind of
/// [trailing].
class ListRow extends StatelessWidget {
  const ListRow({
    super.key,
    this.icon,
    this.lead,
    required this.label,
    this.sub,
    this.trailing,
    this.onTap,
  });
  final IconData? icon;
  final Widget? lead;
  final String label;
  final String? sub;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    // The trailing value gives way to the label with large text: it
    // takes at most 60 % of the row and wraps or ends in an ellipsis.
    final row = LayoutBuilder(
      builder: (context, box) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 54),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              const SizedBox(width: 18),
              if (lead != null) ...[lead!, const SizedBox(width: 14)],
              if (icon != null) ...[
                Icon(icon, size: 22, color: Tk.ink),
                const SizedBox(width: 14),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: const TextStyle(fontSize: 16)),
                    if (sub != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          sub!,
                          style: const TextStyle(fontSize: 12, color: Tk.grey1),
                        ),
                      ),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: box.maxWidth * .6),
                  child: trailing!,
                ),
              ],
              const SizedBox(width: 12),
            ],
          ),
        ),
      ),
    );
    // A row without an action is still one node: its value is read
    // right after its label, not with the next row's.
    if (onTap == null) return Semantics(container: true, child: row);
    // One node: the label, the value and a switch's state are read
    // together, as one button.
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: row,
        ),
      ),
    );
  }
}

/// Grey value followed by a chevron.
class ValueChevron extends StatelessWidget {
  const ValueChevron(this.value, {super.key});
  final String? value;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (value != null)
        Flexible(
          child: Text(
            value!,
            textAlign: TextAlign.right,
            style: const TextStyle(fontSize: 15, color: Tk.grey1),
          ),
        ),
      const SizedBox(width: 2),
      const Chevron(),
    ],
  );
}

/// 日 / 週 / 月 style segmented switch. The grey track is 36 high; each
/// segment answers to touch over 44, the track and a little around it.
class Segmented<T> extends StatelessWidget {
  const Segmented({
    super.key,
    required this.values,
    required this.labels,
    required this.value,
    required this.onChanged,
    this.keys,
  });
  final List<T> values;
  final List<String> labels;
  final T value;
  final ValueChanged<T> onChanged;

  /// Keys of the segments; `seg-<label>` by default.
  final List<Key>? keys;

  @override
  Widget build(BuildContext context) {
    final last = values.length - 1;
    // Taller, all segments alike, when large text needs it.
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Tk.line,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < values.length; i++)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: values[i] == value,
                      child: GestureDetector(
                        key: keys?[i] ?? ValueKey('seg-${labels[i]}'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onChanged(values[i]),
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                              i == 0 ? 2 : 0, 6, i == last ? 2 : 0, 6),
                          child: AnimatedContainer(
                            duration: Tk.motion(context, Tk.tabFade),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: values[i] == value
                                  ? Tk.card
                                  : Tk.card.withValues(alpha: 0),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              labels[i],
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: values[i] == value
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color:
                                    values[i] == value ? Tk.ink : Tk.grey1,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

void showToast(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Tk.ink,
        duration: const Duration(seconds: 2),
      ),
    );
}
