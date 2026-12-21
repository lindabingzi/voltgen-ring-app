// マイページ group screens for the pixel gate (see screens.dart).
import 'package:material_ui/material_ui.dart';
import 'package:voltgen_ring/theme/design_tokens.g.dart';
import 'package:voltgen_ring/ui/screens/me/cycle.dart';
import 'package:voltgen_ring/ui/screens/me/data_ai.dart';
import 'package:voltgen_ring/ui/screens/me/gender.dart';
import 'package:voltgen_ring/ui/screens/me/heart_rate.dart';
import 'package:voltgen_ring/ui/screens/me/help.dart';
import 'package:voltgen_ring/ui/screens/me/lock_notify.dart';
import 'package:voltgen_ring/ui/screens/me/me.dart';
import 'package:voltgen_ring/ui/screens/me/monitoring.dart';
import 'package:voltgen_ring/ui/screens/me/notify_settings.dart';
import 'package:voltgen_ring/ui/screens/me/ring.dart';

import '../ui/me_fixtures.dart';
import 'screens.dart';

Widget _host(Widget child) =>
    MaterialApp(debugShowCheckedModeBanner: false, home: Scaffold(body: child));

final meScreens = <String, PixelScreen>{
  'Me': PixelScreen(() => _host(const MeView(data: meFixture))),
  'Ring': PixelScreen(() => _host(const RingView(data: ringFixture))),
  'Monitoring': PixelScreen(
    () => _host(const MonitoringView(data: monitoringFixture)),
  ),
  'NotifySettings': PixelScreen(
    () => _host(const NotifySettingsView(data: notifyFixture)),
  ),
  'HeartRate': PixelScreen(() => _host(const HeartRateView())),
  'Help': PixelScreen(() => _host(const HelpView(ringName: 'ルナ'))),
  'DataAI': PixelScreen(() => _host(const DataAIView(data: dataAIFixture))),
  'Gender': PixelScreen(() => _host(const GenderView())),
  // The reference is 1850 high; the prototype page is 1160, white below.
  'Cycle': PixelScreen(
    () => _host(
      ColoredBox(
        color: DColors.cFFFFFFFF,
        child: Align(
          alignment: Alignment.topCenter,
          child: SizedBox(height: 1160, child: CycleView(data: cycleFixture)),
        ),
      ),
    ),
  ),
  'LockNotify': PixelScreen(
    () => _host(const LockNotifyView(data: lockFixture)),
  ),
  'FMe': PixelScreen(() => _host(const MeView(data: meFixtureF, female: true))),
  'FRing': PixelScreen(
    () => _host(const RingView(data: ringFixture, female: true)),
  ),
  'FMonitoring': PixelScreen(
    () => _host(const MonitoringView(data: monitoringFixtureF, female: true)),
  ),
  'FNotifySettings': PixelScreen(
    () => _host(const NotifySettingsView(data: notifyFixtureF, female: true)),
  ),
  'FHeartRate': PixelScreen(() => _host(const HeartRateView(female: true))),
  'FHelp': PixelScreen(
    () => _host(const HelpView(ringName: 'ルナ', female: true)),
  ),
  'FDataAI': PixelScreen(
    () => _host(const DataAIView(data: dataAIFixtureF, female: true)),
  ),
  'FGender': PixelScreen(
    () => _host(const GenderView(gender: MeGender.female, female: true)),
  ),
  'FLockNotify': PixelScreen(
    () => _host(const LockNotifyView(data: lockFixtureF, female: true)),
  ),
};
