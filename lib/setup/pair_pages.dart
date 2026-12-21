// The pairing pages (Bluetooth → 探す → 選ぶ → 名前), shared by the
// first-run setup and pairing from マイページ.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app/feedback.dart';
import '../app/routes.dart';
import '../ring/ring_device.dart' show BluetoothOffException;
import '../ui/screens/onb/setup.dart' as onb;
import 'setup_services.dart';

/// What 名前 needs from the flow it is shown in.
abstract class NameStep {
  /// Shown in the field when the page opens.
  String? get ringName;

  /// False hides あとで: the page was opened only to change the name.
  bool get nameOptional => true;
  bool get female;

  /// [name] is trimmed and not empty, or null for あとで.
  void named(BuildContext context, String? name);
}

/// What the pairing pages need from the flow they are shown in.
abstract class RingSteps extends NameStep {
  RingSetup get rings;

  void next(BuildContext context, Widget page) {
    if (!onTop(context)) return;
    Navigator.of(context).push(fadeRoute<void>(page));
  }

  /// あとで on Bluetooth: go on without a ring.
  void skipRing(BuildContext context);

  void connected(BuildContext context, FoundRing r);
}

/// 2 Bluetooth をオンにする.
class BluetoothPage extends StatefulWidget {
  const BluetoothPage({super.key, required this.flow});
  final RingSteps flow;

  @override
  State<BluetoothPage> createState() => _BluetoothPageState();
}

class _BluetoothPageState extends State<BluetoothPage> {
  bool _asking = false;

  Future<void> _allow() async {
    if (_asking) return;
    _asking = true;
    var ok = false;
    try {
      ok = await widget.flow.rings.requestBluetooth();
    } catch (_) {}
    _asking = false;
    if (!mounted) return;
    if (ok) {
      widget.flow.next(context, SearchPage(flow: widget.flow));
    } else {
      showToast(context, 'スマホの設定で Bluetooth を許可してください');
    }
  }

  @override
  Widget build(BuildContext context) => onb.OnbBluetoothView(
    female: widget.flow.female,
    onAllow: _allow,
    onLater: () => widget.flow.skipRing(context),
  );
}

/// 3 探す: moves on by itself once rings are seen.
class SearchPage extends StatefulWidget {
  const SearchPage({
    super.key,
    required this.flow,
    this.settle = const Duration(milliseconds: 800),
    this.timeout = const Duration(seconds: 20),
  });
  final RingSteps flow;

  /// Waits this long after the first ring so nearer ones can come in.
  final Duration settle;

  /// Says nothing was found after this long, and searches again.
  final Duration timeout;

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  StreamSubscription<List<FoundRing>>? _sub;
  Timer? _timer, _settle;
  List<FoundRing> _seen = const [];
  bool _left = false;

  @override
  void initState() {
    super.initState();
    _scan();
  }

  void _scan() {
    _sub?.cancel();
    _timer?.cancel();
    _sub = widget.flow.rings.scan().listen(
      (list) {
        _seen = list;
        if (list.isNotEmpty && _settle == null) {
          _settle = Timer(widget.settle, _show);
        }
      },
      onError: (Object e) {
        if (!mounted) return;
        showToast(
          context,
          e is BluetoothOffException
              ? 'スマホの Bluetooth をオンにしてください。'
              : 'リングが見つかりません',
        );
      },
    );
    _timer = Timer(widget.timeout, () {
      if (!mounted || _seen.isNotEmpty) return;
      showToast(context, 'リングが見つかりません');
      _scan();
    });
  }

  void _show() {
    if (_left || !mounted || _seen.isEmpty || !onTop(context)) return;
    _left = true;
    _sub?.cancel();
    _timer?.cancel();
    Navigator.of(context).pushReplacement(
      fadeRoute<void>(PickPage(flow: widget.flow, rings: _seen)),
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    _timer?.cancel();
    _settle?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => onb.OnbSearchView(
    female: widget.flow.female,
    animate: true,
    onShowFound: _show,
  );
}

/// 4 選ぶ: the rings seen, nearest first.
class PickPage extends StatefulWidget {
  const PickPage({super.key, required this.flow, required this.rings});
  final RingSteps flow;
  final List<FoundRing> rings;

  @override
  State<PickPage> createState() => _PickPageState();
}

class _PickPageState extends State<PickPage> {
  bool _busy = false;

  static String _detail(FoundRing r) {
    final where = r.near ? 'すぐ近く' : '少し離れた場所';
    return r.battery == null ? where : '$where ・ バッテリー ${r.battery}%';
  }

  Future<void> _connect(String serial) async {
    if (_busy) return;
    final r = widget.rings.firstWhere((r) => r.serial == serial);
    _busy = true;
    try {
      await widget.flow.rings.connect(r);
      if (mounted) widget.flow.connected(context, r);
    } catch (_) {
      if (mounted) showToast(context, '接続できませんでした');
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) => onb.OnbPickRingView(
    female: widget.flow.female,
    rings: [
      for (final r in widget.rings)
        onb.FoundRing(r.serial, _detail(r), inReach: r.near),
    ],
    selected: 0,
    onConnect: _connect,
  );
}

/// 5 名前をつける.
class NamePage extends StatelessWidget {
  const NamePage({super.key, required this.flow});
  final NameStep flow;

  @override
  Widget build(BuildContext context) => onb.OnbNameView(
    initial: flow.ringName ?? '',
    autofocus: true,
    female: flow.female,
    onSubmit: (n) {
      final t = n.trim();
      if (t.isEmpty && !flow.nameOptional) return;
      flow.named(context, t.isEmpty ? null : t);
    },
    onLater: flow.nameOptional ? () => flow.named(context, null) : null,
  );
}
