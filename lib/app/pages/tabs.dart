import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../data/days.dart';
import '../../ring/models.dart';
import '../../store/workout_store.dart';
import '../../sync_policy.dart';
import '../../ui/screens/me/me.dart';
import '../../ui/screens/mv/sport.dart';
import '../../ui/screens/sh/kiroku_states.dart';
import '../../ui/screens/sh/today_states.dart';
import '../../ui/screens/sleep_day.dart';
import '../../ui/screens/today.dart';
import '../../ui/widgets/sh_home.dart';
import '../../ui/widgets/tab_bar.dart';
import '../adapters/home_data.dart';
import '../adapters/me_data.dart';
import '../adapters/mv_data.dart';
import '../adapters/sleep_data.dart';
import '../app_model.dart';
import '../ring_loader.dart';
import '../routes.dart';

/// Rebuilds when a store of the shell changes (cycle, workouts).
Widget _follow(List<Listenable?> l, WidgetBuilder b) => ListenableBuilder(
  listenable: Listenable.merge(l.nonNulls.toList()),
  builder: (context, _) => b(context),
);

// ---------------------------------------------------------------------------
// ホーム

/// ホーム: Today, or one of its states (first day, no night, offline,
/// syncing, low battery). Pulling down asks the ring for new data.
class HomeTab extends StatefulWidget {
  const HomeTab({super.key, required this.onTab});
  final ValueChanged<VTab> onTab;

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> with WidgetsBindingObserver {
  SyncPolicy? _sync;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ring = AppScope.of(context).ring;
    if (_sync?.ring != ring) {
      _sync?.dispose();
      _sync = SyncPolicy(ring);
    }
  }

  /// Back in the foreground: today's numbers are read again when old.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _sync?.resumed();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sync?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = AppScope.of(context);
    return RingLoader<HomeDays>(
      load: loadHomeDays,
      builder: (context, status, days, loaded) => _follow(
        [m.cycle],
        (context) => RefreshIndicator(
          onRefresh: () async => unawaited(_sync?.refresh()),
          child: _view(context, m, status, days, loaded),
        ),
      ),
    );
  }

  Widget _view(
    BuildContext context,
    AppModel m,
    RingStatus? status,
    HomeDays? days,
    bool loaded,
  ) {
    final f = m.female;
    void open(String s) => openScreen(context, s);
    final today = m.today;
    final battery = status?.batteryPercent ?? m.lastBattery ?? 0;
    final cycle = f ? homeCycle(m.cycle, today) : null;
    final link = status?.link;
    if (link == RingLink.disconnected) {
      final at = m.lastBatteryAt;
      return TodayOffView(
        data: statusData(
          today: today,
          battery: battery,
          watcher: m.watcher,
          days: days,
          female: f,
          batterySince: at == null ? null : '${at.month}/${at.day}',
          cycle: cycle,
        ),
        female: f,
        onTab: widget.onTab,
        onOpen: open,
        onReconnect: () => m.ring.sync().catchError((Object e) {
          debugPrint('reconnect failed ($e)');
        }),
      );
    }
    if (link == RingLink.syncing || link == RingLink.connecting) {
      return TodaySyncView(
        data: statusData(
          today: today,
          battery: battery,
          watcher: m.watcher,
          days: days,
          female: f,
        ),
        female: f,
        onTab: widget.onTab,
        onOpen: open,
      );
    }
    if (!loaded || days == null) {
      return ShHomeFrame(
        date: jpDate(today),
        female: f,
        onTab: widget.onTab,
        chips: [ShBatteryChip(level: battery, onTap: () => open('Ring'))],
        children: const [],
      );
    }
    if (days.today.night == null) {
      final data = statusData(
        today: today,
        battery: battery,
        watcher: m.watcher,
        days: days,
        female: f,
        cycle: cycle,
      );
      return days.first
          ? TodayFirstView(
              data: data,
              female: f,
              onTab: widget.onTab,
              onOpen: open,
            )
          : TodayNoneView(
              data: data,
              female: f,
              onTab: widget.onTab,
              onOpen: open,
            );
    }
    final data = todayData(
      today: today,
      battery: battery,
      watcher: m.watcher,
      days: days,
      female: f,
      cycle: cycle,
    );
    return battery <= 20
        ? TodayLowView(
            data: data,
            female: f,
            onTab: widget.onTab,
            onOpen: open,
          )
        : TodayView(
            data: data,
            female: f,
            onTab: widget.onTab,
            onOpen: open,
          );
  }
}

// ---------------------------------------------------------------------------
// 睡眠

/// Where the sleep tab is: the range (0 日, 1 週, 2 月) and the evening
/// of the night, the last evening of the week, or a day of the month.
class SleepPlace {
  const SleepPlace(this.range, this.day);
  final int range;
  final DateTime day;
}

class SleepTab extends StatelessWidget {
  const SleepTab({
    super.key,
    required this.place,
    required this.onPlace,
    required this.onTab,
  });

  /// Null: the last night.
  final SleepPlace? place;
  final ValueChanged<SleepPlace> onPlace;
  final ValueChanged<VTab> onTab;

