// ignore_for_file: prefer_initializing_formals
import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../profile.dart';
import '../ring/cycle_store.dart';
import '../ring/models.dart';
import '../ring/ring_device.dart';
import '../setup/setup_services.dart';
import '../store/app_state.dart';
import '../store/settings.dart';
import '../store/workout_store.dart';
import '../ui/widgets/tab_bar.dart';

/// What the tab shell offers to pages pushed above it.
abstract interface class ShellControl {
  /// Shows [tab]; pages pushed above the shell close.
  void showTab(VTab tab);

  /// The sleep tab at [range] (0 日, 1 週, 2 月), on [day] when given.
  void showSleep(int range, {DateTime? day});
}

/// Everything the pages read and change, above the navigator so that
/// pushed pages see it too.
class AppModel extends ChangeNotifier {
  AppModel({
    required RingDevice ring,
    required DateTime today,
    required this.profile,
    required this.settings,
    this.saved,
  }) : _ring = ring,
       _today = today {
    profile.addListener(notifyListeners);
  }

  @override
  void dispose() {
    profile.removeListener(notifyListeners);
    super.dispose();
  }

  final Profile profile;
  final AppSettings settings;
  final AppState? saved;

  RingDevice _ring;
  RingDevice get ring => _ring;
  set ring(RingDevice r) {
    if (identical(r, _ring)) return;
    _ring = r;
    notifyListeners();
  }

  DateTime _today;
  DateTime get today => _today;
  set today(DateTime d) {
    if (d == _today) return;
    _today = d;
    notifyListeners();
  }

  /// Pairing and unpairing from マイページ (null without a pairable ring).
  RingSetup? ringSetup;
  Future<void> Function()? forgetRing;
  Future<String?> Function()? boundId;

  /// Signing in from マイページ; null while login is off.
  AuthService? auth;

  /// ログアウト and アカウントを削除, run by the app.
  Future<void> Function()? signOut, deleteAccount;

  /// Set while the tab shell is up.
  ShellControl? shell;

  /// The stores of the shell that is up: the cycle she recorded and the
  /// finished sessions.
  CycleStore? cycle;
  WorkoutStore? workouts;

  bool get female => profile.gender == Gender.female;

  /// The ring as the copy names it: her name for it, else 「リング」.
  String get watcher => profile.ringName ?? 'リング';

  /// The last battery level heard, and when, for the offline chip.
  int? lastBattery;
  DateTime? lastBatteryAt;

  /// When the last sync ended, as heard while the app ran.
  DateTime? lastSyncAt;
  RingLink? _link;

  void heard(RingStatus s) {
    if (_link == RingLink.syncing && s.link == RingLink.connected) {
      lastSyncAt = clock.now();
    }
    _link = s.link;
    final b = s.batteryPercent;
    if (b != null && s.link != RingLink.disconnected) {
      lastBattery = b;
      lastBatteryAt = clock.now();
    }
  }

  /// Switches the design has but nothing acts on yet (the ring interface
  /// has no gestures, shutter or temperature-based estimate, and there is
  /// no health-store bridge): kept for this run only.
  bool ringGestures = false,
      ringShutter = false,
      cycleEstimate = false,
      appleHealth = false,
      includeCycle = false;

  /// Called when something the pages show changed in place.
  void changed() => notifyListeners();
}

class AppScope extends InheritedNotifier<AppModel> {
  const AppScope({super.key, required AppModel model, required super.child})
    : super(notifier: model);

  static AppModel of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// Without listening.
  static AppModel read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
