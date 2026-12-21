import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The design's phone (390 × 844 pt), so every control is on screen.
Future<void> usePhone(WidgetTester t) async {
  await t.binding.setSurfaceSize(const Size(390, 844));
  addTearDown(() => t.binding.setSurfaceSize(null));
}
