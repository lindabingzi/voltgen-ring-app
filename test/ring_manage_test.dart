import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voltgen_ring/profile.dart';
import 'package:voltgen_ring/ring/models.dart';
import 'package:voltgen_ring/ring/ring_device.dart';
import 'package:voltgen_ring/screens/onboarding/bluetooth_screen.dart';
import 'package:voltgen_ring/screens/onboarding/name_screen.dart';
import 'package:voltgen_ring/screens/onboarding/search_screen.dart';
import 'package:voltgen_ring/screens/onboarding/select_screen.dart';
import 'package:voltgen_ring/screens/onboarding/setup_services.dart';
import 'package:voltgen_ring/screens/settings/ring_manage_screen.dart';
import 'package:voltgen_ring/theme/tokens.dart';

const _none = RingStatus(link: RingLink.disconnected);
const _on = RingStatus(link: RingLink.connected, batteryPercent: 64);

/// A ring whose status the test sets, and whose sync can be held or fail.
class _Ring implements RingDevice {
  _Ring([this._latest = _none]);
  RingStatus _latest;
  final _ctl = StreamController<RingStatus>.broadcast();
  int syncs = 0;
  Object? failSync;
  Completer<void>? hold;

  void set(RingStatus s) {
    _latest = s;
    _ctl.add(s);
  }

  @override
  Stream<RingStatus> get status async* {
    yield _latest;
    yield* _ctl.stream;
  }

  @override
  Future<void> sync() async {
    syncs++;
    final before = _latest;
    set(RingStatus(
        link: RingLink.syncing,
        batteryPercent: before.batteryPercent,
        name: before.name));
    await (hold?.future ??
        Future<void>.delayed(const Duration(milliseconds: 300)));
    set(before);
    if (failSync != null) throw failSync!;
  }

  @override
  Future<DailySummary> summaryFor(DateTime day) => throw UnimplementedError();
}

/// The fake pairing service, joined to [_Ring] the way the real one is:
/// connecting changes the ring's status.
class _Setup extends FakeRingSetup {
  _Setup(this.ring, {super.rings, super.bluetoothGranted});
  final _Ring ring;
  bool failConnect = false;
  bool failImport = false;
  int asks = 0, connects = 0, imports = 0;

  @override
  Future<bool> requestBluetooth() {
    asks++;
    return super.requestBluetooth();
  }

  @override
  Future<void> connect(FoundRing r) async {
    connects++;
    await super.connect(r);
    if (failConnect) throw StateError('no answer');
    ring.set(_on);
  }

  @override
  Stream<double> importHistory() {
    imports++;
    if (failImport) return Stream.error(StateError('lost'));
    return super.importHistory();
  }
}

Future<void> _open(
  WidgetTester tester, {
  required RingDevice ring,
  Profile? profile,
  RingSetup? setup,
  Future<void> Function()? onForget,
}) async {
  await tester.pumpWidget(MaterialApp(
    theme: buildTheme(),
    home: RingManageScreen(
      ring: ring,
      profile: profile ?? Profile(),
      setup: setup,
      onForget: onForget,
    ),
  ));
  await tester.pump();
}

Future<void> _wait(WidgetTester tester, [int ms = 400]) =>
    tester.pump(Duration(milliseconds: ms));

/// Taps and lets the page change finish.
Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.tap(f);
  await tester.pump();
  await _wait(tester);
}

/// つなぐ → 許可する → (scan, settle) → the list of rings.
Future<void> _toSelect(WidgetTester tester) async {
  await _tap(tester, find.text('リングをつなぐ'));
  expect(find.byType(BluetoothScreen), findsOneWidget);
  await _tap(tester, find.text('許可する'));
  expect(find.byType(SearchScreen), findsOneWidget);
  await tester.pump(const Duration(milliseconds: 1500));
  await tester.pump(const Duration(seconds: 2));
  await _wait(tester);
  expect(find.byType(SelectScreen), findsOneWidget);
}

