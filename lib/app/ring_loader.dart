import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../ring/models.dart';
import '../ring/ring_device.dart';
import 'app_model.dart';

/// Reads something from the ring for a page, and reads it again when the
/// ring, the day or [args] change and whenever a sync has finished (the
/// link goes back to connected). Also passes on the ring's status.
class RingLoader<T> extends StatefulWidget {
  const RingLoader({
    super.key,
    required this.load,
    required this.builder,
    this.args,
  });

  final Future<T> Function(RingDevice ring, DateTime today) load;

  /// [data] is the last value read (kept while a new read runs);
  /// [loaded] is false until the first read has ended.
  final Widget Function(
    BuildContext context,
    RingStatus? status,
    T? data,
    bool loaded,
  )
  builder;

  /// Anything else the read depends on (a chosen day, a period).
  final Object? args;

  @override
  State<RingLoader<T>> createState() => _RingLoaderState<T>();
}

class _RingLoaderState<T> extends State<RingLoader<T>> {
  RingDevice? _ring;
  DateTime? _today;
  StreamSubscription<RingStatus>? _sub;
  RingStatus? _status;
  RingLink? _last;
  T? _data;
  bool _loaded = false;
  int _gen = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final m = AppScope.of(context);
    if (!identical(m.ring, _ring)) {
      _ring = m.ring;
      _listen(m);
      _today = m.today;
      _read();
    } else if (m.today != _today) {
      _today = m.today;
      _read();
    }
  }

  @override
  void didUpdateWidget(RingLoader<T> old) {
    super.didUpdateWidget(old);
    if (old.args != widget.args) _read();
  }

  void _listen(AppModel m) {
    _sub?.cancel();
    _last = null;
    _status = null;
    _sub = m.ring.status.listen((s) {
      m.heard(s);
      final done =
          s.link == RingLink.connected &&
          _last != null &&
          _last != RingLink.connected;
      _last = s.link;
      if (!mounted) return;
      setState(() => _status = s);
      if (done) _read();
    }, onError: (Object _) {});
  }

  void _read() {
    final gen = ++_gen;
    final ring = _ring!, today = _today!;
    Future<T>.sync(() => widget.load(ring, today)).then(
      (v) {
        if (!mounted || gen != _gen) return;
        setState(() {
          _data = v;
          _loaded = true;
        });
      },
      onError: (Object e) {
        debugPrint('read failed ($e)');
        if (!mounted || gen != _gen) return;
        setState(() => _loaded = true);
      },
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, _status, _data, _loaded);
}
