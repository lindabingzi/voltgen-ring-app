import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// The two looks of the app. Layout, type and data colours are shared;
/// only the feature surfaces and the accent change.
class Look {
  const Look({
    required this.hero,
    required this.onHero,
    required this.onHeroSub,
    required this.heroHair,
    required this.heroLink,
    required this.heroShadow,
    required this.heroGlow,
    required this.accent,
    required this.heroRadius,
    required this.easyBar,
  });

  /// Background of hero and feature cards.
  final Gradient hero;
  final Color onHero;
  final Color onHeroSub;

  /// Lane hairlines and stage connectors of the chart on a hero.
  final Color heroHair;
  final Color heroLink;
  final List<BoxShadow> heroShadow;

  /// Strength of the glow under chart capsules.
  final double heroGlow;

  /// Selected tab and selected segment.
  final Color accent;
  final double heroRadius;

  /// The quiet bar in the interval-walk mark.
  final Color easyBar;

  /// Black feature cards on a grey ground.
  static const standard = Look(
    hero: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Tk.heroTop, Tk.ink],
    ),
    onHero: Color(0xFFFFFFFF),
    onHeroSub: Tk.grey3,
    heroHair: Color(0x0FFFFFFF),
    heroLink: Color(0x47FFFFFF),
    heroShadow: [],
    heroGlow: .7,
    accent: Tk.ink,
    heroRadius: Tk.rHero,
    easyBar: Color(0xFFFFFFFF),
  );

  /// Light feature cards with a breath of rose, softer corners, rose
  /// accent. Same grey ground and the same data colours.
  static const soft = Look(
    hero: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFFFFFFF), Color(0xFFFCEFF2)],
    ),
    onHero: Tk.ink,
    onHeroSub: Tk.grey1,
    heroHair: Color(0x12000000),
    heroLink: Color(0x33000000),
    heroShadow: [
      BoxShadow(color: Color(0x14A63D55), blurRadius: 24, offset: Offset(0, 8)),
    ],
    heroGlow: .35,
    accent: Color(0xFFA63D55),
    heroRadius: 32,
    easyBar: Color(0xFFE8E8ED),
  );

  static Look of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LookScope>()?.look ?? standard;
}

class LookScope extends InheritedWidget {
  const LookScope({super.key, required this.look, required super.child});
  final Look look;

  @override
  bool updateShouldNotify(LookScope old) => old.look != look;
}
