import 'dart:async';

import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import 'device_auth.dart';
import 'notify/notifier.dart';
import 'notify/notify_host.dart';
import 'profile.dart';
import 'ring/activity.dart';
import 'ring/cycle.dart';
import 'ring/cycle_store.dart';
import 'ring/monitor_sync.dart';
import 'ring/qc_ring_device.dart';
import 'ring/qc_ring_setup.dart';
import 'ring/ring_device.dart';
import 'screens/activity_screen.dart';
import 'screens/cycle_screen.dart';
import 'screens/home_screen.dart';
import 'screens/me_screen.dart';
import 'screens/onboarding/setup_flow.dart';
import 'screens/onboarding/setup_services.dart';
import 'screens/settings/settings_state.dart';
import 'screens/sleep_screen.dart';
import 'store/app_state.dart';
import 'store/erase.dart';
import 'theme/look.dart';
import 'theme/tokens.dart';
import 'widgets/tab_icon.dart';

/// Login asks for a code that only a server can send. There is no server
/// yet, so a build for the real ring skips it (`LOGIN=true` turns it on).
const _loginReady = bool.fromEnvironment(
  'LOGIN',
  defaultValue: !bool.fromEnvironment('REAL_RING'),
);

/// `--dart-define=REAL_RING=true` talks to a real ring; otherwise fixtures.
/// Setup shows until it was finished once (sign-in is still the fake
/// one). A finished setup with no ring bound opens the app: the home
/// screen says the ring is not connected.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Notifications (lib/notify): the phone's notifier; tests leave it null.
  appNotifier = PluginNotifier();
  runApp(await startApp(real: const bool.fromEnvironment('REAL_RING')));
}

/// What the app shows first: reads what was kept and, with a real ring,
/// opens it.
Future<Widget> startApp({
  required bool real,
  Future<AppState> Function() openSaved = AppState.open,
  Future<QcRingDevice> Function() openRing = openQcRing,
  Future<void> Function() deleteRecords = deleteRecordFiles,
}) async {
  final saved = await openSaved();
  final profile = Profile.fromJson(saved[AppState.profileKey]);
  appSettings.restore(saved[AppState.settingsKey]);
  saved.follow(AppState.settingsKey, appSettings, appSettings.toJson);
  if (!real) {
    return VoltgenApp(
      ring: MockRingDevice(),
      showSetup: !profile.setupDone,
      profile: profile,
      saved: saved,
      deleteRecords: deleteRecords,
    );
  }
  // The monitoring settings follow whichever ring is open.
  MonitorSync? monitors;
  Future<QcRingDevice> open() async {
    // Stopped first: the old ring may be gone even when no new one
    // opens. Not awaited: its stream may never close (see _delete).
    final old = monitors;
    monitors = null;
    if (old != null) unawaited(old.stop());
    final ring = await openRing();
    monitors = MonitorSync(ring: ring, settings: appSettings)..start();
    return ring;
  }

  // A ring that does not open must not leave the screen blank.
  Future<Widget> withRing() async {
    try {
      return VoltgenApp(
        ring: await open(),
        showSetup: !profile.setupDone,
        profile: profile,
        saved: saved,
        deleteRecords: deleteRecords,
        reopenRing: open,
      );
    } catch (e) {
      debugPrint('start: ring unavailable ($e)');
      return StartFailed(retry: withRing);
    }
  }

  return withRing();
}

class VoltgenApp extends StatefulWidget {
  const VoltgenApp({
    super.key,
    required this.ring,
    this.now,
    this.cycle,
    this.look,
    this.showSetup = false,
    this.auth,
    this.ringSetup,
    this.profile,
    this.saved,
    this.deleteRecords,
    this.reopenRing,
  });
  final RingDevice ring;
  final DateTime? now;

  /// アカウントを削除 removes the record files with this. Null where
  /// there are none (tests, previews).
  final Future<void> Function()? deleteRecords;

