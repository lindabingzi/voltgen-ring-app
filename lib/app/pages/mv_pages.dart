import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../../store/workout_store.dart';
import '../../ui/screens/mv/interval_walk.dart';
import '../../ui/screens/mv/relax.dart';
import '../../ui/screens/mv/sport.dart';
import '../../ui/screens/mv/sport_rec.dart';
import '../adapters/mv_data.dart';
import '../app_model.dart';
import '../feedback.dart';
import '../routes.dart';

/// Back to the tab the session started from.
void _home(BuildContext context) =>
    Navigator.of(context).popUntil((r) => r.isFirst);

/// Saves a finished session; false when it was too short or not saved.
Future<bool> _save(
  AppModel m,
  SessionKind kind,
  String sport,
  DateTime start,
  Duration took,
) async {
  if (!WorkoutStore.keeps(took)) return false;
  final store = m.workouts;
  if (store == null) return false;
  try {
    return await store.add(
          kind: kind,
          sport: sport,
          start: start,
          duration: took,
        ) !=
        null;
  } catch (e) {
    debugPrint('workout not saved ($e)');
    return false;
  }
}

/// Asks before a running session is thrown away.
Widget _guard(BuildContext context, Widget child) => PopScope<void>(
  canPop: false,
  onPopInvokedWithResult: (didPop, _) async {
    if (didPop) return;
    if (await confirmDiscard(context) && context.mounted) {
      Navigator.of(context).pop();
    }
  },
  child: child,
);

// ---------------------------------------------------------------------------
// 運動を記録

class SportListPage extends StatelessWidget {
  const SportListPage({super.key});

  @override
  Widget build(BuildContext context) {
    final m = AppScope.of(context);
    return SportListView(
      data: sportListData(),
      female: m.female,
      onBack: () => goBack(context),
      onPick: (s) {
        if (!onTop(context)) return;
        Navigator.of(
          context,
        ).push(fadeRoute<void>(SportRecordPage(sport: s)));
      },
    );
  }
}

class SportRecordPage extends StatefulWidget {
  const SportRecordPage({super.key, required this.sport});
  final String sport;

  @override
  State<SportRecordPage> createState() => _SportRecordPageState();
}

class _SportRecordPageState extends State<SportRecordPage> {
  final _start = clock.now();
  bool _done = false;

