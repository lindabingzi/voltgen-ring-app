// The pixel gate: every app screen against its design reference.
//
// design/coverage.json lists each design screen with a status:
//   todo      not built yet (skipped)
//   baseline  an old screen exists; its score is reported, never fails
//   gated     rebuilt; fails when the difference is above its threshold
// Scores go to build/pixel/report.json; tool/design/coverage.py turns them
// into design/coverage.md.
//
//   flutter test test/pixel                       # all
//   flutter test test/pixel --dart-define=ONLY=Today
import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';
import 'legacy_cases.dart';
import 'screens.dart';

void main() {
  final coverage = (jsonDecode(
    File('design/coverage.json').readAsStringSync(),
  ) as Map<String, dynamic>).cast<String, Map<String, dynamic>>();
  final legacy = legacyCases();
  final report = <String, Map<String, Object?>>{};
  const only = String.fromEnvironment('ONLY');

  setUpAll(loadPixelFonts);
  tearDownAll(() {
    final f = File('build/pixel/report.json');
    final old = f.existsSync() && only.isNotEmpty
        ? (jsonDecode(f.readAsStringSync()) as Map<String, dynamic>)
        : <String, dynamic>{};
    f
      ..createSync(recursive: true)
      ..writeAsStringSync(
        const JsonEncoder.withIndent(' ').convert({...old, ...report}),
      );
  });

  for (final MapEntry(key: name, value: entry) in coverage.entries) {
    if (only.isNotEmpty && name != only) continue;
    final status = entry['status'] as String;
    final threshold = (entry['threshold'] as num?)?.toDouble() ?? 0.03;
    final rebuilt = rebuiltScreens[name];
    final old = legacy[entry['legacy']];
    testWidgets('pixel $name ($status)', (t) async {
      final size = referenceSize(name);
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      // iPhone 15 safe area; the prototype draws its status bar inside the 844.
      t.view.padding = const FakeViewPadding(top: 47, bottom: 34);
      t.view.viewPadding = const FakeViewPadding(top: 47, bottom: 34);
      addTearDown(t.view.reset);
      // The test binding draws shadows unblurred (debugDisableShadows); the
      // prototype's are soft, so compare with real shadows. Restored below,
      // before the binding checks it at the end of the test.
      debugDisableShadows = false;
      if (status == 'gated') {
        expect(
          rebuilt,
          isNotNull,
          reason: '$name is gated but has no builder in screens.dart',
        );
        await t.pumpWidget(rebuilt!.build());
        await rebuilt.settle(t);
      } else {
        // Old screens may throw or overflow; that is what the rebuild fixes.
        final onError = FlutterError.onError;
        FlutterError.onError = (_) {};
        addTearDown(() => FlutterError.onError = onError);
        await t.pumpWidget(old!.build());
        await settle(t, 2);
        try {
          await old.drive?.call(t);
        } catch (_) {}
        await settle(t, 1);
      }
      final r = await compareWithReference(t, name);
      debugDisableShadows = true;
      report[name] = {
        'status': status,
        'diff': r.diffRatio,
        'threshold': threshold,
      };
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(minutes: 1));
      if (status == 'gated') {
        expect(
          r.diffRatio,
          lessThanOrEqualTo(threshold),
          reason:
              '$name differs from the design in ${r.percent} of pixels; see build/pixel/$name.diff.png',
        );
      }
    }, skip: status == 'todo' || (status == 'baseline' && old == null));
  }
}
