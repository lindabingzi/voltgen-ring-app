// 運動＆休憩 screens for the pixel gate (merged into rebuiltScreens).
import 'package:material_ui/material_ui.dart';
import 'package:voltgen_ring/ui/screens/mv/interval_walk.dart';
import 'package:voltgen_ring/ui/screens/mv/relax.dart';
import 'package:voltgen_ring/ui/screens/mv/sport.dart';
import 'package:voltgen_ring/ui/screens/mv/sport_rec.dart';

import '../ui/mv_fixtures.dart';
import 'screens.dart';

Widget _host(Widget child) =>
    MaterialApp(debugShowCheckedModeBanner: false, home: Scaffold(body: child));

final mvScreens = <String, PixelScreen>{
  'Sport': PixelScreen(() => _host(const SportView(data: sportFixture))),
  'SportList': PixelScreen(
    () => _host(const SportListView(data: sportListFixture)),
  ),
  'SportRec': PixelScreen(
    () => _host(
      const SportRecView(data: sportLiveFixture, elapsed: sportElapsedFixture),
    ),
  ),
  'SportRecPause': PixelScreen(
    () => _host(
      const SportRecPauseView(
        data: sportLiveFixture,
        elapsed: sportElapsedFixture,
      ),
    ),
  ),
  'SportRecDone': PixelScreen(
    () => _host(const SportRecDoneView(data: sportDoneFixture)),
  ),
  'IwIntro': PixelScreen(() => _host(const IwIntroView(plan: iwPlanFixture))),
  'IwCountdown': PixelScreen(() => _host(const IwCountdownView(count: 3))),
  'IwFast': PixelScreen(
    () => _host(
      const IwWalkView(
        plan: iwPlanFixture,
        elapsed: iwFastElapsed,
        heartRate: 119,
      ),
    ),
  ),
  'IwSlow': PixelScreen(
    () => _host(
      const IwWalkView(
        plan: iwPlanFixture,
        elapsed: iwSlowElapsed,
        heartRate: 83,
      ),
    ),
  ),
  'IwPause': PixelScreen(
    () =>
        _host(const IwPauseView(plan: iwPlanFixture, elapsed: iwPauseElapsed)),
  ),
  'IwSummary': PixelScreen(
    () => _host(const IwSummaryView(data: iwSummaryFixture)),
  ),
  'IwCheck': PixelScreen(() => _host(const IwCheckView(plan: iwPlanFixture))),
  'IwCheckRun': PixelScreen(
    () => _host(
      const IwCheckRunView(
        left: Duration(minutes: 1, seconds: 24),
        heartRate: 131,
      ),
    ),
  ),
  'IwCheckDone': PixelScreen(
    () => _host(const IwCheckDoneView(plan: iwPlanFixture)),
  ),
  'RelaxStart': PixelScreen(() => _host(const RelaxStartView(watcher: 'ルナ'))),
  'RelaxSession': PixelScreen(
    () => _host(const RelaxSessionView(minutes: 3, time: relaxSessionTime)),
  ),
  'RelaxResult': PixelScreen(
    () => _host(const RelaxResultView(data: relaxResultFixture)),
  ),

  'FSport': PixelScreen(
    () => _host(const SportView(female: true, data: sportFixtureF)),
  ),
  'FSportList': PixelScreen(
    () => _host(const SportListView(female: true, data: sportListFixture)),
  ),
  'FSportRec': PixelScreen(
    () => _host(
      const SportRecView(
        female: true,
        data: sportLiveFixture,
        elapsed: sportElapsedFixture,
      ),
    ),
  ),
  'FSportRecPause': PixelScreen(
    () => _host(
      const SportRecPauseView(
        female: true,
        data: sportLiveFixture,
        elapsed: sportElapsedFixture,
      ),
    ),
  ),
  'FSportRecDone': PixelScreen(
    () => _host(const SportRecDoneView(female: true, data: sportDoneFixture)),
  ),
  'FIwIntro': PixelScreen(
    () => _host(const IwIntroView(female: true, plan: iwPlanFixture)),
  ),
  'FIwCountdown': PixelScreen(
    () => _host(const IwCountdownView(female: true, count: 3)),
  ),
  'FIwFast': PixelScreen(
    () => _host(
      const IwWalkView(
        female: true,
        plan: iwPlanFixture,
        elapsed: iwFastElapsed,
        heartRate: 119,
      ),
    ),
  ),
  'FIwSlow': PixelScreen(
    () => _host(
      const IwWalkView(
        female: true,
        plan: iwPlanFixture,
        elapsed: iwSlowElapsed,
        heartRate: 83,
      ),
    ),
  ),
  'FIwPause': PixelScreen(
    () => _host(
      const IwPauseView(
        female: true,
        plan: iwPlanFixture,
        elapsed: iwPauseElapsed,
      ),
    ),
  ),
  'FIwSummary': PixelScreen(
    () => _host(IwSummaryView(female: true, data: iwSummaryFixtureF)),
  ),
  'FIwCheck': PixelScreen(
    () => _host(const IwCheckView(female: true, plan: iwPlanFixture)),
  ),
  'FIwCheckRun': PixelScreen(
    () => _host(
      const IwCheckRunView(
        female: true,
        left: Duration(minutes: 1, seconds: 24),
        heartRate: 131,
      ),
    ),
  ),
  'FIwCheckDone': PixelScreen(
    () => _host(const IwCheckDoneView(female: true, plan: iwPlanFixture)),
  ),
  'FRelaxStart': PixelScreen(
    () => _host(const RelaxStartView(female: true, watcher: 'ルナ')),
  ),
  'FRelaxSession': PixelScreen(
    () => _host(
      const RelaxSessionView(female: true, minutes: 3, time: relaxSessionTime),
    ),
  ),
  'FRelaxResult': PixelScreen(
    () => _host(const RelaxResultView(female: true, data: relaxResultFixtureF)),
  ),
};
