import 'dart:async';

import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/day_metrics.dart';
import '../../data/days.dart';
import '../../device_auth.dart';
import '../../privacy_cover.dart';
import '../../profile.dart';
import '../../ring/cycle.dart';
import '../../ring/cycle_store.dart';
import '../../setup/pair_pages.dart';
import '../../setup/setup_flow.dart';
import '../../setup/setup_services.dart';
import '../../ui/screens/me/cycle.dart';
import '../../ui/screens/me/data_ai.dart';
import '../../ui/screens/me/gender.dart';
import '../../ui/screens/me/heart_rate.dart';
import '../../ui/screens/me/help.dart';
import '../../ui/screens/me/monitoring.dart';
import '../../ui/screens/me/notify_settings.dart';
import '../../ui/screens/me/ring.dart';
import '../../ui/screens/onb/login.dart';
import '../../ui/widgets/me_icons.dart';
import '../../ui/widgets/me_settings.dart';
import '../adapters/home_data.dart';
import '../adapters/me_data.dart';
import '../app_model.dart';
import '../feedback.dart';
import '../ring_loader.dart';
import '../routes.dart';

/// Rebuilds with the app settings.
Widget _settings(AppModel m, WidgetBuilder b) =>
    ListenableBuilder(listenable: m.settings, builder: (c, _) => b(c));

// ---------------------------------------------------------------------------
// リング

/// The ring's page (design: Ring). Without a paired ring it opens the
/// pairing pages instead.
class RingPage extends StatefulWidget {
  const RingPage({super.key});

  @override
  State<RingPage> createState() => _RingPageState();
}

class _RingPageState extends State<RingPage> {
  /// From AppModel.boundId: null until answered, or when there is none.
  bool? _bound;
  bool _forgetting = false;

  @override
  void initState() {
    super.initState();
    _ask();
  }

  Future<void> _ask() async {
    final ask = AppScope.read(context).boundId;
    if (ask == null) return;
    bool? bound;
    try {
      final id = await ask();
      bound = id != null && id.isNotEmpty;
    } catch (_) {}
    if (mounted) setState(() => _bound = bound);
  }

  Future<void> _forget() async {
    final m = AppScope.read(context);
    final forget = m.forgetRing;
    if (forget == null || _forgetting || !onTop(context)) return;
    _forgetting = true;
    var failed = false;
    try {
      if (await confirmForget(context)) {
        await forget();
        m.profile.setRing(null);
        if (mounted) Navigator.of(context).maybePop();
      }
    } catch (_) {
      failed = true;
    }
    _forgetting = false;
    if (failed && mounted) showToast(context, '外せませんでした');
  }

  @override
  Widget build(BuildContext context) {
    final m = AppScope.of(context);
    final setup = m.ringSetup;
    if (_bound == false && setup != null) {
      return _PairStart(setup: setup, onPaired: _ask);
    }
    return RingLoader<void>(
      load: (_, _) async {},
      builder: (context, status, _, _) => RingView(
        data: ringData(m, status),
        female: m.female,
        onBack: () => goBack(context),
        onOpen: (s) => openScreen(context, s),
        onToggle: (k, v) {
          if (k == 'gestures') m.ringGestures = v;
          if (k == 'remoteShutter') m.ringShutter = v;
        },
        onUnpair: m.forgetRing == null ? null : _forget,
      ),
    );
  }
}

/// No ring yet: the pairing pages, from Bluetooth on.
class _PairStart extends StatelessWidget {
  const _PairStart({required this.setup, required this.onPaired});
  final RingSetup setup;
  final VoidCallback onPaired;

  @override
  Widget build(BuildContext context) {
    final m = AppScope.of(context);
    return BluetoothPage(
      flow: MePairFlow(
        rings: setup,
        model: m,
        home: ModalRoute.of(context),
        onPaired: onPaired,
      ),
    );
  }
}

/// Pairing outside the first-run setup: Bluetooth → 探す → 選ぶ → 名前,
/// then back to where it started, and the ring's history is copied in.
class MePairFlow extends RingSteps {
  MePairFlow({
    required this.rings,
    required this.model,
    required this.home,
    required this.onPaired,
  });

  @override
  final RingSetup rings;
  final AppModel model;
  final Route<dynamic>? home;
  final VoidCallback onPaired;
  FoundRing? ring;

  @override
  bool get female => model.female;

  @override
  String? get ringName => null;

  void _leave(BuildContext context) =>
      Navigator.of(context).popUntil((r) => r == home || r.isFirst);

