import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../profile.dart';
import '../../ring/models.dart';
import '../../ring/ring_device.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import '../../widgets/confirm.dart';
import '../../widgets/nav.dart';
import '../../widgets/sub_page.dart';
import '../onboarding/bluetooth_screen.dart';
import '../onboarding/name_screen.dart';
import '../onboarding/ring_steps.dart';
import '../onboarding/setup_services.dart';
import '../onboarding/setup_widgets.dart'
    show Heading, StepHeading, TopBar, onTop;

/// Opens リング from anywhere, such as ホーム's 未接続 card.
Future<void> openRingManage(
  BuildContext context, {
  required RingDevice ring,
  required Profile profile,
  RingSetup? setup,
  Future<void> Function()? onForget,
}) => pushSub<void>(
  context,
  RingManageScreen(
    ring: ring,
    profile: profile,
    setup: setup,
    onForget: onForget,
  ),
);

/// True when the app knows a ring: it has a name, or the device reports
/// anything but a bare 未接続.
bool hasRing(RingStatus? status, Profile profile) =>
    profile.ringName != null ||
    (status != null &&
        (status.link != RingLink.disconnected ||
            status.name != null ||
            status.batteryPercent != null));

/// マイページ → リング: pair, rename, sync and unpair.
class RingManageScreen extends StatefulWidget {
  const RingManageScreen({
    super.key,
    required this.ring,
    required this.profile,
    this.setup,
    this.onForget,
    this.boundId,
  });

  final RingDevice ring;
  final Profile profile;

  /// Null when this build cannot pair: つなぐ is not shown.
  final RingSetup? setup;

  /// Unpairs at the device. Null when this build cannot: 外す is not shown.
  final Future<void> Function()? onForget;

  /// The ring bound at the device. When given, it decides whether a ring
  /// is shown, not the status.
  final Future<String?> Function()? boundId;

  @override
  State<RingManageScreen> createState() => _RingManageScreenState();
}

class _RingManageScreenState extends State<RingManageScreen> {
  late Stream<RingStatus> _status = widget.ring.status;
  StreamSubscription<double>? _import;
  bool _syncing = false;
  bool _forgetting = false;
  bool _pairing = false;

  /// From [RingManageScreen.boundId]: null until answered, or when it
  /// is not given or failed.
  bool? _bound;
  bool _asking = false;
  int _asked = 0;

  @override
  void initState() {
    super.initState();
    _askBound();
  }

  Future<void> _askBound() async {
    final ask = widget.boundId;
    if (ask == null) return;
    final n = ++_asked;
    _asking = true;
    bool? bound;
    try {
      final id = await ask();
      bound = id != null && id.isNotEmpty;
    } catch (_) {
      bound = null;
    }
    if (mounted && n == _asked) {
      setState(() {
        _asking = false;
        _bound = bound;
      });
    }
  }

  @override
  void didUpdateWidget(RingManageScreen old) {
    super.didUpdateWidget(old);
    if (old.ring != widget.ring) _status = widget.ring.status;
  }

  @override
  void dispose() {
    _import?.cancel();
    super.dispose();
  }

  void _syncEnded({bool failed = false}) {
    if (!mounted) return;
    setState(() => _syncing = false);
    if (failed) showToast(context, '同期できませんでした');
  }

  Future<void> _sync() async {
    if (_syncing || _forgetting) return;
    setState(() => _syncing = true);
    try {
      await widget.ring.sync();
      _syncEnded();
    } catch (_) {
      _syncEnded(failed: true);
    }
  }

  /// Copies what the new ring kept, as the first-run setup does.
  void _firstSync(RingSetup setup) {
    if (_syncing) return;
    setState(() => _syncing = true);
    var failed = false;
    _import = setup.importHistory().listen(
      (_) {},
      onDone: () {
        _import = null;
        if (!failed) _syncEnded();
      },
      onError: (Object _) {
        failed = true;
        _import = null;
        _syncEnded(failed: true);
      },
      cancelOnError: true,
    );
  }

  Future<void> _pair(RingSetup setup) async {
    if (_pairing || !onTop(context)) return;
    _pairing = true;
    final flow = _PairFlow(setup, widget.profile, ModalRoute.of(context));
    await Navigator.of(
      context,
    ).push(fadeRoute<void>(BluetoothScreen(flow: flow)));
    _pairing = false;
    if (mounted) unawaited(_askBound());
    if (mounted && flow.ring != null) _firstSync(setup);
  }

  void _rename() {
    if (!onTop(context)) return;
    pushSub<void>(context, NameScreen(flow: _Rename(widget.profile)));
  }

