import 'dart:async';

import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../../store/workout_store.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import '../../widgets/confirm.dart';
import '../../widgets/nav.dart';
import '../../widgets/run_clock.dart';
import 'sports.dart';

export 'sports.dart' show frequentSports;

/// Hiragana, lower case and full-width letters match too, so a name is
/// found while it is still being typed. Spaces do not count.
String _fold(String s) => String.fromCharCodes([
  for (final c in s.replaceAll(RegExp(r'\s'), '').runes)
    if (c >= 0x3041 && c <= 0x3096)
      c + 0x60
    else if (c >= 0xFF01 && c <= 0xFF5E)
      c - 0xFEE0
    else
      c,
]).toUpperCase();

List<String> filterSports(List<String> all, String query) {
  final q = _fold(query);
  return q.isEmpty
      ? all
      : [
          for (final s in all)
            if (_fold(s).contains(q) ||
                _fold(sportReadings[s] ?? '').contains(q))
              s,
        ];
}

class SportPickerScreen extends StatefulWidget {
  const SportPickerScreen({super.key, this.sports, this.store});

  /// Defaults to the ring's list ([allSports]).
  final List<String>? sports;

  /// Where a finished session is saved; null saves nothing.
  final WorkoutStore? store;

  @override
  State<SportPickerScreen> createState() => _SportPickerScreenState();
}

