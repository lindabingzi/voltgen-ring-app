import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import '../ui/widgets/tab_bar.dart';
import 'app_model.dart';
import 'pages/me_pages.dart';
import 'pages/mv_pages.dart';
import 'pages/sh_pages.dart';

/// Going one level down: a light slide from the right.
Route<T> pushRoute<T>(Widget page) => PageRouteBuilder<T>(
  transitionDuration: Tk.push,
  reverseTransitionDuration: Tk.push,
  pageBuilder: (_, _, _) => page,
  transitionsBuilder: (context, a, _, child) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final c = CurvedAnimation(parent: a, curve: Tk.pushCurve);
    return FadeTransition(
      opacity: c,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(.06, 0),
          end: Offset.zero,
        ).animate(c),
        child: child,
      ),
    );
  },
);

/// Full-screen flows (setup, sessions) fade in.
Route<T> fadeRoute<T>(Widget page) => PageRouteBuilder<T>(
  transitionDuration: Tk.flowFade,
  reverseTransitionDuration: Tk.flowFade,
  pageBuilder: (_, _, _) => page,
  transitionsBuilder: (context, a, _, child) =>
      MediaQuery.disableAnimationsOf(context)
      ? child
      : FadeTransition(opacity: a, child: child),
);

/// True when [context]'s route is the one on top: a second tap while a
/// page is opening opens nothing.
bool onTop(BuildContext context) => ModalRoute.of(context)?.isCurrent ?? true;

/// Design screens that are tab roots, by the tab they live on.
const _tabRoots = {
  'Today': VTab.home,
  'TodayFirst': VTab.home,
  'TodayNone': VTab.home,
  'TodayOff': VTab.home,
  'TodaySync': VTab.home,
  'TodayLow': VTab.home,
  'TodayMale': VTab.home,
  'Sport': VTab.move,
  'Me': VTab.me,
};

/// Splits 'Kiroku@2026-12-11' into the design screen and its argument.
(String, String?) splitTarget(String target) {
  final i = target.indexOf('@');
  final raw = i < 0 ? target : target.substring(0, i);
  final arg = i < 0 ? null : target.substring(i + 1);
  // F* screens are the female look of the same page.
  final name = raw.length > 1 && raw.startsWith('F') && _isUpper(raw[1])
      ? raw.substring(1)
      : raw;
  return (name, arg);
}

bool _isUpper(String c) => c.toUpperCase() == c && c.toLowerCase() != c;

DateTime? parseDay(String? s) => s == null ? null : DateTime.tryParse(s);

/// The page of a design screen that is pushed, or null for tab roots and
/// screens the app has no page for.
Widget? pageFor(String name, String? arg) => switch (name) {
  'Weekly' => const WeeklyPage(),
  'Detail' => const HeartDetailPage(),
  'DetailSteps' => const StepsDetailPage(),
  'AllData' => const AllDataPage(),
  'Ring' => const RingPage(),
  'Monitoring' => const MonitoringPage(),
  'HeartRate' => const HeartRatePage(),
  'NotifySettings' => const NotifyPage(),
  'DataAI' => const DataAIPage(),
  'Login' => const AccountEntryPage(),
  'Gender' => const GenderSettingPage(),
  'Help' => const HelpPage(),
  'OnbName' => const RenamePage(),
  'SportList' => const SportListPage(),
  'SportRecDone' => SavedSportPage(index: int.tryParse(arg ?? '') ?? 0),
  'IwIntro' => const IwIntroPage(),
  'IwSummary' => SavedWalkPage(index: int.tryParse(arg ?? '') ?? 0),
  'RelaxStart' => const RelaxStartPage(),
  _ => null,
};

/// Goes to the design screen [target] (as the views name it, optionally
/// with '@' and an argument): switches tabs for tab roots and the sleep
/// tab's ranges, pushes a page for the rest.
Future<void> openScreen(BuildContext context, String target) async {
  final (name, arg) = splitTarget(target);
  final m = AppScope.read(context);
  final tab = _tabRoots[name];
  if (tab != null) {
    m.shell?.showTab(tab);
    return;
  }
  switch (name) {
    case 'Kiroku' || 'KirokuLow' || 'KirokuNone':
      m.shell?.showSleep(0, day: parseDay(arg));
      return;
    case 'KirokuWeek':
      m.shell?.showSleep(1, day: parseDay(arg));
      return;
    case 'KirokuMonth':
      m.shell?.showSleep(2, day: parseDay(arg));
      return;
    case 'Cycle':
      if (!onTop(context)) return;
      await openCycle(context);
      return;
  }
  final page = pageFor(name, arg);
  if (page == null) {
    debugPrint('open: no page for $target');
    return;
  }
  if (!context.mounted || !onTop(context)) return;
  await Navigator.of(context).push<void>(pushRoute<void>(page));
}

/// Back from a pushed page.
void goBack(BuildContext context) => Navigator.of(context).maybePop();
