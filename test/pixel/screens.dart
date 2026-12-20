// Rebuilt screens, keyed by design screen name (design/reference/<name>.png).
// Add a screen here and set its status to "gated" in design/coverage.json.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class PixelScreen {
  const PixelScreen(this.build, {this.settle = _settleDefault});
  final Widget Function() build;
  final Future<void> Function(WidgetTester t) settle;
}

Future<void> _settleDefault(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.pump(const Duration(milliseconds: 250));
  }
}

final rebuiltScreens = <String, PixelScreen>{};
