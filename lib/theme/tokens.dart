import 'package:material_ui/material_ui.dart';

/// Design tokens taken from the approved prototype (2026-12-18).
/// Base is black / white / grey; colour is reserved for data types.
abstract final class Tk {
  static const ground = Color(0xFFF5F5F7);
  static const ink = Color(0xFF0A0A0C);
  // Text greys meet WCAG AA (4.5:1) on every light surface they are
  // used on: grey1 also on the segmented track (line), grey2 on card
  // and ground. grey3 is for hairlines, chevrons and text on black
  // only.
  static const grey1 = Color(0xFF68686D); // was 6E6E73
  static const grey2 = Color(0xFF707075); // was A1A1A6
  static const grey3 = Color(0xFFC7C7CC);
  static const line = Color(0xFFE8E8ED);
  static const card = Color(0xFFFFFFFF);
  static const heroTop = Color(0xFF1C1C1E);

  // Data colours: one per data type, never decorative.
  static const sleepDeep = Color(0xFF6E6AF0);
  static const sleepLight = Color(0xFF9C98FF);
  static const sleepRem = Color(0xFF64D2FF);
  static const sleepAwake = Color(0xFFA1A1A6);
  static const heart = Color(0xFFE5484D);
  static const activity = Color(0xFFF2662F);
  static const spo2 = Color(0xFF3AA8D8);
  static const hrv = Color(0xFF5B57E8);
  static const cycle = Color(0xFFE5788F);
  static const cycleDeep = Color(0xFFA63D55);

  // Functional colours outside the data palette.
  static const alert = Color(0xFFC4302B); // form errors
  // The one action that erases everything (アカウントを削除). A muted
  // brick red, apart from the heart-rate data red.
  static const destructive = Color(0xFFB0413E);
  static const lineGreen = Color(0xFF06C755); // LINE sign-in button (brand)

  static const rCard = 20.0;
  static const rHero = 28.0;

  // Motion: tab = fade .2s, push = slide .34s, full-screen flow = fade .3s.
  static const tabFade = Duration(milliseconds: 200);
  static const push = Duration(milliseconds: 340);
  static const flowFade = Duration(milliseconds: 300);
  static const pushCurve = Cubic(.2, .8, .2, 1);

  /// [d], or no time at all when the system asks for reduced motion.
  static Duration motion(BuildContext context, Duration d) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : d;
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: Tk.ground,
    colorScheme: const ColorScheme.light(
      primary: Tk.ink,
      onPrimary: Colors.white,
      surface: Tk.ground,
      onSurface: Tk.ink,
    ),
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: Tk.ink, displayColor: Tk.ink),
  );
}
