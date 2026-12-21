import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// Icons drawn exactly as in the prototype (SVG copied from design/baseline).
enum VIcon {
  battery(
    '<svg viewBox="0 0 24 24" fill="none" stroke="#000" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="7.5" width="16" height="9" rx="2"/><path d="M21 10.5v3"/><rect x="5.2" y="9.7" width="10.6" height="4.6" rx="0.6" fill="#000" stroke="none"/></svg>',
  ),
  chevron(
    '<svg viewBox="0 0 24 24" fill="none" stroke="#000" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M9.5 6l6 6-6 6"/></svg>',
  ),
  chevronLeft(
    '<svg viewBox="0 0 24 24" fill="none" stroke="#000" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M14.5 6l-6 6 6 6"/></svg>',
  ),
  sun(
    '<svg viewBox="0 0 24 24" fill="none" stroke="#000" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="4"/><path d="M12 2.5v2M12 19.5v2M4.6 4.6l1.4 1.4M18 18l1.4 1.4M2.5 12h2M19.5 12h2M4.6 19.4L6 18M18 6l1.4-1.4"/></svg>',
  ),
  sparkle(
    '<svg viewBox="0 0 24 24" fill="none" stroke="#000" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3.5l1.8 5.2 5.2 1.8-5.2 1.8L12 17.5l-1.8-5.2L5 10.5l5.2-1.8z"/></svg>',
  ),
  tabHomeOn(
    '<svg viewBox="0 0 24 24" fill="none" stroke="#000" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="7.2"/></svg>',
  ),
  tabHome(
    '<svg viewBox="0 0 24 24" fill="none" stroke="#000" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="7.2"/></svg>',
  ),
  tabSleep(
    '<svg viewBox="0 0 24 24" fill="#000" stroke="none"><path d="M9.81 4.22A8.2 8.2 0 1 0 19.15 16.66A7.8 7.8 0 0 1 9.81 4.22z"/></svg>',
  ),
  tabSleepOn(
    '<svg viewBox="0 0 24 24" fill="#000" stroke="none"><path d="M10.78 3.96A8.2 8.2 0 1 0 19.77 15.59A7.4 7.4 0 0 1 10.78 3.96z"/></svg>',
  ),
  tabMove(
    '<svg viewBox="0 0 24 24" fill="none" stroke="#000" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"><path d="M3 12q3-7.5 6 0t6 0 6 0"/></svg>',
  ),
  tabMoveOn(
    '<svg viewBox="0 0 24 24" fill="none" stroke="#000" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><path d="M3 12q3-7.5 6 0t6 0 6 0"/></svg>',
  ),
  tabMeOn(
    '<svg viewBox="0 0 24 24" fill="none" stroke="#000" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="8.2" r="3.2"/><path d="M5.6 19.4a6.4 6.4 0 0 1 12.8 0"/></svg>',
  ),
  tabMe(
    '<svg viewBox="0 0 24 24" fill="none" stroke="#000" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="8.2" r="3.2"/><path d="M5.6 19.4a6.4 6.4 0 0 1 12.8 0"/></svg>',
  );

  const VIcon(this.svg);
  final String svg;
}

class VIconView extends StatelessWidget {
  const VIconView(
    this.icon, {
    super.key,
    required this.size,
    required this.color,
  });
  final VIcon icon;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => SvgPicture.string(
    icon.svg,
    width: size,
    height: size,
    colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
  );
}