  /// Opens the ring again after [deleteRecords] took its store away.
  final Future<RingDevice> Function()? reopenRing;

  /// What was kept from earlier launches, and where changes are written.
  final AppState? saved;

  /// A known last period start. Implies a woman's profile.
  final CycleInfo? cycle;

  /// Overrides the look; by default it follows the profile's gender.
  final Look? look;

  /// Start with the first-run setup (login, pairing, consent).
  final bool showSetup;
  final AuthService? auth;
  final RingSetup? ringSetup;
  final Profile? profile;

  @override
  State<VoltgenApp> createState() => _VoltgenAppState();
}

class _VoltgenAppState extends State<VoltgenApp> {
  late final Profile _profile =
      widget.profile ??
      Profile(gender: widget.cycle != null ? Gender.female : null);

  @override
  void initState() {
    super.initState();
    widget.saved?.follow(AppState.profileKey, _profile, _profile.toJson);
  }

  final _nav = GlobalKey<NavigatorState>();
  late RingDevice _ring = widget.ring;

  /// Follows [_ring], for the shell pages pushed on the navigator: they
  /// are not built again with this widget.
  late final _ringNow = ValueNotifier<RingDevice>(_ring);

  Widget _liveShell() =>
      ListenableBuilder(listenable: _ringNow, builder: (_, _) => _shell());

  @override
  void dispose() {
    _ringNow.dispose();
    super.dispose();
  }

  /// A ring that can be paired is paired by the setup.
  RingSetup get _rings {
    final ring = _ring;
    return widget.ringSetup ??
        (ring is RingPairing
            ? QcRingSetup(pairing: ring as RingPairing, device: ring)
            : FakeRingSetup());
  }

  // Built once: the setup keeps its answers while the app rebuilds.
  late final Widget _setup = _newSetup();

  /// A setup with no answers yet, starting at ようこそ.
  Widget _newSetup() => SetupFlow(
    auth: widget.auth ?? FakeAuthService(),
    login: widget.auth != null || _loginReady,
    rings: _rings,
    onDone: (context, result) {
      _profile.signedIn(
        result.account?.method,
        result.gender,
        ringName: result.ringName,
        healthConsent: result.healthConsent,
      );
      Navigator.of(context)
          .pushAndRemoveUntil(_fade(_liveShell()), (_) => false);
    },
  ).start();

  static Route<void> _fade(Widget page) => PageRouteBuilder<void>(
    transitionDuration: Tk.flowFade,
    pageBuilder: (_, _, _) => page,
    transitionsBuilder: (_, a, _, c) => FadeTransition(opacity: a, child: c),
  );

  /// After ログアウト or 削除: every page goes and a new setup starts.
  void _showSetup() =>
      _nav.currentState?.pushAndRemoveUntil(_fade(_newSetup()), (_) => false);

  /// The ログアウト or 削除 that is running. The account page can be left
  /// and opened again meanwhile: a second one waits for the first. A
  /// 削除 asked during a ログアウト still runs once that has ended.
  Future<void>? _leaving;
  bool _deleting = false;

  Future<void> _once(Future<void> Function() run, {bool delete = false}) {
    final running = _leaving;
    if (running != null && (_deleting || !delete)) return running;
    final next = running == null
        ? run()
        : running.catchError((Object _) {}).then((_) => run());
    _leaving = next;
    _deleting = delete;
    next.whenComplete(() {
      if (_leaving == next) _leaving = null;
    }).ignore();
    return next;
  }

  Future<void> _signOut() => _once(_doSignOut);

  /// Takes the notices back on ログアウト and 削除.
  final _notices = NotifyControl();

  /// ログアウト: sign-in and pairing go, so the setup can pair again.
  /// Records, settings and cycle records stay on the phone.
  Future<void> _doSignOut() async {
    // No summary of this account comes while signed out.
    await _notices.forget(appNotifier);
    final ring = _ring;
    if (ring is RingPairing) {
      // A ring that could not be unpaired can still be skipped in setup.
      try {
        await (ring as RingPairing).forget();
      } catch (e) {
        debugPrint('sign-out: ring not forgotten ($e)');
      }
    }
    _profile.signOut();
    _showSetup();
  }