Future<void> _toName(WidgetTester tester) async {
  await _toSelect(tester);
  await tester.tap(find.text('接続').first);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
  await _wait(tester);
  expect(find.byType(NameScreen), findsOneWidget);
}

void main() {
  group('Profile.setRingName', () {
    test('trims, blank becomes null, tells listeners once per change', () {
      final p = Profile();
      var told = 0;
      p.addListener(() => told++);
      p.setRingName('  ルナ ');
      expect(p.ringName, 'ルナ');
      p.setRingName('ルナ');
      expect(told, 1);
      p.setRingName('   ');
      expect(p.ringName, isNull);
      p.setRingName(null);
      expect(told, 2);
      expect(Profile.fromJson(p.toJson()).ringName, isNull);
    });
  });

  group('hasRing', () {
    test('a name, a link, or a reading means a ring', () {
      expect(hasRing(_none, Profile()), isFalse);
      expect(hasRing(null, Profile()), isFalse);
      expect(hasRing(_none, Profile(ringName: 'ルナ')), isTrue);
      expect(hasRing(_on, Profile()), isTrue);
      expect(
          hasRing(const RingStatus(link: RingLink.connecting), Profile()),
          isTrue);
      expect(
          hasRing(
              const RingStatus(link: RingLink.disconnected, name: 'R1_A1F3'),
              Profile()),
          isTrue);
    });
  });

  group('with a ring', () {
    testWidgets('shows name, link, battery and three rows', (tester) async {
      await _open(tester, ring: MockRingDevice(), onForget: () async {});
      // Unnamed: title and card both read リング; the ring's own ルナ
      // is not shown.
      expect(find.text('リング'), findsNWidgets(2));
      expect(find.text('ルナ'), findsNothing);
      expect(find.text('接続中'), findsOneWidget);
      expect(find.text('78%'), findsOneWidget);
      expect(find.text('名前を変える'), findsOneWidget);
      expect(find.text('今すぐ同期'), findsOneWidget);
      expect(find.text('リングを外す'), findsOneWidget);
      expect(find.text('リングをつなぐ'), findsNothing);
      // Peer rows: one height, one trailing chevron each.
      final rows = ['ring-rename', 'ring-sync', 'ring-forget']
          .map((k) => find.byKey(ValueKey(k)));
      expect(rows.map((r) => tester.getSize(r).height).toSet(), hasLength(1));
      for (final r in rows) {
        expect(
            find.descendant(
                of: r, matching: find.byIcon(Icons.chevron_right)),
            findsOneWidget);
      }
    });

    testWidgets('the name from the profile wins; 未接続 without a link',
        (tester) async {
      await _open(
        tester,
        ring: MockRingDevice(
            initial:
                const RingStatus(link: RingLink.disconnected, name: 'ルナ')),
        profile: Profile(ringName: 'ソラ'),
      );
      expect(find.text('ソラ'), findsOneWidget);
      expect(find.text('ルナ'), findsNothing);
      expect(find.text('未接続'), findsOneWidget);
      expect(find.textContaining('%'), findsNothing);
    });

    testWidgets('no name anywhere: リング', (tester) async {
      await _open(tester, ring: _Ring(_on));
      expect(find.text('リング'), findsNWidgets(2)); // title and card
      expect(find.text('64%'), findsOneWidget);
    });

    testWidgets('without onForget there is no 外す row', (tester) async {
      await _open(tester, ring: MockRingDevice());
      expect(find.text('リングを外す'), findsNothing);
      expect(find.text('今すぐ同期'), findsOneWidget);
    });

    testWidgets('battery follows the status stream', (tester) async {
      final ring = _Ring(_on);
      await _open(tester, ring: ring);
      ring.set(const RingStatus(link: RingLink.connected, batteryPercent: 12));
      await tester.pump();
      await tester.pump();
      expect(find.text('12%'), findsOneWidget);
    });
  });

  group('rename', () {
    Future<Profile> openRename(WidgetTester tester, {String? name}) async {
      final p = Profile(ringName: name);
      await _open(tester, ring: MockRingDevice(), profile: p);
      await _tap(tester, find.text('名前を変える'));
      expect(find.byType(NameScreen), findsOneWidget);
      return p;
    }

    testWidgets('starts from the current name and saves the new one',
        (tester) async {
      final p = await openRename(tester, name: 'ソラ');
      var told = 0;
      p.addListener(() => told++);
      expect(find.widgetWithText(TextField, 'ソラ'), findsOneWidget);
      // No step bar and no あとで when only the name is changed.
      expect(find.textContaining('/ 6'), findsNothing);
      expect(find.text('あとで'), findsNothing);
      await tester.enterText(find.byType(TextField), '  ハル  ');
      await tester.pump();
      await _tap(tester, find.text('この名前にする'));
      expect(p.ringName, 'ハル');
      expect(told, 1);
      expect(find.byType(NameScreen), findsNothing);
      expect(find.text('ハル'), findsOneWidget);
    });

    testWidgets('empty or spaces cannot be saved', (tester) async {
      final p = await openRename(tester, name: 'ソラ');
      for (final t in ['', '   ', '　']) {
        await tester.enterText(find.byType(TextField), t);
        await tester.pump();
        await tester.tap(find.text('この名前にする'));
        await _wait(tester);
        expect(find.byType(NameScreen), findsOneWidget, reason: '"$t"');
        expect(p.ringName, 'ソラ');
      }
    });

    testWidgets('long names stop at $maxRingName characters', (tester) async {
      final p = await openRename(tester);
      await tester.enterText(find.byType(TextField), 'あいうえおかきくけこさしすせそ');
      await tester.pump();
      expect(find.text('$maxRingName / $maxRingName'), findsOneWidget);
      await _tap(tester, find.text('この名前にする'));
      expect(p.ringName, 'あいうえおかきくけこ');
    });

    testWidgets('emoji count as one character each', (tester) async {
      final p = await openRename(tester);
      await tester.enterText(find.byType(TextField), '👨‍👩‍👧‍👦🌙ルナ');
      await tester.pump();
      expect(find.text('4 / $maxRingName'), findsOneWidget);
      await _tap(tester, find.text('この名前にする'));
      expect(p.ringName, '👨‍👩‍👧‍👦🌙ルナ');
      expect(tester.takeException(), isNull);
    });

    testWidgets('back keeps the old name', (tester) async {
      final p = await openRename(tester, name: 'ソラ');
      await tester.enterText(find.byType(TextField), 'ハル');
      await _tap(tester, find.bySemanticsLabel('戻る').last);
      expect(find.byType(NameScreen), findsNothing);
      expect(p.ringName, 'ソラ');
    });

    testWidgets('two quick taps open and save once', (tester) async {
      final p = Profile(ringName: 'ソラ');
      await _open(tester, ring: MockRingDevice(), profile: p);
      await tester.tap(find.text('名前を変える'));
      await tester.tap(find.text('名前を変える'), warnIfMissed: false);
      await tester.pump();
      await _wait(tester);
      expect(find.byType(NameScreen), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'ハル');
      await tester.pump();
      await tester.tap(find.text('この名前にする'));
      await tester.tap(find.text('この名前にする'), warnIfMissed: false);
      await tester.pump();
      await _wait(tester);
      // Still on リング: the second tap did not pop it too.
      expect(find.text('今すぐ同期'), findsOneWidget);
      expect(p.ringName, 'ハル');
    });
  });

  group('sync', () {
    testWidgets('shows 同期中 from the status stream, then clears',
        (tester) async {
      final ring = _Ring(_on)..hold = Completer<void>();
      await _open(tester, ring: ring);
      expect(find.text('同期中'), findsNothing);
      await tester.tap(find.text('今すぐ同期'));
      await tester.pump();
      expect(find.text('同期中'), findsOneWidget);
      // A second tap while it runs does not start another.
      await tester.tap(find.text('今すぐ同期'));
      await tester.pump();
      expect(ring.syncs, 1);
      ring.hold!.complete();
      await tester.pump();
      await tester.pump();
      expect(find.text('同期中'), findsNothing);
      expect(find.text('同期できませんでした'), findsNothing);
    });

    testWidgets('a sync started elsewhere shows too', (tester) async {
      final ring = _Ring(_on);
      await _open(tester, ring: ring);
      ring.set(const RingStatus(link: RingLink.syncing, batteryPercent: 64));
      await tester.pump();
      await tester.pump();
      expect(find.text('同期中'), findsOneWidget);
      ring.set(_on);
      await tester.pump();
      await tester.pump();
      expect(find.text('同期中'), findsNothing);
    });

    testWidgets('failure says so in a few words and can be tried again',
        (tester) async {
      final ring = _Ring(_on)..failSync = StateError('ring not connected');
      await _open(tester, ring: ring);
      await tester.tap(find.text('今すぐ同期'));
      await tester.pump();
      await _wait(tester);
      await tester.pump();
      expect(find.text('同期できませんでした'), findsOneWidget);
      expect(find.text('同期中'), findsNothing);
      ring.failSync = null;
      await tester.pump(const Duration(seconds: 3));
      await tester.tap(find.text('今すぐ同期'));
      await tester.pump();
      await _wait(tester);
      expect(ring.syncs, 2);
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('leaving while it runs does not throw', (tester) async {
      final ring = _Ring(_on)..hold = Completer<void>();
      await _open(tester, ring: ring);
      await tester.tap(find.text('今すぐ同期'));
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      ring.hold!.completeError(StateError('gone'));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  });

  group('unpair', () {
    testWidgets('confirm → forgets, clears the name, shows つなぐ',
        (tester) async {
      final ring = _Ring(_on);
      final p = Profile(ringName: 'ソラ');
      var forgot = 0;
      await _open(tester,
          ring: ring,
          profile: p,
          setup: _Setup(ring),
          onForget: () async {
            forgot++;
            ring.set(_none);
          });
      await _tap(tester, find.text('リングを外す'));
      expect(find.text('リングを外しますか？'), findsOneWidget);
      expect(find.text('外す'), findsOneWidget);
      expect(find.text('キャンセル'), findsOneWidget);
      await _tap(tester, find.text('外す'));
      expect(forgot, 1);
      expect(p.ringName, isNull);
      expect(find.text('未設定'), findsOneWidget);
      expect(find.text('リングをつなぐ'), findsOneWidget);
      expect(find.text('リングを外す'), findsNothing);
    });

    testWidgets('キャンセル keeps everything', (tester) async {
      final p = Profile(ringName: 'ソラ');
      var forgot = 0;
      await _open(tester,
          ring: MockRingDevice(), profile: p, onForget: () async => forgot++);
      await _tap(tester, find.text('リングを外す'));
      await _tap(tester, find.text('キャンセル'));
      expect(forgot, 0);
      expect(p.ringName, 'ソラ');
      expect(find.text('ソラ'), findsOneWidget);
      // And it can be asked again.
      await _tap(tester, find.text('リングを外す'));
      expect(find.text('リングを外しますか？'), findsOneWidget);
    });

    testWidgets('tapping outside the dialog cancels', (tester) async {
      var forgot = 0;
      await _open(tester,
          ring: MockRingDevice(), onForget: () async => forgot++);
      await _tap(tester, find.text('リングを外す'));
      await tester.tapAt(const Offset(5, 5));
      await tester.pump();
      await _wait(tester);
      expect(find.text('リングを外しますか？'), findsNothing);
      expect(forgot, 0);
    });

    testWidgets('two quick taps ask once; forget runs once', (tester) async {
      var forgot = 0;
      final gate = Completer<void>();
      await _open(tester,
          ring: MockRingDevice(),
          onForget: () {
            forgot++;
            return gate.future;
          });
      await tester.tap(find.text('リングを外す'));
      await tester.tap(find.text('リングを外す'), warnIfMissed: false);
      await tester.pump();
      await _wait(tester);
      expect(find.text('リングを外しますか？'), findsOneWidget);
      await _tap(tester, find.text('外す'));
      // Still forgetting: another tap on the row does nothing.
      await tester.tap(find.text('リングを外す'));
      await tester.pump();
      await _wait(tester);
      expect(find.text('リングを外しますか？'), findsNothing);
      gate.complete();
      await tester.pump();
      expect(forgot, 1);
    });

    testWidgets('a failed forget keeps the name and says so', (tester) async {
      final p = Profile(ringName: 'ソラ');
      await _open(tester,
          ring: MockRingDevice(),
          profile: p,
          onForget: () async => throw StateError('bridge'));
      await _tap(tester, find.text('リングを外す'));
      await _tap(tester, find.text('外す'));
      expect(find.text('外せませんでした'), findsOneWidget);
      expect(p.ringName, 'ソラ');
      expect(find.text('ソラ'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
    });
  });

  group('without a ring', () {
    testWidgets('one action: つなぐ', (tester) async {
      final ring = _Ring();
      await _open(tester, ring: ring, setup: _Setup(ring));
      expect(find.text('未設定'), findsOneWidget);
      expect(find.text('リングをつなぐ'), findsOneWidget);
      expect(find.text('名前を変える'), findsNothing);
      expect(find.text('今すぐ同期'), findsNothing);
      expect(find.text('リングを外す'), findsNothing);
    });

    testWidgets('no pairing in this build: the page without つなぐ',
        (tester) async {
      await _open(tester, ring: _Ring(), onForget: () async {});
      expect(find.text('未設定'), findsOneWidget);
      expect(find.text('リングをつなぐ'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a ring that appears by itself replaces つなぐ', (tester) async {
      final ring = _Ring();
      await _open(tester, ring: ring, setup: _Setup(ring));
      ring.set(_on);
      await tester.pump();
      await tester.pump();
      expect(find.text('リングをつなぐ'), findsNothing);
      expect(find.text('今すぐ同期'), findsOneWidget);
    });
  });

  group('pairing', () {
    testWidgets('Bluetooth → 探す → 選ぶ → 名前 → first sync → リング',
        (tester) async {
      final ring = _Ring();
      final setup = _Setup(ring);
      final p = Profile();
      await _open(tester, ring: ring, profile: p, setup: setup);
      await _tap(tester, find.text('リングをつなぐ'));
      // The setup's own pages, counted 1 to 4.
      expect(find.byType(BluetoothScreen), findsOneWidget);
      expect(find.text('1 / 4'), findsOneWidget);
      await _tap(tester, find.text('許可する'));
      expect(find.text('2 / 4'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1500));
      await tester.pump(const Duration(seconds: 2));
      await _wait(tester);
      expect(find.text('3 / 4'), findsOneWidget);
      expect(find.text('A1F3'), findsOneWidget);
      await tester.tap(find.text('接続').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await _wait(tester);
      expect(find.text('4 / 4'), findsOneWidget);
      expect(find.textContaining('/ 6'), findsNothing);
      await tester.enterText(find.byType(TextField), ' ソラ ');
      await tester.pump();
      await _tap(tester, find.text('この名前にする'));
      // Back on リング with the new ring, copying its history.
      expect(find.byType(NameScreen), findsNothing);
      expect(find.byType(BluetoothScreen), findsNothing);
      expect(p.ringName, 'ソラ');
      expect(find.text('ソラ'), findsOneWidget);
      expect(find.text('接続中'), findsOneWidget);
      expect(find.text('64%'), findsOneWidget);
      expect(find.text('同期中'), findsOneWidget);
      expect(setup.imports, 1);
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('同期中'), findsNothing);
      expect(find.text('同期できませんでした'), findsNothing);
      expect(setup.asks, 1);
      expect(setup.connects, 1);
    });

    testWidgets('あとで on 名前 pairs without a name', (tester) async {
      final ring = _Ring();
      final setup = _Setup(ring);
      final p = Profile();
      await _open(tester, ring: ring, profile: p, setup: setup);
      await _toName(tester);
      await _tap(tester, find.text('あとで'));
      expect(p.ringName, isNull);
      expect(find.text('リング'), findsNWidgets(2)); // title and card
      expect(setup.imports, 1);
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('a first sync that fails says so; the ring stays paired',
        (tester) async {
      final ring = _Ring();
      final setup = _Setup(ring)..failImport = true;
      await _open(tester, ring: ring, setup: setup);
      await _toName(tester);
      await _tap(tester, find.text('あとで'));
      expect(find.text('同期できませんでした'), findsOneWidget);
      expect(find.text('同期中'), findsNothing);
      expect(find.text('今すぐ同期'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('Bluetooth refused: stays, hint shown, あとで returns',
        (tester) async {
      final ring = _Ring();
      await _open(tester,
          ring: ring, setup: _Setup(ring, bluetoothGranted: false));
      await _tap(tester, find.text('リングをつなぐ'));
      await _tap(tester, find.text('許可する'));
      expect(find.byType(BluetoothScreen), findsOneWidget);
      expect(find.text('スマホの設定で Bluetooth を許可してください'), findsOneWidget);
      await _tap(tester, find.text('あとで'));
      expect(find.byType(BluetoothScreen), findsNothing);
      expect(find.text('リングをつなぐ'), findsOneWidget);
    });

    testWidgets('nothing found: もう一度探す, or あとで back to リング',
        (tester) async {
      final ring = _Ring();
      final setup = _Setup(ring, rings: const []);
      await _open(tester, ring: ring, setup: setup);
      await _tap(tester, find.text('リングをつなぐ'));
      await _tap(tester, find.text('許可する'));
      await tester.pump(const Duration(seconds: 21));
      expect(find.text('リングが\n見つかりません'), findsOneWidget);
      await tester.tap(find.text('もう一度探す'));
      await tester.pump();
      expect(find.text('リングを\n探しています'), findsOneWidget);
      await tester.pump(const Duration(seconds: 21));
      await _tap(tester, find.text('あとで'));
      expect(find.byType(SearchScreen), findsNothing);
      expect(find.byType(BluetoothScreen), findsNothing);
      expect(find.text('リングをつなぐ'), findsOneWidget);
      expect(setup.imports, 0);
    });

    testWidgets('connect failure: says so, can retry, then goes on',
        (tester) async {
      final ring = _Ring();
      final setup = _Setup(ring)..failConnect = true;
      await _open(tester, ring: ring, setup: setup);
      await _toSelect(tester);
      await tester.tap(find.text('接続').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await _wait(tester);
      expect(find.text('つながりませんでした。もう一度お試しください'), findsOneWidget);
      expect(find.byType(SelectScreen), findsOneWidget);
      setup.failConnect = false;
      await tester.tap(find.text('接続').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await _wait(tester);
      expect(find.byType(NameScreen), findsOneWidget);
      expect(setup.connects, 2);
    });

    testWidgets('back from each page before connecting leaves no ring',
        (tester) async {
      final ring = _Ring();
      final setup = _Setup(ring);
      await _open(tester, ring: ring, setup: setup);
      // From Bluetooth.
      await _tap(tester, find.text('リングをつなぐ'));
      await _tap(tester, find.bySemanticsLabel('戻る').last);
      expect(find.byType(BluetoothScreen), findsNothing);
      expect(find.text('リングをつなぐ'), findsOneWidget);
      // From 探す, while it is still scanning: back to Bluetooth, and the
      // scan that was left does not open 選ぶ later.
      await _tap(tester, find.text('リングをつなぐ'));
      await _tap(tester, find.text('許可する'));
      await _tap(tester, find.bySemanticsLabel('戻る').last);
      expect(find.byType(SearchScreen), findsNothing);
      await tester.pump(const Duration(seconds: 5));
      expect(find.byType(SelectScreen), findsNothing);
      expect(find.byType(BluetoothScreen), findsOneWidget);
      await _tap(tester, find.bySemanticsLabel('戻る').last);
      expect(find.text('リングをつなぐ'), findsOneWidget);
      // From 選ぶ.
      await _toSelect(tester);
      await _tap(tester, find.bySemanticsLabel('戻る').last);
      expect(find.byType(BluetoothScreen), findsOneWidget);
      await _tap(tester, find.bySemanticsLabel('戻る').last);
      expect(find.text('リングをつなぐ'), findsOneWidget);
      expect(setup.connects, 0);
      expect(setup.imports, 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('back after connecting: the ring is paired and synced',
        (tester) async {
      final ring = _Ring();
      final setup = _Setup(ring);
      final p = Profile();
      await _open(tester, ring: ring, profile: p, setup: setup);
      await _toName(tester);
      await _tap(tester, find.bySemanticsLabel('戻る').last);
      expect(find.byType(SelectScreen), findsOneWidget);
      await _tap(tester, find.bySemanticsLabel('戻る').last);
      await _tap(tester, find.bySemanticsLabel('戻る').last);
      expect(find.byType(BluetoothScreen), findsNothing);
      expect(p.ringName, isNull);
      expect(find.text('リング'), findsNWidgets(2)); // title and card
      expect(find.text('リングをつなぐ'), findsNothing);
      expect(setup.imports, 1);
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('double taps open each page once', (tester) async {
      final ring = _Ring();
      final setup = _Setup(ring);
      final p = Profile();
      await _open(tester, ring: ring, profile: p, setup: setup);
      await tester.tap(find.text('リングをつなぐ'));
      await tester.tap(find.text('リングをつなぐ'), warnIfMissed: false);
      await tester.pump();
      await _wait(tester);
      expect(find.byType(BluetoothScreen), findsOneWidget);
      await tester.tap(find.text('許可する'));
      await tester.tap(find.text('許可する'), warnIfMissed: false);
      await tester.pump();
      await _wait(tester);
      expect(find.byType(SearchScreen), findsOneWidget);
      expect(setup.asks, 1);
      await tester.pump(const Duration(milliseconds: 1500));
      await tester.pump(const Duration(seconds: 2));
      await _wait(tester);
      await tester.tap(find.text('接続').first);
      await tester.tap(find.text('接続').last, warnIfMissed: false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await _wait(tester);
      expect(setup.connects, 1);
      expect(find.byType(NameScreen), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'ソラ');
      await tester.pump();
      await tester.tap(find.text('この名前にする'));
      await tester.tap(find.text('この名前にする'), warnIfMissed: false);
      await tester.pump();
      await _wait(tester);
      expect(find.text('今すぐ同期'), findsOneWidget);
      expect(setup.imports, 1);
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('unpair, then pair another ring', (tester) async {
      final ring = _Ring(_on);
      final setup = _Setup(ring);
      final p = Profile(ringName: 'ソラ');
      await _open(tester,
          ring: ring,
          profile: p,
          setup: setup,
          onForget: () async => ring.set(_none));
      await _tap(tester, find.text('リングを外す'));
      await _tap(tester, find.text('外す'));
      await _toName(tester);
      // The old name is not offered for the new ring.
      expect(find.widgetWithText(TextField, 'ソラ'), findsNothing);
      await tester.enterText(find.byType(TextField), 'ハル');
      await tester.pump();
      await _tap(tester, find.text('この名前にする'));
      expect(p.ringName, 'ハル');
      expect(find.text('リングを外す'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('unpairing during the first sync stops it quietly',
        (tester) async {
      final ring = _Ring();
      final setup = _Setup(ring);
      await _open(tester,
          ring: ring, setup: setup, onForget: () async => ring.set(_none));
      await _toName(tester);
      await _tap(tester, find.text('あとで'));
      expect(find.text('同期中'), findsOneWidget);
      await _tap(tester, find.text('リングを外す'));
      await _tap(tester, find.text('外す'));
      expect(find.text('リングをつなぐ'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('同期できませんでした'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('openRingManage pushes the page and back returns',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: GestureDetector(
              onTap: () => openRingManage(context,
                  ring: MockRingDevice(), profile: Profile()),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));
    await _tap(tester, find.text('open'));
    expect(find.byType(RingManageScreen), findsOneWidget);
    await _tap(tester, find.byKey(const ValueKey('back')));
    expect(find.byType(RingManageScreen), findsNothing);
  });

  // Small phone, enlarged text: nothing may overflow.
  for (final scale in const [1.0, 1.3, 2.0]) {
    testWidgets('layout 320 x$scale', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);

      // A ring with the longest name, syncing; rename; confirm.
      final ring = _Ring(const RingStatus(
          link: RingLink.syncing, batteryPercent: 100));
      final setup = _Setup(ring);
      final p = Profile(ringName: 'あいうえおかきくけこ');
      await _open(tester,
          ring: ring,
          profile: p,
          setup: setup,
          onForget: () async => ring.set(_none));
      // Large text pushes the rows below the fold.
      await tester.ensureVisible(find.text('同期中', skipOffstage: false));
      await tester.pump();
      expect(find.text('同期中'), findsOneWidget);
      await _tap(tester, find.text('名前を変える'));
      expect(find.byType(NameScreen), findsOneWidget);
      await _tap(tester, find.bySemanticsLabel('戻る').last);
      await tester.ensureVisible(find.text('リングを外す', skipOffstage: false));
      await tester.pump();
      await _tap(tester, find.text('リングを外す'));
      expect(find.text('リングを外しますか？'), findsOneWidget);
      await _tap(tester, find.text('外す'));

      // No ring, then every pairing page.
      expect(find.text('未設定'), findsOneWidget);
      await _tap(tester, find.text('リングをつなぐ'));
      await _tap(tester, find.text('許可する'));
      await tester.pump(const Duration(milliseconds: 1500));
      await tester.pump(const Duration(seconds: 2));
      await _wait(tester);
      expect(find.byType(SelectScreen), findsOneWidget);
      await tester.ensureVisible(find.text('接続').first);
      await tester.tap(find.text('接続').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await _wait(tester);
      expect(find.byType(NameScreen), findsOneWidget);
      await _tap(tester, find.text('あとで'));
      expect(find.byType(NameScreen), findsNothing);
      expect(find.text('今すぐ同期', skipOffstage: false), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('layout 320 x$scale: nothing found, Bluetooth refused',
        (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final ring = _Ring();
      await _open(tester,
          ring: ring,
          setup: _Setup(ring, rings: const [], bluetoothGranted: false));
      await _tap(tester, find.text('リングをつなぐ'));
      await _tap(tester, find.text('許可する'));
      expect(find.text('スマホの設定で Bluetooth を許可してください'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await _open(tester, ring: ring, setup: _Setup(ring, rings: const []));
      await _tap(tester, find.text('リングをつなぐ'));
      await _tap(tester, find.text('許可する'));
      await tester.pump(const Duration(seconds: 21));
      expect(find.text('もう一度探す'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
