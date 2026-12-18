import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voltgen_ring/ring/cycle.dart';
import 'package:voltgen_ring/ring/cycle_store.dart';
import 'package:voltgen_ring/screens/cycle_screen.dart';
import 'package:voltgen_ring/screens/settings/help_screen.dart';

void main() {
  final today = DateTime(2026, 12, 20);
  CycleStore store() =>
      CycleStore(CycleInfo(lastStart: DateTime(2026, 12, 1)), today: today);

  group('少量の出血', () {
    test('mid-cycle spotting starts no period and moves no estimate', () {
      final s = store();
      final before = s.info;
      // Day 17 of the cycle: past minGap, would have been a new period.
      s.toggleSpot(DateTime(2026, 12, 17), today: today);
      expect(s.isSpotted(DateTime(2026, 12, 17)), isTrue);
      expect(s.isRecorded(DateTime(2026, 12, 17)), isFalse);
      expect(s.starts, [DateTime(2026, 12, 1)]);
      expect(s.info.lastStart, before.lastStart);
      expect(s.info.cycleLength, before.cycleLength);
      expect(s.info.nextStart(today), before.nextStart(today));
    });

    test('a day is either a period or spotting, not both', () {
      final s = store();
      final d = DateTime(2026, 12, 18);
      s.toggle(d, today: today);
      s.toggleSpot(d, today: today);
      expect(s.isRecorded(d), isFalse);
      expect(s.isSpotted(d), isTrue);
      expect(s.starts, [DateTime(2026, 12, 1)]);
      s.toggle(d, today: today);
      expect(s.isSpotted(d), isFalse);
      expect(s.isRecorded(d), isTrue);
    });

    test('days ahead cannot be marked', () {
      final s = store();
      s.toggleSpot(DateTime(2026, 12, 21), today: today);
      expect(s.isSpotted(DateTime(2026, 12, 21)), isFalse);
    });

    test('kept over a relaunch', () {
      final s = store()..toggleSpot(DateTime(2026, 12, 15), today: today);
      final again = CycleStore(null)..restore(s.toJson());
      expect(again.isSpotted(DateTime(2026, 12, 15)), isTrue);
      expect(again.starts, s.starts);
      // Older saves have no spotting.
      final old = Map<String, dynamic>.of(s.toJson())..remove('spotted');
      expect(
        (CycleStore(null)..restore(old)).isSpotted(DateTime(2026, 12, 15)),
        isFalse,
      );
    });

    testWidgets('an empty day asks; a marked day clears with one tap', (
      t,
    ) async {
      await t.binding.setSurfaceSize(const Size(390, 1600));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final s = store();
      await t.pumpWidget(
        MaterialApp(
          home: CycleScreen(store: s, today: today),
        ),
      );
      await t.pumpAndSettle();
      final day = find.byKey(const ValueKey('cycle-day-12-17'));
      expect(find.text('少量'), findsOneWidget); // legend

      await t.tap(day);
      await t.pumpAndSettle();
      expect(find.text('12月17日'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('cycle-mark-spot')));
      await t.pumpAndSettle();
      expect(s.isSpotted(DateTime(2026, 12, 17)), isTrue);
      expect(s.starts, [DateTime(2026, 12, 1)]);
      expect(find.bySemanticsLabel(RegExp('12月17日、少量の出血')), findsOneWidget);

      await t.tap(day);
      await t.pumpAndSettle();
      expect(s.isSpotted(DateTime(2026, 12, 17)), isFalse);
      expect(find.byKey(const ValueKey('cycle-mark-spot')), findsNothing);

      // Dismissing the sheet records nothing.
      await t.tap(day);
      await t.pumpAndSettle();
      await t.tapAt(const Offset(10, 10));
      await t.pumpAndSettle();
      expect(s.isSpotted(DateTime(2026, 12, 17)), isFalse);
      expect(s.isRecorded(DateTime(2026, 12, 17)), isFalse);
    });
  });

  group('お問い合わせ', () {
    testWidgets('opens a mail to support', (t) async {
      Uri? sent;
      await t.pumpWidget(
        MaterialApp(
          home: HelpScreen(
            openMail: (u) async {
              sent = u;
              return true;
            },
          ),
        ),
      );
      await t.tap(find.byKey(const ValueKey('help-mail')));
      await t.pumpAndSettle();
      expect(sent?.scheme, 'mailto');
      expect(sent?.path, supportEmail);
      expect(sent.toString(), contains('subject='));
    });

    testWidgets('no mail app: the address is copied', (t) async {
      String? copied;
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      addTearDown(
        () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await t.pumpWidget(
        MaterialApp(home: HelpScreen(openMail: (_) async => false)),
      );
      await t.tap(find.byKey(const ValueKey('help-mail')));
      await t.pump();
      expect(copied, supportEmail);
      expect(find.text('メールアドレスをコピーしました'), findsOneWidget);
      await t.pumpAndSettle(const Duration(seconds: 5));
    });
  });
}
