import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voltgen_ring/screens/activity/relax.dart';

// Bugs found in the round 5 review of round 4.

void main() {
  group('reduced motion', () {
    // With the system setting on, an AnimationController runs 20 times
    // faster unless it asks to keep its pace. The breathing words must
    // still change every 4 s / 6 s.
    testWidgets('吸って / 吐いて keep the breathing pace', (t) async {
      t.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await t.pumpWidget(
        const MaterialApp(
          home: RelaxSessionScreen(total: Duration(minutes: 1)),
        ),
      );
      // Sampled every 0.1 s for the first 3.9 s: breathing in all along.
      for (var i = 0; i < 39; i++) {
        expect(find.text('吐いて'), findsNothing, reason: 'at ${i * 100} ms');
        await t.pump(const Duration(milliseconds: 100));
      }
      await t.pump(const Duration(milliseconds: 1000));
      // 4.9 s in: breathing out.
      expect(find.text('吐いて'), findsWidgets);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(minutes: 1));
    });
  });
}
