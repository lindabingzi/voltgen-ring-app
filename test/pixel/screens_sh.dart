// Screens rebuilt by the sh group (see screens.dart).
import 'package:material_ui/material_ui.dart';
import 'package:voltgen_ring/ui/screens/sh/all_data.dart';
import 'package:voltgen_ring/ui/screens/sh/detail.dart';
import 'package:voltgen_ring/ui/screens/sh/kiroku_states.dart';
import 'package:voltgen_ring/ui/screens/sh/today_states.dart';
import 'package:voltgen_ring/ui/screens/sh/weekly.dart';
import 'package:voltgen_ring/ui/screens/sleep_day.dart';
import 'package:voltgen_ring/ui/screens/today.dart';

import '../ui/fixtures.dart';
import '../ui/sh_ffixtures.dart';
import '../ui/sh_fixtures.dart';
import 'screens.dart';

Widget _host(Widget child) =>
    MaterialApp(debugShowCheckedModeBanner: false, home: Scaffold(body: child));

final shScreens = <String, PixelScreen>{
  'KirokuWeek': PixelScreen(
    () => _host(SleepWeekView(data: shWeek, onPrev: () {})),
  ),
  'KirokuMonth': PixelScreen(
    () => _host(SleepMonthView(data: shMonth, onPrev: () {})),
  ),
  'KirokuNone': PixelScreen(
    () => _host(
      SleepNoneView(title: '12月5日(土) の夜', onPrev: () {}, onNext: () {}),
    ),
  ),
  'KirokuLow': PixelScreen(
    () => _host(SleepLowView(data: shLow, onPrev: () {}, onNext: () {})),
  ),
  'Weekly': PixelScreen(() => _host(const WeeklyView(data: shWeekly))),
  'Detail': PixelScreen(() => _host(const HeartDetailView(data: shHeart))),
  'DetailSteps': PixelScreen(() => _host(const StepsDetailView(data: shSteps))),
  'AllData': PixelScreen(() => _host(const AllDataView(data: shAllData))),
  'TodayFirst': PixelScreen(
    () => _host(const TodayFirstView(data: shTodayFirst)),
  ),
  'TodayNone': PixelScreen(() => _host(const TodayNoneView(data: shTodayNone))),
  'TodayOff': PixelScreen(() => _host(const TodayOffView(data: shTodayOff))),
  'TodaySync': PixelScreen(() => _host(const TodaySyncView(data: shTodaySync))),
  'TodayLow': PixelScreen(
    () => _host(
      TodayLowView(
        data: TodayData(
          date: todayFixture.date,
          battery: 18,
          watcher: todayFixture.watcher,
          hours: todayFixture.hours,
          minutes: todayFixture.minutes,
          line: todayFixture.line,
          parts: todayFixture.parts,
          bedtime: todayFixture.bedtime,
          wake: todayFixture.wake,
          restingHr: todayFixture.restingHr,
          hrv: todayFixture.hrv,
          steps: todayFixture.steps,
          weekLine: todayFixture.weekLine,
        ),
      ),
    ),
  ),
  // Female versions (design F*).
  'FToday': PixelScreen(() => _host(TodayView(data: fToday(), female: true))),
  'FTodayLow': PixelScreen(
    () => _host(TodayLowView(data: fToday(battery: 18), female: true)),
  ),
  'FTodayFirst': PixelScreen(
    () => _host(const TodayFirstView(data: fTodayFirst, female: true)),
  ),
  'FTodayNone': PixelScreen(
    () => _host(const TodayNoneView(data: fTodayNone, female: true)),
  ),
  'FTodayOff': PixelScreen(
    () => _host(const TodayOffView(data: fTodayOff, female: true)),
  ),
  'FTodaySync': PixelScreen(
    () => _host(const TodaySyncView(data: fTodaySync, female: true)),
  ),
  'FKiroku': PixelScreen(
    () => _host(SleepDayView(data: fNight, onPrev: () {}, female: true)),
  ),
  'FKirokuWeek': PixelScreen(
    () => _host(SleepWeekView(data: fWeek, onPrev: () {}, female: true)),
  ),
  'FKirokuMonth': PixelScreen(
    () => _host(SleepMonthView(data: fMonth, onPrev: () {}, female: true)),
  ),
  'FKirokuNone': PixelScreen(
    () => _host(
      SleepNoneView(
        title: '12月5日(土) の夜',
        onPrev: () {},
        onNext: () {},
        female: true,
      ),
    ),
  ),
  'FKirokuLow': PixelScreen(
    () => _host(
      SleepLowView(data: fLow, onPrev: () {}, onNext: () {}, female: true),
    ),
  ),
  'FWeekly': PixelScreen(
    () => _host(const WeeklyView(data: fWeekly, female: true)),
  ),
  'FDetail': PixelScreen(
    () => _host(HeartDetailView(data: fHeart, female: true)),
  ),
  'FDetailSteps': PixelScreen(
    () => _host(StepsDetailView(data: fSteps, female: true)),
  ),
  'FAllData': PixelScreen(
    () => _host(const AllDataView(data: fAllData, female: true)),
  ),
};