  /// アカウントを削除: see [eraseEverything]. Throws, with the app as it
  /// was, when something could not be removed.
  Future<void> _delete() => _once(_doDelete, delete: true);

  Future<void> _doDelete() async {
    final ring = _ring;
    final pairing = ring is RingPairing ? ring as RingPairing : null;
    final reopen = widget.reopenRing;
    // Put back when the delete stops after they were forgotten.
    final profile = Profile.fromJson(_profile.toJson());
    final settings = appSettings.toJson();
    var forgot = false, records = false;
    // First, so no run writes the notify state back after the erase.
    await _notices.forget(appNotifier);
    try {
      await eraseEverything(
        saved: widget.saved,
        pairing: pairing,
        deleteRecords: widget.deleteRecords == null
            ? null
            : () {
                records = true;
                return widget.deleteRecords!();
              },
        forgetInMemory: () {
          forgot = true;
          _profile.clear();
          appSettings.restore(const {});
        },
      );
    } catch (_) {
      _notices.resume();
      if (forgot) {
        _profile.restore(profile);
        appSettings.restore(settings);
      }
      // Stopped after the ring was let go: its name must go with it.
      if (pairing != null) {
        try {
          if (await pairing.boundId() == null) _profile.setRingName(null);
        } catch (e) {
          debugPrint('delete: binding unknown ($e)');
        }
      }
      // Its file may be gone already, which closed the ring's store.
      if (records && reopen != null && !await _newRing(ring, reopen)) {
        _reopenFailed(reopen, then: _showShell);
      }
      rethrow;
    }
    // The ring wrote to a file that is gone now: it needs a new store.
    if (reopen != null && !await _newRing(ring, reopen)) {
      // The old ring is closed: nothing may pair through it.
      _reopenFailed(reopen, then: _showSetup);
      return;
    }
    _showSetup();
  }

  /// Closes [ring] and opens it again on a new store. False when it did
  /// not open.
  Future<bool> _newRing(
    RingDevice ring,
    Future<RingDevice> Function() reopen,
  ) async {
    try {
      // The old one lets go of the channel first; the new one then
      // listens on it. Its streams may take longer to end, or never
      // do while a page still listens: that is not waited for.
      if (ring is QcRingDevice) {
        unawaited(
          ring.dispose().catchError((Object e) {
            debugPrint('delete: old ring not closed ($e)');
          }),
        );
      }
      final next = await reopen();
      if (mounted) setState(() => _ring = _ringNow.value = next);
      return true;
    } catch (e) {
      debugPrint('delete: ring not reopened ($e)');
      return false;
    }
  }

  /// The app again, on the ring that is open now.
  void _showShell() =>
      _nav.currentState?.pushAndRemoveUntil(_fade(_liveShell()), (_) => false);

  /// アプリを開始できませんでした until a ring opens; then [then].
  void _reopenFailed(
    Future<RingDevice> Function() reopen, {
    required void Function() then,
  }) {
    Future<Widget> retry() async {
      try {
        final next = await reopen();
        if (!mounted) return const SizedBox.shrink();
        setState(() => _ring = _ringNow.value = next);
        then();
        return const SizedBox.shrink();
      } catch (e) {
        debugPrint('delete: ring not reopened ($e)');
        return StartFailed(retry: retry);
      }
    }

    _nav.currentState?.pushAndRemoveUntil(
      _fade(StartFailed(retry: retry)),
      (_) => false,
    );
  }

  @override
  void didUpdateWidget(VoltgenApp old) {
    super.didUpdateWidget(old);
    if (old.ring != widget.ring) _ring = _ringNow.value = widget.ring;
    if (old.cycle == null && widget.cycle != null && widget.profile == null) {
      _profile.setGender(Gender.female);
    }
  }

