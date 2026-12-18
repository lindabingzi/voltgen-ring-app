import 'package:material_ui/material_ui.dart';

/// What the ring measures on its own, and how often.
enum Monitor {
  heartRate('心拍数', Icons.favorite_border, _intervals, '30 分ごと'),
  spo2('血中酸素', Icons.water_drop_outlined, _onOff, 'オン'),
  hrv('心拍変動 (HRV)', Icons.monitor_heart_outlined, _onOff, 'オン'),
  temp('体表温', Icons.thermostat_outlined, _night, '睡眠中'),
  stress('ストレス', Icons.spa_outlined, _onOff, 'オン'),
  bp('血圧 (推定)', Icons.speed, _bp, 'オフ');

  const Monitor(this.label, this.icon, this.options, this.initial);
  final String label;
  final IconData icon;
  final List<String> options;
  final String initial;
}

const _intervals = [
  'オフ',
  '5 分ごと',
  '10 分ごと',
  '15 分ごと',
  '20 分ごと',
  '30 分ごと',
  '60 分ごと',
];
const _night = ['オフ', '睡眠中', '30 分ごと', '60 分ごと'];
const _day = ['オフ', '日中 30 分ごと', '日中 1 時間ごと'];

/// The ring has only a switch for SpO2, HRV and stress (see monitorPlan).
const _onOff = ['オフ', 'オン'];

/// Options that older versions saved for an on/off-only monitor. Each
/// meant "measure", so it comes back as オン.
final _legacyOn = {..._intervals, ..._night, ..._day}..remove('オフ');

/// The ring takes blood pressure over the whole day: "while asleep"
/// cannot be told to it (see monitorPlan).
const _bp = ['オフ', '30 分ごと', '60 分ごと'];

enum Notice {
  weekly('今週のまとめ', '毎週月曜の朝', true),
  change('いつもと違う変化', '気づいたときだけ', true),
  battery('充電のお知らせ', '寝る前に', true),
  line('LINE でも受け取る', 'まとめを LINE に届けます', false);

  const Notice(this.label, this.sub, this.initial);
  final String label, sub;
  final bool initial;
}

/// App settings. Sending the monitor intervals to the ring comes with
/// the BLE bridge.
class AppSettings extends ChangeNotifier {
  final Map<Monitor, String> _monitor = {
    for (final m in Monitor.values) m: m.initial,
  };
  final Map<Notice, bool> _notice = {
    for (final n in Notice.values) n: n.initial,
  };

  Map<String, dynamic> toJson() => {
        'monitor': {for (final e in _monitor.entries) e.key.name: e.value},
        'notice': {for (final e in _notice.entries) e.key.name: e.value},
      };

  /// Puts back what [toJson] wrote. An interval saved by an older
  /// version for an on/off-only monitor reads as オン. Any other choice
  /// that no longer exists keeps its default.
  void restore(Map<String, dynamic>? j) {
    if (j == null) return;
    final m = j['monitor'], n = j['notice'];
    for (final k in Monitor.values) {
      final v = m is Map ? m[k.name] : null;
      _monitor[k] = v is! String
          ? k.initial
          : k.options.contains(v)
              ? v
              : identical(k.options, _onOff) && _legacyOn.contains(v)
                  ? 'オン'
                  : k.initial;
    }
    for (final k in Notice.values) {
      final v = n is Map ? n[k.name] : null;
      _notice[k] = v is bool ? v : k.initial;
    }
    notifyListeners();
  }

  String monitor(Monitor m) => _monitor[m]!;
  bool notice(Notice n) => _notice[n]!;

  void setMonitor(Monitor m, String v) {
    if (_monitor[m] == v) return;
    _monitor[m] = v;
    notifyListeners();
  }

  void setNotice(Notice n, bool v) {
    if (_notice[n] == v) return;
    _notice[n] = v;
    notifyListeners();
  }
}

final appSettings = AppSettings();
