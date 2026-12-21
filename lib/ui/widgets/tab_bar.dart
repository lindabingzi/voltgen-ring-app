import 'package:material_ui/material_ui.dart';

import '../../theme/design_tokens.g.dart';
import '../css.dart';
import '../icons.dart';

enum VTab { home, sleep, move, me }

/// Bottom tab bar (prototype `<nav>`: 84 high on a 34 pt home-indicator phone).
class VTabBar extends StatelessWidget {
  const VTabBar({
    super.key,
    required this.current,
    required this.onTap,
    this.female = false,
  });
  final VTab current;

  /// Female version (plum tones, F* screens).
  final bool female;
  final ValueChanged<VTab> onTap;

  static const _items = [
    (VTab.home, 'ホーム'),
    (VTab.sleep, '睡眠'),
    (VTab.move, '運動＆休憩'),
    (VTab.me, 'マイページ'),
  ];

  VIcon _icon(VTab t) => switch (t) {
    VTab.home => current == VTab.home ? VIcon.tabHomeOn : VIcon.tabHome,
    VTab.sleep => current == VTab.sleep ? VIcon.tabSleepOn : VIcon.tabSleep,
    VTab.move => current == VTab.move ? VIcon.tabMoveOn : VIcon.tabMove,
    VTab.me => current == VTab.me ? VIcon.tabMeOn : VIcon.tabMe,
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 84,
      padding: const EdgeInsets.fromLTRB(
        DSpace.s8,
        DSpace.s8,
        DSpace.s8,
        DSpace.s28,
      ),
      decoration: BoxDecoration(
        color: DColors.cF0FFFFFF,
        border: Border(
          top: BorderSide(
            color: female ? DFColors.cFFEFE3DE : DColors.cFFE8E8ED,
            width: cssHairline,
          ),
        ),
      ),
      // Labels grow at most 1.2x so the bar keeps the prototype's height.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.2,
        child: Row(
          children: [
            for (final (tab, label) in _items)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: tab == current,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onTap(tab),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        VIconView(
                          _icon(tab),
                          size: 24,
                          color: tab == current
                              ? (female
                                    ? DFColors.cFF3D2438
                                    : DColors.cFF0A0A0C)
                              : (female
                                    ? DFColors.cFFB9AAB0
                                    : DColors.cFFA1A1A6),
                        ),
                        const SizedBox(height: 4),
                        CssText(
                          label,
                          maxLines: 1,
                          style:
                              (tab == current ? DText.s10w600 : DText.s10w500)
                                  .copyWith(
                                    color: tab == current
                                        ? (female
                                              ? DFColors.cFF3D2438
                                              : DColors.cFF0A0A0C)
                                        : (female
                                              ? DFColors.cFFB9AAB0
                                              : DColors.cFFA1A1A6),
                                  ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