  Widget _shell() {
    Widget shell(DateTime today) => Shell(
      ring: _ring,
      today: today,
      cycle: widget.cycle,
      profile: _profile,
      saved: widget.saved,
      onSignOut: _signOut,
      onDelete: _delete,
      ringSetup: _ring is RingPairing ? _rings : null,
      onForget: _ring is RingPairing ? (_ring as RingPairing).forget : null,
      boundId: _ring is RingPairing ? (_ring as RingPairing).boundId : null,
    );
    // Notifications (lib/notify): schedules after syncs, opens 今週のまとめ.
    return NotifyHost(
      ring: _ring,
      settings: appSettings,
      notifier: appNotifier,
      saved: widget.saved,
      control: _notices,
      child: widget.now != null ? shell(widget.now!) : _LiveDay(builder: shell),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _profile,
      builder: (context, _) => LookScope(
        look:
            widget.look ??
            (_profile.gender == Gender.female ? Look.soft : Look.standard),
        child: MaterialApp(
          title: 'VOLTGEN',
          navigatorKey: _nav,
          debugShowCheckedModeBanner: false,
          locale: const Locale('ja'),
          theme: buildTheme(),
          home: widget.showSetup ? _setup : _shell(),
        ),
      ),
    );
  }
}

/// Follows the calendar: the day moves on at midnight and when the app
/// comes back from the background, so the morning never shows yesterday.
class _LiveDay extends StatefulWidget {
  const _LiveDay({required this.builder});
  final Widget Function(DateTime today) builder;

  @override
  State<_LiveDay> createState() => _LiveDayState();
}

class _LiveDayState extends State<_LiveDay> with WidgetsBindingObserver {
  DateTime _today = clock.now();
  Timer? _midnight;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _arm();
  }

  void _arm() {
    _midnight?.cancel();
    final now = clock.now();
    final next = DateTime(now.year, now.month, now.day + 1);
    _midnight = Timer(
      next.difference(now) + const Duration(seconds: 1),
      _check,
    );
  }

  void _check() {
    final now = clock.now();
    if (!DateUtils.isSameDay(now, _today)) setState(() => _today = now);
    _arm();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _midnight?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(_today);
}

class Shell extends StatefulWidget {
  const Shell({
    super.key,
    required this.ring,
    required this.today,
    this.cycle,
    this.profile,
    this.saved,
    this.onSignOut,
    this.onDelete,
    this.ringSetup,
    this.onForget,
    this.boundId,
  });
  final RingDevice ring;
  final DateTime today;

  /// Pairing and unpairing from マイページ.
  final RingSetup? ringSetup;
  final Future<void> Function()? onForget;
  final Future<String?> Function()? boundId;

  /// ログアウト and アカウントを削除 on マイページ.
  final Future<void> Function()? onSignOut, onDelete;
  final CycleInfo? cycle;
  final Profile? profile;
  final AppState? saved;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;
  final _seen = {0};
  // Always there, so what she recorded survives a change of 性別; shown
  // only for a woman's profile.
  late CycleStore _cycle = _openCycle();

  /// What she recorded earlier comes back; every change is written.
  CycleStore _openCycle() {
    final store = CycleStore(
      widget.cycle,
      today: widget.today,
      authenticate: () => deviceAuthenticate(reason: cycleUnlockReason),
    );
    final saved = widget.saved;
    if (saved != null) {
      store.restore(saved[AppState.cycleKey]);
      saved.follow(AppState.cycleKey, store, store.toJson);
    }
    return store;
  }

  late final Profile _profile =
      widget.profile ??
      Profile(gender: widget.cycle != null ? Gender.female : null);

  @override
  void initState() {
    super.initState();
    _profile.addListener(_changed);
  }

  void _changed() => setState(() {});