  @override
  void skipRing(BuildContext context) => Navigator.of(context).maybePop();

  @override
  void connected(BuildContext context, FoundRing r) {
    if (!onTop(context)) return;
    ring = r;
    next(context, NamePage(flow: this));
  }

  @override
  void named(BuildContext context, String? name) {
    if (!onTop(context)) return;
    model.profile.setRing(ring?.serial, name: name);
    // Copies what the new ring kept, as the first-run setup does.
    rings.importHistory().listen(
      (_) {},
      onError: (Object e) => debugPrint('pair: import failed ($e)'),
      cancelOnError: true,
    );
    onPaired();
    _leave(context);
  }
}

/// 名前 opened alone from リング (design: OnbName).
class RenamePage extends StatelessWidget {
  const RenamePage({super.key});

  @override
  Widget build(BuildContext context) =>
      NamePage(flow: _Rename(AppScope.of(context)));
}

class _Rename extends NameStep {
  _Rename(this.model);
  final AppModel model;

  @override
  String? get ringName => model.profile.ringName;

  @override
  bool get nameOptional => false;

  @override
  bool get female => model.female;

  @override
  void named(BuildContext context, String? name) {
    if (!onTop(context)) return;
    model.profile.setRingName(name);
    Navigator.of(context).pop();
  }
}

// ---------------------------------------------------------------------------
// 健康モニタリング・通知

class MonitoringPage extends StatelessWidget {
  const MonitoringPage({super.key});

  @override
  Widget build(BuildContext context) {
    final m = AppScope.of(context);
    return _settings(
      m,
      (context) => MonitoringView(
        data: monitoringData(m),
        female: m.female,
        onBack: () => goBack(context),
        onOpen: (s) => openScreen(context, s),
        onToggle: (k, v) => setMonitorToggle(m, k, v),
      ),
    );
  }
}

class HeartRatePage extends StatelessWidget {
  const HeartRatePage({super.key});

  @override
  Widget build(BuildContext context) {
    final m = AppScope.of(context);
    return _settings(
      m,
      (context) => HeartRateView(
        minutes: heartMinutes(m.settings),
        female: m.female,
        onBack: () => goBack(context),
        onSelect: (n) => setHeartMinutes(m.settings, n),
      ),
    );
  }
}

