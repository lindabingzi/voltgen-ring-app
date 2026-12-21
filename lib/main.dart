import 'dart:async';

import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app_model.dart';
import 'app/shell.dart';
import 'notify/notifier.dart';
import 'notify/notify_host.dart';
import 'profile.dart';
import 'ring/cycle.dart';
import 'ring/monitor_sync.dart';
import 'ring/qc_ring_device.dart';
import 'ring/qc_ring_setup.dart';
import 'ring/ring_device.dart';
import 'setup/setup_flow.dart';
import 'setup/setup_services.dart';
import 'store/app_state.dart';
import 'store/erase.dart';
import 'store/settings.dart';
import 'store/workout_store.dart';
import 'theme/tokens.dart';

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
    this.workouts,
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

  /// The finished sessions; opened from the phone when null.
  final WorkoutStore? workouts;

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

  /// What every page reads (ring, day, profile, stores), above the
  /// navigator so that pushed pages see it too.
  late final AppModel _model = AppModel(
    ring: widget.ring,
    today: widget.now ?? clock.now(),
    profile: _profile,
    settings: appSettings,
    saved: widget.saved,
  );

  @override
  void initState() {
    super.initState();
    widget.saved?.follow(AppState.profileKey, _profile, _profile.toJson);
    _wire();
  }

  /// What マイページ needs from the app: pairing, sign-in, leaving.
  void _wire() {
    final ring = _ring;
    final pairing = ring is RingPairing ? ring as RingPairing : null;
    _model
      ..ring = ring
      ..ringSetup = pairing != null ? _rings : null
      ..forgetRing = pairing?.forget
      ..boundId = pairing?.boundId
      ..auth = widget.auth ?? (_loginReady ? FakeAuthService() : null)
      ..signOut = _signOut
      ..deleteAccount = _delete;
  }

  final _nav = GlobalKey<NavigatorState>();
  late RingDevice _ring = widget.ring;

  /// Follows [_ring], for the shell pages pushed on the navigator: they
  /// are not built again with this widget.
  late final _ringNow = ValueNotifier<RingDevice>(_ring);

  Widget _liveShell() =>
      ListenableBuilder(listenable: _ringNow, builder: (_, _) => _shell());

  void _setRing(RingDevice next) {
    _ring = _ringNow.value = next;
    _wire();
  }

  @override
  void dispose() {
    _ringNow.dispose();
    _model.dispose();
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
        ringSerial: result.ringSerial,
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
      if (mounted) setState(() => _setRing(next));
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
        setState(() => _setRing(next));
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
    if (old.ring != widget.ring) _setRing(widget.ring);
    if (old.cycle == null && widget.cycle != null && widget.profile == null) {
      _profile.setGender(Gender.female);
    }
  }

  Widget _shell() {
    // Notifications (lib/notify): schedules after syncs, opens 今週のまとめ.
    return NotifyHost(
      ring: _ring,
      settings: appSettings,
      notifier: appNotifier,
      saved: widget.saved,
      control: _notices,
      child: AppShell(cycle: widget.cycle, workouts: widget.workouts),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope(
      model: _model,
      child: MaterialApp(
        title: 'VOLTGEN',
        navigatorKey: _nav,
        debugShowCheckedModeBanner: false,
        locale: const Locale('ja'),
        theme: buildTheme(),
        // The design's pages have no Scaffold: text fields still need a
        // Material above them.
        builder: (context, child) =>
            Material(type: MaterialType.transparency, child: child),
        home: widget.showSetup ? _setup : _shell(),
      ),
    );
    if (widget.now != null) return app;
    // The day moves on at midnight and on coming back to the app.
    return _LiveDay(
      builder: (today) {
        _model.today = today;
        return app;
      },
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