  @override
  void didUpdateWidget(Shell old) {
    super.didUpdateWidget(old);
    if (old.cycle != widget.cycle) {
      _cycle.dispose();
      _cycle = _openCycle();
      if (widget.profile == null && widget.cycle != null) {
        _profile.setGender(Gender.female);
      }
    }
  }

  @override
  void dispose() {
    _profile.removeListener(_changed);
    _cycle.dispose();
    super.dispose();
  }

  static const _tabs = ['ホーム', '睡眠', '運動＆休息', 'マイページ'];

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(
        ring: widget.ring,
        today: widget.today,
        ringName: _profile.ringName,
        cycle: _profile.gender == Gender.female ? _cycle : null,
      ),
      SleepScreen(ring: widget.ring, day: widget.today),
      // Workouts: demo rows for the mock ring only; saved sessions come
      // from the WorkoutStore that ActivityScreen opens itself.
      ActivityScreen(
        today: widget.today,
        recent: widget.ring is MockRingDevice ? fixtureWorkouts() : const [],
      ),
      MeScreen(
        ring: widget.ring,
        today: widget.today,
        profile: _profile,
        onSignOut: widget.onSignOut,
        onDelete: widget.onDelete,
        ringSetup: widget.ringSetup,
        onForget: widget.onForget,
        boundId: widget.boundId,
      ),
    ];
    return Scaffold(
      // Tabs keep their state (scroll, 日/週/月) while hidden. A tab is
      // built on first visit and fades in each time it is shown.
      body: Stack(
        children: [
          for (var i = 0; i < pages.length; i++)
            if (_seen.contains(i))
              Offstage(
                offstage: i != _tab,
                child: TickerMode(
                  enabled: i == _tab,
                  child: AnimatedOpacity(
                    opacity: i == _tab ? 1 : 0,
                    duration: i == _tab
                        ? Tk.motion(context, Tk.tabFade)
                        : Duration.zero,
                    child: pages[i],
                  ),
                ),
              ),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: Tk.card.withValues(alpha: 240 / 255),
          border: const Border(top: BorderSide(color: Tk.line, width: .5)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 56,
            child: Row(
              children: [
                for (var i = 0; i < _tabs.length; i++)
                  Expanded(
                    child: Semantics(
                      selected: i == _tab,
                      button: true,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(() {
                          _tab = i;
                          _seen.add(i);
                        }),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            TabIcon(
                              TabGlyph.values[i],
                              selected: i == _tab,
                              color: Look.of(context).accent,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _tabs[i],
                              maxLines: 1,
                              // The bar has a fixed height: labels grow
                              // only as far as it has room.
                              textScaler: MediaQuery.textScalerOf(context)
                                  .clamp(maxScaleFactor: 1.3),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: i == _tab
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: i == _tab
                                    ? Look.of(context).accent
                                    : Tk.grey2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Shown when the app could not start (the ring or its store did not
/// open), so the screen is never left blank.
class StartFailed extends StatefulWidget {
  const StartFailed({super.key, required this.retry});

  /// Tries the start again; what it returns replaces this page.
  final Future<Widget> Function() retry;

  @override
  State<StartFailed> createState() => _StartFailedState();
}

class _StartFailedState extends State<StartFailed> {
  Widget? _app;
  bool _busy = false;

  Future<void> _retry() async {
    if (_busy) return;
    setState(() => _busy = true);
    final app = await widget.retry();
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (app is! StartFailed) _app = app;
    });
  }

  @override
  Widget build(BuildContext context) =>
      _app ??
      MaterialApp(
        title: 'VOLTGEN',
        debugShowCheckedModeBanner: false,
        locale: const Locale('ja'),
        theme: buildTheme(),
        home: Scaffold(
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'アプリを開始できませんでした',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 16),
                  Semantics(
                    button: true,
                    enabled: !_busy,
                    child: GestureDetector(
                      onTap: _retry,
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 48),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _busy ? Tk.grey2 : Tk.ink,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: const Text(
                          'もう一度試す',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}
