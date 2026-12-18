import 'package:material_ui/material_ui.dart';

import 'ring/activity.dart';
import 'ring/cycle.dart';
import 'ring/cycle_store.dart';
import 'ring/qc_ring_device.dart';
import 'ring/qc_ring_setup.dart';
import 'ring/ring_device.dart';
import 'screens/activity_screen.dart';
import 'screens/home_screen.dart';
import 'screens/me_screen.dart';
import 'screens/onboarding/setup_flow.dart';
import 'screens/onboarding/setup_services.dart';
import 'screens/sleep_screen.dart';
import 'theme/look.dart';
import 'theme/tokens.dart';
import 'widgets/tab_icon.dart';

/// `--dart-define=REAL_RING=true` talks to a real ring; otherwise fixtures.
/// Setup shows until a ring is bound (sign-in is still the fake one).
Future<void> main() async {
  const real = bool.fromEnvironment('REAL_RING');
  WidgetsFlutterBinding.ensureInitialized();
  if (!real) {
    runApp(VoltgenApp(ring: MockRingDevice(), showSetup: true));
    return;
  }
  final ring = await openQcRing();
  final bound = await ring.boundId();
  runApp(VoltgenApp(
    ring: ring,
    showSetup: bound == null || bound.isEmpty,
    ringSetup: QcRingSetup(pairing: ring, device: ring),
  ));
}

class VoltgenApp extends StatelessWidget {
  const VoltgenApp({
    super.key,
    required this.ring,
    this.now,
    this.cycle,
    this.look,
    this.showSetup = false,
    this.auth,
    this.ringSetup,
  });
  final RingDevice ring;
  final DateTime? now;

  /// Cycle tracking, for users who chose it. Null hides everything
  /// cycle-related.
  final CycleInfo? cycle;

  /// Overrides the look; by default it follows [cycle].
  final Look? look;

  /// Start with the first-run setup (login, pairing, consent).
  final bool showSetup;
  final AuthService? auth;
  final RingSetup? ringSetup;

  @override
  Widget build(BuildContext context) {
    // The soft look goes with cycle tracking until the setup result
    // carries the gender choice here.
    return LookScope(
      look: look ?? (cycle != null ? Look.soft : Look.standard),
      child: MaterialApp(
      title: 'VOLTGEN',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ja'),
      theme: buildTheme(),
      home: showSetup
          ? SetupFlow(
              auth: auth ?? FakeAuthService(),
              rings: ringSetup ?? FakeRingSetup(),
              onDone: (context, _) => Navigator.of(context).pushAndRemoveUntil(
                PageRouteBuilder<void>(
                  transitionDuration: Tk.flowFade,
                  pageBuilder: (_, _, _) => Shell(
                    ring: ring,
                    today: now ?? DateTime.now(),
                    cycle: cycle,
                  ),
                  transitionsBuilder: (_, a, _, c) =>
                      FadeTransition(opacity: a, child: c),
                ),
                (_) => false,
              ),
            ).start()
          : Shell(ring: ring, today: now ?? DateTime.now(), cycle: cycle),
    ),
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key, required this.ring, required this.today, this.cycle});
  final RingDevice ring;
  final DateTime today;
  final CycleInfo? cycle;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;
  final _seen = {0};
  late CycleStore? _cycle = _storeFor(widget.cycle);

  CycleStore? _storeFor(CycleInfo? c) =>
      c == null ? null : CycleStore(c, today: widget.today);

  @override
  void didUpdateWidget(Shell old) {
    super.didUpdateWidget(old);
    if (old.cycle != widget.cycle) {
      _cycle?.dispose();
      _cycle = _storeFor(widget.cycle);
    }
  }

  @override
  void dispose() {
    _cycle?.dispose();
    super.dispose();
  }

  static const _tabs = ['ホーム', '睡眠', '運動＆休息', 'マイページ'];

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(ring: widget.ring, today: widget.today, cycle: _cycle),
      SleepScreen(ring: widget.ring, day: widget.today),
      ActivityScreen(today: widget.today, recent: fixtureWorkouts()),
      MeScreen(ring: widget.ring, today: widget.today),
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
                    duration: i == _tab ? Tk.tabFade : Duration.zero,
                    child: pages[i],
                  ),
                ),
              ),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: Color(0xF0FFFFFF),
          border: Border(top: BorderSide(color: Tk.line, width: .5)),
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
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: i == _tab
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: i == _tab ? Look.of(context).accent : Tk.grey2,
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