class _SportPickerScreenState extends State<SportPickerScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final shown = filterSports(widget.sports ?? allSports, _query);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            const Row(
              children: [
                BackCircle(),
                Expanded(
                  child: Center(
                    child: Text(
                      '運動を選ぶ',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 44),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              constraints: const BoxConstraints(minHeight: 44),
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: Tk.card,
                borderRadius: BorderRadius.circular(14),
              ),
              child: TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  hintText: '種目を探す',
                  hintStyle: TextStyle(color: Tk.grey2),
                  isCollapsed: true,
                  contentPadding: EdgeInsets.symmetric(vertical: 12),
                ),
                style: const TextStyle(fontSize: 16),
              ),
            ),
            const SizedBox(height: 12),
            if (shown.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 28),
                child: Center(
                  child: Text(
                    '見つかりませんでした',
                    style: TextStyle(fontSize: 15, color: Tk.grey1),
                  ),
                ),
              )
            else
              CardBox(
                child: Column(
                  children: [
                    for (var i = 0; i < shown.length; i++)
                      Semantics(
                        button: true,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => Navigator.of(context).pushReplacement(
                            fadeRoute<void>(
                              WorkoutRecordingScreen(
                                sport: shown[i],
                                store: widget.store,
                              ),
                            ),
                          ),
                          child: Container(
                            // Taller only when large text needs two lines.
                            constraints: const BoxConstraints(minHeight: 54),
                            padding: const EdgeInsets.fromLTRB(18, 10, 12, 10),
                            decoration: BoxDecoration(
                              border: i == 0
                                  ? null
                                  : const Border(
                                      top: BorderSide(
                                        color: Tk.line,
                                        width: .5,
                                      ),
                                    ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    shown[i],
                                    style: const TextStyle(fontSize: 16),
                                  ),
                                ),
                                const Chevron(),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// 0:07, 59:59, then 1:00:00.
String clockOf(Duration d) {
  String two(int n) => n.toString().padLeft(2, '0');
  final s = two(d.inSeconds % 60);
  return d.inHours == 0
      ? '${d.inMinutes}:$s'
      : '${d.inHours}:${two(d.inMinutes % 60)}:$s';
}

class WorkoutRecordingScreen extends StatefulWidget {
  const WorkoutRecordingScreen({super.key, required this.sport, this.store});
  final String sport;
  final WorkoutStore? store;

  @override
  State<WorkoutRecordingScreen> createState() => _WorkoutRecordingScreenState();
}

class _WorkoutRecordingScreenState extends State<WorkoutRecordingScreen> {
  final _clock = RunClock();
  final _startedAt = clock.now();
  Timer? _tick;

  bool get _paused => !_clock.running;
  Duration get _elapsed => Duration(seconds: _clock.elapsed.inSeconds);

  @override
  void initState() {
    super.initState();
    _clock.start();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_paused) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  void _finish() {
    _tick?.cancel();
    final elapsed = _elapsed;
    final saved = savedOrNot(
      widget.store?.add(
        kind: SessionKind.sport,
        sport: widget.sport,
        start: _startedAt,
        duration: elapsed,
      ),
    );
    Navigator.of(context).pushReplacement(
      fadeRoute<void>(
        WorkoutDoneScreen(sport: widget.sport, elapsed: elapsed, saved: saved),
      ),
    );
  }

  Future<void> _leave() async {
    if (await confirmDiscard(context) && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<void>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: _body(),
    );
  }

  Widget _body() {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
          child: Column(
            children: [
              Row(
                children: [
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      widget.sport,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: _paused ? Tk.grey2 : Tk.heart,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _paused ? '一時停止中' : '記録中',
                    style: const TextStyle(fontSize: 13, color: Tk.grey1),
                  ),
                  const SizedBox(width: 4),
                ],
              ),
              const Spacer(),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  clockOf(_elapsed),
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: 84,
                    height: 1,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Spacer(flex: 2),
              Row(
                children: [
                  Expanded(
                    child: PillButton(
                      _paused ? '再開する' : '一時停止',
                      dark: false,
                      onTap: () => setState(
                        () => _paused ? _clock.start() : _clock.pause(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: PillButton('終了する', onTap: _finish)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class WorkoutDoneScreen extends StatelessWidget {
  const WorkoutDoneScreen({
    super.key,
    required this.sport,
    required this.elapsed,
    this.saved,
  });
  final String sport;
  final Duration elapsed;

  /// False when the write failed; see [savedOrNot].
  final Future<bool>? saved;

  @override
  Widget build(BuildContext context) => WorkoutResult(
    name: sport,
    elapsed: elapsed,
    figures: [(clockOf(elapsed), '時間')],
    saved: saved,
  );
}

/// The result page of every workout, recorded or メリハリウォーク: name,
/// おつかれさまでした, one card of figures, notes, 閉じる.
class WorkoutResult extends StatelessWidget {
  const WorkoutResult({
    super.key,
    required this.name,
    required this.elapsed,
    required this.figures,
    this.saved,
  });
  final String name;
  final Duration elapsed;

  /// (value, label) pairs, side by side in one card.
  final List<(String, String)> figures;
  final Future<bool>? saved;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 48, 16, 16),
          child: FillScroll(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    name,
                    style: const TextStyle(fontSize: 13, color: Tk.grey1),
                  ),
                ),
                const SizedBox(height: 6),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    'おつかれさまでした',
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  key: const ValueKey('workout-figures'),
                  padding: const EdgeInsets.symmetric(
                    vertical: 20,
                    horizontal: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Tk.card,
                    borderRadius: BorderRadius.circular(Tk.rCard),
                  ),
                  child: Row(
                    children: [for (final (v, l) in figures) _Fig(v, l)],
                  ),
                ),
                if (!WorkoutStore.keeps(elapsed)) const TooShortNote(),
                NotSavedNote(saved),
                const Spacer(),
                PillButton('閉じる', onTap: () => Navigator.of(context).pop()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Fig extends StatelessWidget {
  const _Fig(this.value, this.label);
  final String value, label;

  /// Read label first, and a clock as words: 「時間 30 分 0 秒」.
  String get _spoken {
    final m = RegExp(r'^(?:(\d+):)?(\d+):(\d\d)$').firstMatch(value);
    if (m == null) return '$label $value';
    final h = m.group(1),
        a = int.parse(m.group(2)!),
        b = int.parse(m.group(3)!);
    return h == null
        ? '$label $a 分 $b 秒'
        : '$label ${int.parse(h)} 時間 $a 分 $b 秒';
  }

  @override
  Widget build(BuildContext context) => Expanded(
    child: Semantics(
      container: true,
      label: _spoken,
      excludeSemantics: true,
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(fontSize: 12, color: Tk.grey1)),
        ],
      ),
    ),
  );
}

/// Shown on a result screen when the session was too short to keep.
class TooShortNote extends StatelessWidget {
  const TooShortNote({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.fromLTRB(4, 10, 4, 0),
    child: Text(
      '1 分未満は保存されません。',
      style: TextStyle(fontSize: 13, color: Tk.grey1),
    ),
  );
}

/// Whether a write went through. Never fails itself, so a failed write
/// is told to the user instead of being lost as an unhandled error.
Future<bool>? savedOrNot(Future<WorkoutRecord?>? write) =>
    write?.then((_) => true, onError: (_) => false);

/// Shown on a result screen when the session could not be written.
class NotSavedNote extends StatelessWidget {
  const NotSavedNote(this.saved, {super.key});
  final Future<bool>? saved;

  @override
  Widget build(BuildContext context) => FutureBuilder<bool>(
    future: saved,
    builder: (context, s) => s.data == false
        ? const Padding(
            padding: EdgeInsets.fromLTRB(4, 10, 4, 0),
            child: Text(
              '保存できませんでした。',
              style: TextStyle(fontSize: 13, color: Tk.grey1),
            ),
          )
        : const SizedBox.shrink(),
  );
}