  Future<void> _forget(Future<void> Function() forget) async {
    if (_forgetting || !onTop(context)) return;
    setState(() => _forgetting = true);
    var failed = false;
    try {
      if (await confirmForget(context)) {
        // A first sync still running belongs to the ring that goes.
        if (_import != null) {
          await _import?.cancel();
          _import = null;
          _syncing = false;
        }
        await forget();
        widget.profile.setRingName(null);
      }
    } catch (_) {
      failed = true;
    }
    if (!mounted) return;
    unawaited(_askBound());
    setState(() => _forgetting = false);
    if (failed) showToast(context, '外せませんでした');
  }

  @override
  Widget build(BuildContext context) {
    final setup = widget.setup;
    final forget = widget.onForget;
    return ListenableBuilder(
      listenable: widget.profile,
      builder: (context, _) => StreamBuilder<RingStatus>(
        stream: _status,
        builder: (context, snap) {
          final s = snap.data;
          final bound = _bound;
          final known = bound ?? hasRing(s, widget.profile);
          // Nothing heard from the ring yet: do not flash つなぐ.
          final waiting = !known &&
              ((!snap.hasData && !snap.hasError) ||
                  (bound == null && _asking));
          return SubPage(
            title: 'リング',
            children: [
              if (known) ...[
                _Card(
                  name:
                      widget.profile.ringName ??
                      s?.name ??
                      'VOLTGEN スマートリング',
                  state: s == null || s.link == RingLink.disconnected
                      ? '未接続'
                      : '接続中',
                  battery: s?.batteryPercent,
                ),
                const SizedBox(height: 12),
                RowGroup([
                  ListRow(
                    key: const ValueKey('ring-rename'),
                    icon: Icons.edit_outlined,
                    label: '名前を変える',
                    trailing: const ValueChevron(null),
                    onTap: _rename,
                  ),
                  ListRow(
                    key: const ValueKey('ring-sync'),
                    icon: Icons.sync,
                    label: '今すぐ同期',
                    trailing: ValueChevron(
                      _syncing || s?.link == RingLink.syncing ? '同期中' : null,
                    ),
                    onTap: _sync,
                  ),
                  if (forget != null)
                    ListRow(
                      key: const ValueKey('ring-forget'),
                      icon: Icons.link_off,
                      label: 'リングを外す',
                      trailing: const ValueChevron(null),
                      onTap: () => _forget(forget),
                    ),
                ]),
              ] else if (!waiting) ...[
                const _Card(name: 'リング', state: '未設定'),
                if (setup != null) ...[
                  const SizedBox(height: 20),
                  PillButton(
                    'リングをつなぐ',
                    key: const ValueKey('ring-pair'),
                    onTap: () => _pair(setup),
                  ),
                ],
              ],
            ],
          );
        },
      ),
    );
  }
}

/// Same look as the ring card on マイページ.
class _Card extends StatelessWidget {
  const _Card({required this.name, required this.state, this.battery});
  final String name;
  final String state;
  final int? battery;

  @override
  Widget build(BuildContext context) => CardBox(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: Tk.ground,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Tk.ink, width: 2.4),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  state,
                  style: const TextStyle(fontSize: 13, color: Tk.grey1),
                ),
              ],
            ),
          ),
          if (battery != null)
            Text(
              '$battery%',
              semanticsLabel: 'バッテリー $battery%',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
        ],
      ),
    ),
  );
}

/// Pairing outside the first-run setup, on the setup's own pages:
/// Bluetooth → 探す → 選ぶ → 名前, then back to リング.
class _PairFlow extends RingSteps {
  _PairFlow(this.rings, this.profile, this.home);

  @override
  final RingSetup rings;
  final Profile profile;

  /// The リング page this flow returns to.
  final Route<dynamic>? home;

  /// Set once a ring is connected.
  FoundRing? ring;

  @override
  String? get ringName => null;

  @override
  Widget heading(int step, String title, {String? lead}) =>
      StepHeading(step - 1, title, lead: lead, total: 4);

  @override
  Widget top(BuildContext context) => const TopBar();

  void _leave(BuildContext context) =>
      Navigator.of(context).popUntil((r) => r == home || r.isFirst);

  @override
  void skipRing(BuildContext context) {
    if (onTop(context)) _leave(context);
  }

  @override
  void connected(BuildContext context, FoundRing r) {
    if (!onTop(context)) return;
    ring = r;
    next(context, NameScreen(flow: this));
  }

  @override
  void named(BuildContext context, String? name) {
    if (!onTop(context)) return;
    profile.setRingName(name);
    _leave(context);
  }
}

/// 名前 opened alone from リング.
class _Rename extends NameStep {
  _Rename(this.profile);
  final Profile profile;

  @override
  String? get ringName => profile.ringName;

  @override
  bool get nameOptional => false;

  @override
  Widget heading(int step, String title, {String? lead}) =>
      Heading(title, lead: lead);

  @override
  Widget top(BuildContext context) => const TopBar();

  @override
  void named(BuildContext context, String? name) {
    if (!onTop(context)) return;
    profile.setRingName(name);
    Navigator.of(context).pop();
  }
}
