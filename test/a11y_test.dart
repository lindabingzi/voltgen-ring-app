import 'dart:math' as math;
import 'dart:ui' show SemanticsAction, Tristate;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voltgen_ring/ring/cycle.dart';
import 'package:voltgen_ring/ring/cycle_store.dart';
import 'package:voltgen_ring/ring/ring_device.dart';
import 'package:voltgen_ring/screens/activity/interval_walk.dart';
import 'package:voltgen_ring/screens/activity/relax.dart';
import 'package:voltgen_ring/screens/activity_screen.dart';
import 'package:voltgen_ring/screens/cycle_screen.dart';
import 'package:voltgen_ring/screens/detail/metric_detail_screen.dart';
import 'package:voltgen_ring/screens/detail/metrics.dart';
import 'package:voltgen_ring/screens/home_screen.dart';
import 'package:voltgen_ring/screens/onboarding/code_screen.dart';
import 'package:voltgen_ring/screens/onboarding/contact_screen.dart';
import 'package:voltgen_ring/screens/onboarding/gender_screen.dart';
import 'package:voltgen_ring/screens/onboarding/setup_flow.dart';
import 'package:voltgen_ring/screens/onboarding/setup_services.dart';
import 'package:voltgen_ring/screens/settings/notify_screen.dart';
import 'package:voltgen_ring/screens/settings/settings_state.dart';
import 'package:voltgen_ring/screens/sleep_screen.dart';
import 'package:voltgen_ring/store/workout_store.dart';
import 'package:voltgen_ring/theme/look.dart';
import 'package:voltgen_ring/theme/tokens.dart';
import 'package:voltgen_ring/widgets/nav.dart';

// Screen reader, contrast, reduced motion and large text checks that
// the whole-app audit does not make by itself.

final today = DateTime(2026, 12, 12);

Widget _app(Widget home, {bool reduce = false, double scale = 1}) =>
    LookScope(
      look: Look.standard,
      child: MaterialApp(
        theme: buildTheme(),
        locale: const Locale('ja'),
        debugShowCheckedModeBanner: false,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: reduce,
            textScaler: TextScaler.linear(scale),
          ),
          child: child!,
        ),
        home: home,
      ),
    );

SetupFlow _flow() => SetupFlow(
      auth: FakeAuthService(delay: const Duration(milliseconds: 10)),
      rings: FakeRingSetup(),
      isIOS: true,
      onDone: (_, _) {},
    );

Future<void> _settle(WidgetTester t, [int quarters = 8]) async {
  for (var i = 0; i < quarters; i++) {
    await t.pump(const Duration(milliseconds: 250));
  }
}

SemanticsData _data(WidgetTester t, Finder f) =>
    t.getSemantics(f).getSemanticsData();

// WCAG 2.x relative luminance and contrast.
double _lum(Color c) {
  double ch(double v) =>
      v <= .03928 ? v / 12.92 : math.pow((v + .055) / 1.055, 2.4).toDouble();
  return .2126 * ch(c.r) + .7152 * ch(c.g) + .0722 * ch(c.b);
}

double contrast(Color a, Color b) {
  final x = _lum(a), y = _lum(b);
  return ((x > y ? x : y) + .05) / ((x > y ? y : x) + .05);
}

