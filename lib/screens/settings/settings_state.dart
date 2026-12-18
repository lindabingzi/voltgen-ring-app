import 'package:material_ui/material_ui.dart';

/// What the ring measures on its own, and how often.
enum Monitor {
  heartRate('心拍数', Icons.favorite_border, _intervals, '30 分ごと'),
  spo2('血中酸素', Icons.water_drop_outlined, _night, '睡眠中'),
  hrv('心拍変動 (HRV)', Icons.monitor_heart_outlined, _intervals, '30 分ごと'),
  temp('体表温', Icons.thermostat_outlined, _night, '睡眠中'),
  stress('ストレス', Icons.spa_outlined, _day, '日中 1 時間ごと'),
  bp('血圧 (推定)', Icons.speed, _night, 'オフ');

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

enum Notice {
  weekly('今週のまとめ', '毎週月曜の朝', true),
  change('いつもと違う変化', '気づいたときだけ', true),
  battery('充電のお知らせ', '寝る前に', true),
  line('LINE でも受け取る', 'まとめを LINE に届けます', false);

  const Notice(this.label, this.sub, this.initial);
  final String label, sub;
  final bool initial;
}

/// App settings held in memory. Persisting them and sending the monitor
/// intervals to the ring come with the BLE bridge.
class AppSettings extends ChangeNotifier {
  final Map<Monitor, String> _monitor = {
    for (final m in Monitor.values) m: m.initial,
  };
  final Map<Notice, bool> _notice = {
    for (final n in Notice.values) n: n.initial,
  };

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