class NotifyPage extends StatelessWidget {
  const NotifyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final m = AppScope.of(context);
    return _settings(
      m,
      (context) => NotifySettingsView(
        data: notifyData(m),
        female: m.female,
        onBack: () => goBack(context),
        onToggle: (k, v) => setNoticeToggle(m.settings, k, v),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// データと AI 連携

class DataAIPage extends StatelessWidget {
  const DataAIPage({super.key});

  @override
  Widget build(BuildContext context) {
    final m = AppScope.of(context);
    return RingLoader<List<DayMetrics>>(
      load: (ring, today) => loadMetrics(ring, today, 30),
      builder: (context, _, days, _) => DataAIView(
        // Built again once the days are read: the view keeps its switches.
        key: ValueKey(days == null),
        data: dataAIData(m, days),
        female: m.female,
        onBack: () => goBack(context),
        onCopied: () => showToast(context, 'コピーしました'),
        onAppleHealth: (v) => m.appleHealth = v,
        onIncludeCycle: (v) => m.includeCycle = v,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 性別・ヘルプ

class GenderSettingPage extends StatelessWidget {
  const GenderSettingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final m = AppScope.of(context);
    return GenderView(
      gender: m.female ? MeGender.female : MeGender.male,
      female: m.female,
      onBack: () => goBack(context),
      onSelect: (g) => m.profile.setGender(
        g == MeGender.female ? Gender.female : Gender.male,
      ),
    );
  }
}

/// Where questions go. One place to change it.
const supportEmail = 'support@voltgen.jp';

/// Opens the phone's mail app; replaced in tests.
Future<bool> Function(Uri mail) openMail = _launch;

Future<bool> _launch(Uri mail) async {
  try {
    return await launchUrl(mail);
  } catch (_) {
    return false;
  }
}

final supportMail = Uri(
  scheme: 'mailto',
  path: supportEmail,
  query: 'subject=${Uri.encodeComponent('VOLTGEN アプリのお問い合わせ')}',
);

class HelpPage extends StatelessWidget {
  const HelpPage({super.key});

  Future<void> _contact(BuildContext context) async {
    if (await openMail(supportMail)) return;
    // No mail app: hand over the address instead.
    await Clipboard.setData(const ClipboardData(text: supportEmail));
    if (context.mounted) showToast(context, 'メールアドレスをコピーしました');
  }

  @override
  Widget build(BuildContext context) {
    final m = AppScope.of(context);
    return HelpView(
      ringName: m.watcher,
      female: m.female,
      onBack: () => goBack(context),
      onContact: () => _contact(context),
    );
  }
}

// ---------------------------------------------------------------------------
// 生理周期

/// Shown by the system unlock prompt.
const cycleUnlockReason = '生理周期を開きます';

/// Opens 生理周期. With 開くときにロック on, the device's own unlock
/// comes first; refused, the page does not open.
Future<void> openCycle(BuildContext context) async {
  final m = AppScope.read(context);
  final store = m.cycle;
  if (store == null) return;
  if (store.lock) {
    var ok = false;
    try {
      ok =
          await (store.authenticate?.call() ??
              deviceAuthenticate(reason: cycleUnlockReason));
    } catch (_) {}
    if (!ok) {
      if (context.mounted && !await deviceAuthAvailable() && context.mounted) {
        showToast(context, '端末のパスコードを設定してください。');
      }
      return;
    }
  }
  if (!context.mounted) return;
  await Navigator.of(context).push<void>(pushRoute<void>(const CyclePage()));
}

CycleData cycleData(CycleStore store, DateTime today) {
  final t = dayOf(today);
  final has = store.hasData;
  final c = has ? store.info : null;
  final recorded = <DateTime>{
    for (var i = 0; i < 400; i++)
      if (store.isRecorded(addDays(t, -i))) addDays(t, -i),
  };
  final spotted = <DateTime>{
    for (var i = 0; i < 400; i++)
      if (store.isSpotted(addDays(t, -i))) addDays(t, -i),
  };
  final predicted = <DateTime>{
    for (var i = 1; i <= 62; i++)
      if (store.isExpected(addDays(t, i))) addDays(t, i),
  };
  final ends = c == null
      ? [5, 13, 21, 28]
      : [for (final (_, _, last) in c.ranges) last];
  const opacity = {
    CyclePhase.period: 1.0,
    CyclePhase.afterPeriod: 0.2,
    CyclePhase.secondHalf: 0.2,
    CyclePhase.beforePeriod: 0.42,
  };
  return CycleData(
    phase: c == null ? '—' : phaseLabel(c, t),
    day: c?.dayOn(t) ?? 1,
    line: c == null
        ? '生理がきたら、下のボタンで記録してね。'
        : c.lateDays(t) > 0
        ? nextLine(c, t, 0)
        : friendlyPhaseLine(c.phaseOn(t)).replaceAll('\n', ''),
    next: c == null ? '' : nextLine(c, t, store.estimate.spread),
    phaseEnds: ends,
    phaseOpacity: c == null
        ? const [1, 0.2, 0.2, 0.42]
        : [for (final (p, _, _) in c.ranges) opacity[p]!],
    today: t,
    periodDays: recorded,
    predictedDays: predicted,
    spottedDays: spotted,
    cycleLength: store.cycleLength,
    periodLength: store.periodLength,
    hideOnHome: store.hideOnHome,
    lockOnOpen: store.lock,
  );
}

class CyclePage extends StatefulWidget {
  const CyclePage({super.key});

  @override
  State<CyclePage> createState() => _CyclePageState();
}

class _CyclePageState extends State<CyclePage> with WidgetsBindingObserver {
  CycleStore? _store;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = AppScope.of(context).cycle;
    if (!identical(s, _store)) {
      _store?.removeListener(_secure);
      _store = s?..addListener(_secure);
      _secure();
    }
  }

  /// Out of the app switcher while it is locked or hidden on home.
  void _secure() {
    final s = _store;
    setSecureScreen(s != null && (s.lock || s.hideOnHome));
  }

  /// Leaving the app closes a locked page.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && (_store?.lock ?? false)) {
      Navigator.of(context).maybePop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _store?.removeListener(_secure);
    setSecureScreen(false);
    super.dispose();
  }

  Future<void> _setLock(bool v) async {
    final store = _store!;
    if (v && !await deviceAuthAvailable()) {
      if (mounted) {
        showToast(context, '端末のパスコードを設定してください。');
        setState(() {});
      }
      return;
    }
    store.lock = v;
  }

  @override
  Widget build(BuildContext context) {
    final m = AppScope.of(context);
    final store = _store;
    if (store == null) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => CycleView(
        // The view keeps its own switches: a refused lock builds it anew.
        key: ValueKey(store.lock),
        data: cycleData(store, m.today),
        onBack: () => goBack(context),
        onPeriodToday: (d) {
          if (!store.isRecorded(d)) store.toggle(d, today: m.today);
        },
        // Days she missed, or light bleeding (mochi, 2026-12-21: keep it,
        // from a tap on the calendar).
        onDay: (d, mark) {
          switch (mark) {
            case CycleMark.period:
              if (!store.isRecorded(d)) store.toggle(d, today: m.today);
            case CycleMark.spotting:
              if (!store.isSpotted(d)) store.toggleSpot(d, today: m.today);
            case CycleMark.none:
              if (store.isRecorded(d)) store.toggle(d, today: m.today);
              if (store.isSpotted(d)) store.toggleSpot(d, today: m.today);
          }
        },
        onChanged: (k, v) {
          switch (k) {
            case 'cycleLength':
              store.setCycleLength(v as int);
            case 'periodLength':
              store.setPeriodLength(v as int);
            case 'hideOnHome':
              store.hideOnHome = v as bool;
            case 'lockOnOpen':
              _setLock(v as bool);
          }
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// アカウント

/// アカウント on マイページ: sign-in, health-data consent, ログアウト and
/// アカウントを削除. Not a design screen (the design has only Login, for
/// saving to the cloud): built from the マイページ parts.
class AccountEntryPage extends StatefulWidget {
  const AccountEntryPage({super.key});

  @override
  State<AccountEntryPage> createState() => _AccountEntryPageState();
}

class _AccountEntryPageState extends State<AccountEntryPage> {
  bool _busy = false;

  Future<void> _signOut() async {
    final yes = await confirmAction(
      context,
      title: 'ログアウトしますか？',
      note: 'リングとの接続を解除します。\n記録はこのスマホに残ります。',
      yes: 'ログアウト',
    );
    if (yes && mounted) {
      await _run(AppScope.read(context).signOut, 'ログアウトできませんでした');
    }
  }

  Future<void> _delete() async {
    final yes = await confirmAction(
      context,
      title: 'アカウントを削除しますか？',
      note: '記録と設定をすべて消します。\n元に戻せません。',
      yes: '削除する',
      destructive: true,
    );
    if (yes && mounted) {
      await _run(AppScope.read(context).deleteAccount, '削除できませんでした');
    }
  }

  Future<void> _run(Future<void> Function()? action, String failed) async {
    if (_busy || action == null) return;
    _busy = true;
    try {
      await action();
    } catch (e) {
      debugPrint('account: $e');
      if (mounted) showToast(context, failed);
    } finally {
      _busy = false;
    }
  }

  void _login(AppModel m) {
    final auth = m.auth;
    if (auth == null || !onTop(context)) return;
    final home = ModalRoute.of(context);
    final steps = LoginSteps(
      auth: auth,
      onAccount: (context, a) {
        m.profile.setSignIn(a.method);
        Navigator.of(context).popUntil((r) => r == home || r.isFirst);
      },
      onCancel: (context) =>
          Navigator.of(context).popUntil((r) => r == home || r.isFirst),
    );
    Navigator.of(context).push(
      pushRoute<void>(
        Builder(
          builder: (context) => OnbLoginView(
            fromMe: true,
            female: m.female,
            android: Theme.of(context).platform != TargetPlatform.iOS,
            onBack: () => goBack(context),
            onProvider: (p) => steps.provider(context, p),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final m = AppScope.of(context);
    final p = m.profile;
    return MePage(
      title: 'アカウント',
      female: m.female,
      onBack: () => goBack(context),
      children: [
        MeGroup(
          items: [
            MeItem(
              'ログイン方法',
              icon: MeIcon.person,
              value: p.signIn?.label ?? '未ログイン',
              trailing: p.signIn == null && m.auth != null
                  ? MeTrailing.chevron
                  : MeTrailing.none,
              onTap: p.signIn == null && m.auth != null
                  ? () => _login(m)
                  : null,
            ),
            MeItem(
              '健康データの保存と分析',
              trailing: MeTrailing.toggle,
              on: p.healthConsent,
              onToggle: p.setHealthConsent,
            ),
          ],
        ),
        MeGroup(
          items: [
            MeItem('ログアウト', trailing: MeTrailing.chevron, onTap: _signOut),
            MeItem('アカウントを削除', trailing: MeTrailing.chevron, onTap: _delete),
          ],
        ),
      ],
    );
  }
}
