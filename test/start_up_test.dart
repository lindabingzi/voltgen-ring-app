import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voltgen_ring/main.dart';
import 'package:voltgen_ring/ring/qc_ring_device.dart';
import 'package:voltgen_ring/store/app_state.dart';

void main() {
  testWidgets('first launch without a ring build shows the setup', (t) async {
    final app = await startApp(
        real: false, openSaved: () async => AppState.empty());
    await t.pumpWidget(app);
    await t.pump();
    expect(find.text('はじめる'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 2));
  });

  testWidgets('a kept profile starts on the home tab', (t) async {
    final kv = MemoryKeyValues()
      ..values[AppState.profileKey] =
          '{"gender":"male","signIn":"line","setupDone":true}';
    final app =
        await startApp(real: false, openSaved: () => AppState.load(kv));
    await t.pumpWidget(app);
    await t.pump(const Duration(seconds: 1));
    expect(find.text('ホーム'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 2));
  });

  testWidgets('a ring that cannot be opened: a page with a retry, not blank',
      (t) async {
    var tries = 0;
    Future<QcRingDevice> broken() async {
      tries++;
      throw StateError('no disk');
    }

    final app = await startApp(
        real: true,
        openSaved: () async => AppState.empty(),
        openRing: broken);
    await t.pumpWidget(app);
    await t.pump();
    expect(find.text('アプリを開始できませんでした'), findsOneWidget);
    expect(tries, 1);
    await t.tap(find.text('もう一度試す'));
    await t.pump();
    await t.pump();
    expect(tries, 2);
    expect(find.text('もう一度試す'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  for (final scale in [1.0, 1.3]) {
    testWidgets('the retry page fits 320x568 at $scale', (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      t.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearAllTestValues);
      await t.pumpWidget(StartFailed(retry: () async => const SizedBox()));
      await t.pump();
      expect(t.takeException(), isNull);
      await t.tap(find.text('もう一度試す'));
      await t.pump();
      await t.pump();
      expect(find.text('もう一度試す'), findsNothing);
    });
  }
}