  Future<void> _finish(Duration took) async {
    if (_done) return;
    _done = true;
    final m = AppScope.read(context);
    final saved = await _save(
      m,
      SessionKind.sport,
      widget.sport,
      _start,
      took,
    );
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      fadeRoute<void>(
        SportDonePage(data: sportDone(widget.sport, _start, took, saved: saved)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final m = AppScope.of(context);
    return _guard(
      context,
      SportRecordFlow(
        female: m.female,
        // The ring gives no live heart rate or calories yet.
        data: SportLive(sport: widget.sport, watcher: m.watcher),
        onFinish: _finish,
      ),
    );
  }
}

class SportDonePage extends StatelessWidget {
  const SportDonePage({super.key, required this.data});
  final SportDoneData data;

  @override
  Widget build(BuildContext context) => SportRecDoneView(
    data: data,
    female: AppScope.of(context).female,
    onBack: () => _home(context),
  );
}

/// A session of 最近の運動, opened again.
class SavedSportPage extends StatelessWidget {
  const SavedSportPage({super.key, required this.index});
  final int index;

  @override
  Widget build(BuildContext context) {
    final m = AppScope.of(context);
    final all = recentWorkouts(m);
    if (index < 0 || index >= all.length) return const SizedBox.shrink();
    final w = all[index];
    return SportRecDoneView(
      data: sportDone(
        w.sport,
        w.start,
        Duration(seconds: w.seconds),
        kcal: w.kcal,
      ),
      female: m.female,
      onBack: () => goBack(context),
    );
  }
}

// ---------------------------------------------------------------------------
// メリハリウォーク

class IwIntroPage extends StatelessWidget {
  const IwIntroPage({super.key});

  @override
  Widget build(BuildContext context) {
    final m = AppScope.of(context);
    return IwIntroView(
      plan: walkPlan(m),
      female: m.female,
      onBack: () => goBack(context),
      onCheck: () => Navigator.of(
        context,
      ).push(pushRoute<void>(const IwCheckPage())),
      onStart: () =>
          Navigator.of(context).push(fadeRoute<void>(const IwWalkPage())),
    );
  }
}

class IwWalkPage extends StatefulWidget {
  const IwWalkPage({super.key});

  @override
  State<IwWalkPage> createState() => _IwWalkPageState();
}

class _IwWalkPageState extends State<IwWalkPage> {
  // The walk starts after the 3-second countdown.
  final _start = clock.now().add(IntervalWalkFlow.countdown);
  bool _done = false;

  Future<void> _finish(Duration walked) async {
    if (_done) return;
    _done = true;
    final m = AppScope.read(context);
    await _save(m, SessionKind.intervalWalk, 'メリハリウォーク', _start, walked);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      fadeRoute<void>(IwSummaryPage(data: walkSummary(m, _start, walked))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final m = AppScope.of(context);
    return _guard(
      context,
      IntervalWalkFlow(
        plan: walkPlan(m),
        female: m.female,
        heartRateAt: liveHeartRate(m, walk: true),
        onFinish: _finish,
        onStop: () => Navigator.of(context).pop(),
      ),
    );
  }
}

class IwSummaryPage extends StatelessWidget {
  const IwSummaryPage({super.key, required this.data});
  final IwSummaryData data;

  @override
  Widget build(BuildContext context) => IwSummaryView(
    data: data,
    female: AppScope.of(context).female,
    onClose: () => _home(context),
  );
}

class SavedWalkPage extends StatelessWidget {
  const SavedWalkPage({super.key, required this.index});
  final int index;

  @override
  Widget build(BuildContext context) {
    final m = AppScope.of(context);
    final all = recentWorkouts(m);
    if (index < 0 || index >= all.length) return const SizedBox.shrink();
    final w = all[index];
    return IwSummaryView(
      data: walkSummary(m, w.start, Duration(seconds: w.seconds), kcal: w.kcal),
      female: m.female,
      onClose: () => goBack(context),
    );
  }
}

/// 体力チェック: 3 minutes of brisk walking.
class IwCheckPage extends StatelessWidget {
  const IwCheckPage({super.key});

  @override
  Widget build(BuildContext context) {
    final m = AppScope.of(context);
    return IwCheckView(
      plan: walkPlan(m),
      female: m.female,
      onBack: () => goBack(context),
      onLater: () => goBack(context),
      onStart: () => Navigator.of(
        context,
      ).pushReplacement(fadeRoute<void>(const _CheckRunPage())),
    );
  }
}

class _CheckRunPage extends StatelessWidget {
  const _CheckRunPage();

  @override
  Widget build(BuildContext context) {
    final m = AppScope.of(context);
    return FitnessCheckFlow(
      female: m.female,
      heartRateAt: liveHeartRate(m),
      onStop: () => Navigator.of(context).pop(),
      onDone: () => Navigator.of(
        context,
      ).pushReplacement(fadeRoute<void>(const _CheckDonePage())),
    );
  }
}

class _CheckDonePage extends StatelessWidget {
  const _CheckDonePage();

  @override
  Widget build(BuildContext context) {
    final m = AppScope.of(context);
    return IwCheckDoneView(
      plan: walkPlan(m),
      female: m.female,
      onClose: () => goBack(context),
      onLater: () => goBack(context),
      onStartWalk: () => Navigator.of(
        context,
      ).pushReplacement(fadeRoute<void>(const IwWalkPage())),
    );
  }
}

// ---------------------------------------------------------------------------
// リラックスの時間

class RelaxStartPage extends StatelessWidget {
  const RelaxStartPage({super.key});

  @override
  Widget build(BuildContext context) {
    final m = AppScope.of(context);
    return RelaxStartView(
      watcher: m.watcher,
      animate: !MediaQuery.disableAnimationsOf(context),
      female: m.female,
      onBack: () => goBack(context),
      onStart: (minutes) => Navigator.of(
        context,
      ).push(fadeRoute<void>(RelaxSessionPage(minutes: minutes))),
    );
  }
}

class RelaxSessionPage extends StatelessWidget {
  const RelaxSessionPage({super.key, required this.minutes});
  final int minutes;

  @override
  Widget build(BuildContext context) {
    final m = AppScope.of(context);
    return RelaxSessionFlow(
      minutes: minutes,
      female: m.female,
      onEnd: () => Navigator.of(context).pushReplacement(
        fadeRoute<void>(RelaxResultPage(minutes: minutes)),
      ),
    );
  }
}

class RelaxResultPage extends StatelessWidget {
  const RelaxResultPage({super.key, required this.minutes});
  final int minutes;

  @override
  Widget build(BuildContext context) {
    final m = AppScope.of(context);
    return RelaxResultView(
      data: relaxResult(m, minutes),
      female: m.female,
      onClose: () => _home(context),
      onAgain: () => Navigator.of(context).pushReplacement(
        fadeRoute<void>(RelaxSessionPage(minutes: minutes)),
      ),
    );
  }
}
