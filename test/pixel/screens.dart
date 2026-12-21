// Rebuilt screens, keyed by design screen name (design/reference/<name>.png).
// Add a screen here and set its status to "gated" in design/coverage.json.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voltgen_ring/ui/screens/sleep_day.dart';
import 'package:voltgen_ring/ui/screens/today.dart';

import '../ui/fixtures.dart';
import 'screens_sh.dart';
import 'screens_me.dart';
import 'screens_mv.dart';
import 'screens_onb.dart';

/// Images screens load; decoded up front because decoding runs off the fake clock.
const pixelAssets = [AssetImage('assets/ring-spin.jpg')];

class PixelScreen {
  const PixelScreen(this.build, {this.settle = _settleDefault});
  final Widget Function() build;
  final Future<void> Function(WidgetTester t) settle;
}

Future<void> _settleDefault(WidgetTester t) async {
  // Asset images decode off the fake clock.
  final ctx = t.element(find.byType(MaterialApp));
  for (final p in pixelAssets) {
    await t.runAsync(() => precacheImage(p, ctx));
  }
  await t.pump();
  for (var i = 0; i < 8; i++) {
    await t.pump(const Duration(milliseconds: 250));
  }
}

Widget _host(Widget child) =>
    MaterialApp(debugShowCheckedModeBanner: false, home: Scaffold(body: child));

final rebuiltScreens = <String, PixelScreen>{
  ...onbScreens,
  'Today': PixelScreen(() => _host(TodayView(data: todayFixture))),
  'Kiroku': PixelScreen(
    () => _host(SleepDayView(data: nightFixture, onPrev: () {})),
  ),
  ...shScreens,
  ...meScreens,
  ...mvScreens,
};