void main() {
  group('screen reader', () {
    testWidgets('the code boxes are one text field VoiceOver can type into',
        (t) async {
      final h = t.ensureSemantics();
      await t.pumpWidget(_app(CodeScreen(
          flow: _flow(), kind: ContactKind.phone, target: '09012345678')));
      await _settle(t);
      final field = find.bySemanticsLabel('確認コード 6 桁');
      expect(field, findsOneWidget);
      final d = _data(t, field);
      expect(d.flagsCollection.isTextField, isTrue);
      expect(d.hasAction(SemanticsAction.setText), isTrue);
      // Typed through the field, the boxes fill and are not read again.
      await t.enterText(find.byKey(const Key('code-field')), '123456');
      await t.pump();
      expect(_data(t, field).value, '123456');
      expect(find.bySemanticsLabel('1'), findsNothing);
      h.dispose();
    });

    testWidgets('the step is read once', (t) async {
      final h = t.ensureSemantics();
      await t.pumpWidget(_app(GenderScreen(flow: _flow())));
      await _settle(t);
      expect(find.bySemanticsLabel('ステップ 1 / 6'), findsOneWidget);
      expect(find.bySemanticsLabel('1 / 6'), findsNothing);
      h.dispose();
    });

    testWidgets('the cycle calendar says today, recorded and expected days',
        (t) async {
      final h = t.ensureSemantics();
      await t.binding.setSurfaceSize(const Size(390, 1400));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final store = CycleStore(CycleInfo(lastStart: DateTime(2026, 12, 2)),
          today: today);
      await t.pumpWidget(_app(CycleScreen(store: store, today: today)));
      await _settle(t);
      expect(find.bySemanticsLabel('12月12日、今日'), findsOneWidget);
      expect(find.bySemanticsLabel('12月2日、生理の記録あり'), findsOneWidget);
      expect(find.bySemanticsLabel('12月30日、生理の予定'), findsOneWidget);
      // The weekday row and the legend are not read on their own.
      expect(find.bySemanticsLabel('予定'), findsNothing);
      expect(find.bySemanticsLabel('水'), findsNothing);
      h.dispose();
    });

    testWidgets('a switch row is one node with its name and state',
        (t) async {
      final h = t.ensureSemantics();
      await t.pumpWidget(_app(NotifyScreen(settings: AppSettings())));
      await _settle(t);
      final d = _data(t, find.bySemanticsLabel(RegExp('^今週のまとめ')));
      expect(d.flagsCollection.isToggled != Tristate.none, isTrue);
      expect(d.flagsCollection.isToggled == Tristate.isTrue, isTrue);
      h.dispose();
    });

    testWidgets('a page title is a header, apart from the back button',
        (t) async {
      final h = t.ensureSemantics();
      await t.pumpWidget(_app(MetricDetailScreen(
          ring: MockRingDevice(), today: today, metric: Metric.steps)));
      await _settle(t);
      expect(find.bySemanticsLabel('戻る'), findsOneWidget);
      final title = _data(t, find.bySemanticsLabel('歩数').first);
      expect(title.flagsCollection.isHeader, isTrue);
      h.dispose();
    });

    testWidgets('each chart reads as one line with its key number',
        (t) async {
      final h = t.ensureSemantics();
      await t.pumpWidget(_app(MetricDetailScreen(
          ring: MockRingDevice(),
          today: today,
          metric: Metric.sleep,
          initial: DetailRange.week)));
      await _settle(t);
      expect(find.bySemanticsLabel(RegExp(r'^睡眠時間のグラフ、最長 \d+ 時間 \d+ 分$')),
          findsOneWidget);
      // Axis labels are not read one by one, the big value is spoken.
      expect(t.widget<Text>(find.byKey(const ValueKey('detail-big'))).semanticsLabel,
          matches(RegExp(r'^\d+ 時間 \d+ 分$')));

      await t.pumpWidget(_app(Scaffold(
          body: HomeScreen(ring: MockRingDevice(), today: today))));
      await _settle(t);
      expect(find.bySemanticsLabel(RegExp(r'^眠りの流れのグラフ、.*深い睡眠 ')),
          findsOneWidget);
      expect(find.bySemanticsLabel('覚醒'), findsNothing);
      h.dispose();
    });

    testWidgets('the night flow steps through its stages', (t) async {
      final h = t.ensureSemantics();
      await t.binding.setSurfaceSize(const Size(390, 1600));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(_app(Scaffold(
          body: SleepScreen(ring: MockRingDevice(), day: today))));
      await _settle(t);
      final chart = find.bySemanticsLabel(RegExp('^ひと晩の流れのグラフ'));
      final before = _data(t, chart).value;
      expect(before, isNotEmpty);
      t.getSemantics(chart).owner!.performAction(
          t.getSemantics(chart).id, SemanticsAction.increase);
      await t.pump();
      expect(_data(t, chart).value, isNot(before));
      // The hero reads its value right after its name.
      expect(find.bySemanticsLabel(RegExp(r'^睡眠時間 \d+ 時間 \d+ 分、')),
          findsOneWidget);
      h.dispose();
    });

    testWidgets('label before value in figures and entries', (t) async {
      final h = t.ensureSemantics();
      await t.pumpWidget(_app(const IntervalSummaryScreen(
          plan: IntervalPlan(), walked: Duration(minutes: 30))));
      await _settle(t);
      expect(find.bySemanticsLabel('時間 30 分 0 秒'), findsOneWidget);
      expect(find.bySemanticsLabel('早歩き 5 回'), findsOneWidget);

      await t.pumpWidget(_app(Scaffold(
          body: ActivityScreen(today: today, store: MemoryWorkoutStore()))));
      await _settle(t);
      expect(find.bySemanticsLabel('メリハリウォーク、おすすめ ・ 30 分'),
          findsOneWidget);
      h.dispose();
    });
  });

  group('contrast', () {
    const light = {'card': Tk.card, 'ground': Tk.ground};
    test('body text greys reach 4.5:1 on the light surfaces', () {
      for (final MapEntry(key: n, value: c) in {
        'ink': Tk.ink,
        'grey1': Tk.grey1,
        'grey2': Tk.grey2,
        'alert': Tk.alert,
        'cycleDeep': Tk.cycleDeep,
      }.entries) {
        for (final MapEntry(key: bn, value: b) in light.entries) {
          expect(contrast(c, b), greaterThanOrEqualTo(4.5), reason: '$n on $bn');
        }
      }
      // grey1 also labels the segmented track; and the soft hero.
      expect(contrast(Tk.grey1, Tk.line), greaterThanOrEqualTo(4.5));
      expect(contrast(Look.soft.onHeroSub, const Color(0xFFFCEFF2)),
          greaterThanOrEqualTo(4.5));
      expect(contrast(Look.standard.onHeroSub, Tk.heroTop),
          greaterThanOrEqualTo(4.5));
      expect(contrast(Look.soft.accent, Tk.card), greaterThanOrEqualTo(4.5));
    });

    test('text on data fills', () {
      expect(contrast(Tk.ink, Tk.cycle), greaterThanOrEqualTo(4.5));
      expect(contrast(Tk.ink, Tk.sleepDeep), greaterThanOrEqualTo(4.5));
      expect(
          contrast(Tk.alert,
              Color.alphaBlend(Tk.heart.withValues(alpha: .08), Tk.ground)),
          greaterThanOrEqualTo(4.5));
    });
  });

  group('reduced motion', () {
    testWidgets('a pushed page is there at once', (t) async {
      await t.pumpWidget(_app(
          reduce: true,
          Builder(
              builder: (context) => Scaffold(
                    body: TextButton(
                        onPressed: () => Navigator.of(context).push(
                            pushRoute<void>(const Scaffold(body: Text('next')))),
                        child: const Text('go')),
                  ))));
      await t.tap(find.text('go'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 16));
      expect(find.text('next'), findsOneWidget);
      expect(
          find.ancestor(
              of: find.text('next'), matching: find.byType(FadeTransition)),
          findsNothing);
      expect(
          find.ancestor(
              of: find.text('next'), matching: find.byType(SlideTransition)),
          findsNothing);
    });

    testWidgets('the relax ring stays still', (t) async {
      await t.pumpWidget(
          _app(reduce: true, const RelaxSessionScreen(total: Duration(minutes: 1))));
      final a = t.widget<BreathRing>(find.byType(BreathRing)).scale;
      await t.pump(const Duration(seconds: 2));
      final b = t.widget<BreathRing>(find.byType(BreathRing)).scale;
      expect(a, b);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(minutes: 1));
    });

    testWidgets('the night chart is drawn whole at once', (t) async {
      await t.pumpWidget(_app(
          reduce: true,
          Scaffold(body: HomeScreen(ring: MockRingDevice(), today: today))));
      await t.pump();
      await t.pump();
      final tween = t.widget<TweenAnimationBuilder<double>>(
          find.byType(TweenAnimationBuilder<double>));
      expect(tween.tween.begin, 1);
    });
  });

  group('large text', () {
    testWidgets('home numbers stay large at 2.0 on a small phone',
        (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(
          scale: 2,
          Scaffold(body: HomeScreen(ring: MockRingDevice(), today: today))));
      await _settle(t);
      await t.scrollUntilVisible(find.textContaining('6,840', findRichText: true), 100,
          scrollable: find.byType(Scrollable).first);
      for (final n in ['58', '42', '6,840']) {
        final p = t.renderObject<RenderParagraph>(
            find.textContaining(n, findRichText: true).first);
        final fit = p.parent;
        var shrink = 1.0;
        RenderObject? o = fit;
        while (o != null && o is! RenderFittedBox) {
          o = o.parent;
        }
        if (o is RenderFittedBox) {
          shrink = o.size.width / p.size.width;
        }
        // At least 1.5 x the 1.0 size (before: 6,840 歩 at 0.21 x 2.0).
        expect(shrink * 2, greaterThanOrEqualTo(1.5), reason: n);
      }
    });
  });
}