  @override
  Widget build(BuildContext context) {
    final m = AppScope.of(context);
    final today = dayOf(m.today);
    final p = place ?? SleepPlace(0, addDays(today, -1));
    void open(String target) {
      final (name, arg) = splitTarget(target);
      final day = parseDay(arg);
      switch (name) {
        case 'Kiroku' || 'KirokuLow' || 'KirokuNone':
          onPlace(SleepPlace(0, day ?? addDays(today, -1)));
        case 'KirokuWeek':
          onPlace(SleepPlace(1, day ?? (p.range == 0 ? p.day : today)));
        case 'KirokuMonth':
          onPlace(SleepPlace(2, day ?? (p.range == 0 ? p.day : today)));
        default:
          openScreen(context, target);
      }
    }

    return _follow([m.cycle], (context) {
      return switch (p.range) {
        1 => _week(m, p.day, today, open),
        2 => _month(m, p.day, today, open),
        _ => _night(m, p.day, today, open),
      };
    });
  }

  Widget _night(
    AppModel m,
    DateTime start,
    DateTime today,
    void Function(String) open,
  ) {
    final f = m.female;
    void prev() => onPlace(SleepPlace(0, addDays(start, -1)));
    final next = addDays(start, 1).isBefore(today)
        ? () => onPlace(SleepPlace(0, addDays(start, 1)))
        : null;
    return RingLoader<List<DailySummary>>(
      args: start,
      // Wake days: 14 nights before this one, this one.
      load: (ring, _) => loadDays(ring, addDays(start, -13), 15),
      builder: (context, _, days, loaded) {
        final n = days == null ? null : nightOf(days, start);
        if (n == null) {
          if (!loaded) return const SizedBox.shrink();
          return SleepNoneView(
            title: nightTitle(start),
            watcher: m.watcher,
            female: f,
            onTab: onTab,
            onOpen: open,
            onPrev: prev,
            onNext: next,
          );
        }
        final before = [
          for (var i = 14; i >= 1; i--) ?nightOf(days!, addDays(start, -i)),
        ];
        final cycle = f ? cycleNote(m.cycle, start) : null;
        if (sleepScore(n) < lowScore) {
          return SleepLowView(
            data: lowData(n, start, before: before, female: f, cycle: cycle),
            female: f,
            onTab: onTab,
            onOpen: open,
            onPrev: prev,
            onNext: next,
          );
        }
        return SleepDayView(
          data: nightData(n, start, before: before, female: f, cycle: cycle),
          female: f,
          onTab: onTab,
          onOpen: open,
          onPrev: prev,
          onNext: next,
        );
      },
    );
  }

  Widget _week(
    AppModel m,
    DateTime end,
    DateTime today,
    void Function(String) open,
  ) {
    final first = addDays(end, -6);
    final f = m.female;
    return RingLoader<List<DailySummary>>(
      args: end,
      // Wake days of this week's nights and of the week before.
      load: (ring, _) => loadDays(ring, addDays(first, -6), 14),
      builder: (context, _, days, loaded) {
        if (days == null) return const SizedBox.shrink();
        return SleepWeekView(
          data: weekData(
            first: first,
            today: today,
            byWake: days,
            earlier: days,
          ),
          female: f,
          onTab: onTab,
          onOpen: open,
          onPrev: () => onPlace(SleepPlace(1, addDays(end, -7))),
          onNext: addDays(end, 7).isAfter(today)
              ? null
              : () => onPlace(SleepPlace(1, addDays(end, 7))),
        );
      },
    );
  }

  Widget _month(
    AppModel m,
    DateTime day,
    DateTime today,
    void Function(String) open,
  ) {
    final month = DateTime(day.year, day.month);
    final f = m.female;
    final daysIn = DateTime(month.year, month.month + 1, 0).day;
    return RingLoader<List<DailySummary>>(
      args: month,
      load: (ring, _) => loadDays(ring, addDays(month, 1), daysIn),
      builder: (context, _, days, loaded) {
        if (days == null) return const SizedBox.shrink();
        final nextMonth = DateTime(month.year, month.month + 1);
        return SleepMonthView(
          data: monthData(
            month: month,
            today: today,
            byWake: days,
            watcher: m.watcher,
            female: f,
          ),
          female: f,
          onTab: onTab,
          onOpen: open,
          onPrev: () =>
              onPlace(SleepPlace(2, DateTime(month.year, month.month - 1))),
          onNext: nextMonth.isAfter(today)
              ? null
              : () => onPlace(SleepPlace(2, nextMonth)),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// 運動＆休憩

class MoveTab extends StatelessWidget {
  const MoveTab({super.key, required this.onTab});
  final ValueChanged<VTab> onTab;

  @override
  Widget build(BuildContext context) {
    final m = AppScope.of(context);
    return _follow([m.workouts, m.cycle], (context) {
      final records = recentWorkouts(m);
      final rows = sportRows(records);
      return SportView(
        data: sportData(m, rows),
        female: m.female,
        onTab: onTab,
        onOpen: (s) => openScreen(context, s),
        onRecent: (r) {
          final i = rows.indexOf(r);
          if (i < 0) return;
          openScreen(
            context,
            records[i].kind == SessionKind.intervalWalk
                ? 'IwSummary@$i'
                : 'SportRecDone@$i',
          );
        },
      );
    });
  }
}

// ---------------------------------------------------------------------------
// マイページ

class MeTab extends StatelessWidget {
  const MeTab({super.key, required this.onTab});
  final ValueChanged<VTab> onTab;

  @override
  Widget build(BuildContext context) {
    final m = AppScope.of(context);
    return RingLoader<void>(
      load: (_, _) async {},
      builder: (context, status, _, _) => _follow(
        [m.cycle],
        (context) => MeView(
          data: meData(m, status),
          female: m.female,
          onTab: onTab,
          onOpen: (s) => openScreen(context, s),
        ),
      ),
    );
  }
}
