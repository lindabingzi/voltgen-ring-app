import 'package:material_ui/material_ui.dart';

import '../device_auth.dart';
import '../ring/cycle.dart';
import '../ring/cycle_store.dart';
import '../store/app_state.dart';
import '../store/workout_store.dart';
import '../ui/widgets/tab_bar.dart';
import 'app_model.dart';
import 'pages/me_pages.dart' show cycleUnlockReason;
import 'pages/tabs.dart';

/// The four tabs. Each tab root draws its own VTabBar (as the design
/// does); hidden tabs keep their state. Owns the cycle and workout
/// stores and offers them to the pages through the [AppModel].
class AppShell extends StatefulWidget {
  const AppShell({super.key, this.cycle, this.workouts});

  /// A known last period start (tests, previews).
  final CycleInfo? cycle;

  /// The finished sessions; opened from the phone when null.
  final WorkoutStore? workouts;

  @override
  State<AppShell> createState() => AppShellState();
}

class AppShellState extends State<AppShell> implements ShellControl {
  VTab _tab = VTab.home;
  final _seen = {VTab.home};
  SleepPlace? _sleep;
  AppModel? _model;
  CycleStore? _cycle;
  WorkoutStore? _ownWorkouts;

  VTab get tab => _tab;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final m = AppScope.read(context);
    if (_model == m) return;
    _model?.shell = null;
    _model = m..shell = this;
    _cycle ??= _openCycle(m);
    m.cycle = _cycle;
    final given = widget.workouts;
    if (given != null) {
      m.workouts = given;
    } else {
      openWorkoutStore().then((s) {
        if (!mounted) {
          s.close();
          return;
        }
        _ownWorkouts = s;
        m
          ..workouts = s
          ..changed();
      });
    }
  }

  /// What she recorded earlier comes back; every change is written.
  CycleStore _openCycle(AppModel m) {
    final store = CycleStore(
      widget.cycle,
      today: m.today,
      authenticate: () => deviceAuthenticate(reason: cycleUnlockReason),
    );
    final saved = m.saved;
    if (saved != null) {
      store.restore(saved[AppState.cycleKey]);
      saved.follow(AppState.cycleKey, store, store.toJson);
    }
    return store;
  }

  @override
  void dispose() {
    final m = _model;
    if (m != null && m.shell == this) {
      m.shell = null;
      if (m.cycle == _cycle) m.cycle = null;
      if (m.workouts == (_ownWorkouts ?? widget.workouts)) m.workouts = null;
    }
    _cycle?.dispose();
    _ownWorkouts?.close();
    super.dispose();
  }

  void _closePushed() {
    if (!mounted) return;
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  void showTab(VTab tab) {
    _closePushed();
    setState(() {
      _tab = tab;
      _seen.add(tab);
    });
  }

  @override
  void showSleep(int range, {DateTime? day}) {
    _closePushed();
    final m = _model!;
    final today = DateTime(m.today.year, m.today.month, m.today.day);
    setState(() {
      _sleep = SleepPlace(
        range,
        day ?? (range == 0 ? today.subtract(const Duration(days: 1)) : today),
      );
      _tab = VTab.sleep;
      _seen.add(VTab.sleep);
    });
  }

  Widget _page(VTab t) => switch (t) {
    VTab.home => HomeTab(onTab: showTab),
    VTab.sleep => SleepTab(
      place: _sleep,
      onPlace: (p) => setState(() => _sleep = p),
      onTab: showTab,
    ),
    VTab.move => MoveTab(onTab: showTab),
    VTab.me => MeTab(onTab: showTab),
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          for (final t in VTab.values)
            if (_seen.contains(t))
              Offstage(
                offstage: t != _tab,
                child: TickerMode(enabled: t == _tab, child: _page(t)),
              ),
        ],
      ),
    );
  }
}
