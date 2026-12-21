// Builds the マイページ pages' data from the profile, the app settings and
// the ring's status.
import 'package:clock/clock.dart';

import '../../data/day_metrics.dart';
import '../../profile.dart';
import '../../ring/models.dart';
import '../../store/settings.dart';
import '../../ui/screens/me/data_ai.dart';
import '../../ui/screens/me/me.dart';
import '../../ui/screens/me/monitoring.dart';
import '../../ui/screens/me/notify_settings.dart';
import '../../ui/screens/me/ring.dart';
import '../../ui/screens/me/toggles.dart';
import '../app_model.dart';

String _linkText(RingLink? link, DateTime? synced) {
  final base = switch (link) {
    RingLink.connected => '接続中',
    RingLink.syncing => '同期中',
    RingLink.connecting => '接続中',
    RingLink.disconnected || null => '未接続',
  };
  if (link != RingLink.connected || synced == null) return base;
  final m = clock.now().difference(synced).inMinutes;
  if (m < 1) return '$base ・ たった今同期';
  if (m < 60) return '$base ・ $m分前に同期';
  return '$base ・ ${m ~/ 60}時間前に同期';
}

/// About 5 days on a full charge: a guide (目安), not a ring value.
String batteryLeft(int battery) {
  final days = (battery / 20).floor();
  return days >= 1 ? 'あと約 $days 日' : 'あと 1 日未満';
}

MeData meData(AppModel m, RingStatus? status) {
  final p = m.profile;
  final battery = status?.batteryPercent ?? m.lastBattery ?? 0;
  final cycle = m.cycle;
  return MeData(
    ringName: m.watcher,
    ringId: p.ringSerial ?? '',
    status: _linkText(status?.link, m.lastSyncAt),
    battery: battery,
    batteryLeft: batteryLeft(battery),
    account: p.signIn?.label ?? '未ログイン',
    gender: p.gender?.label ?? '未設定',
    connected: status != null && status.link != RingLink.disconnected,
    cycleDay: !m.female
        ? null
        : cycle != null && cycle.hasData
        ? '${cycle.info.dayOn(m.today)} 日目'
        : '—',
  );
}

/// What the ring itself would report (size, firmware, quiet hours). The
/// ring interface has none of it yet: the demo ring shows the
/// prototype's values, a real one —.
RingData ringData(AppModel m, RingStatus? status) {
  final demo = isDemo(m.ring);
  return RingData(
    name: m.watcher,
    battery: status?.batteryPercent ?? m.lastBattery ?? 0,
    size: demo ? 9 : null,
    firmware: demo ? '1.0.91' : '—',
    firmwareStatus: demo ? '最新です' : '—',
    gestures: m.ringGestures,
    remoteShutter: m.ringShutter,
    quietHours: demo ? '23:00–7:00' : '—',
  );
}

MonitoringData monitoringData(AppModel m) {
  final s = m.settings;
  bool on(Monitor x) => s.monitor(x) != 'オフ';
  return MonitoringData(
    ringName: m.watcher,
    heartInterval: s.monitor(Monitor.heartRate),
    toggles: [
      MeToggle('spo2', '血中酸素', '睡眠中', on(Monitor.spo2)),
      MeToggle('hrv', '心拍変動 (HRV)', '30 分ごと', on(Monitor.hrv)),
      MeToggle('temperature', '体表温', '睡眠中', on(Monitor.temp)),
      MeToggle('stress', 'ストレス', '日中 1 時間ごと', on(Monitor.stress)),
    ],
    bloodPressure: MeToggle(
      'bloodPressure',
      '血圧 (推定・参考値)',
      '医療機器ではありません',
      on(Monitor.bp),
    ),
    cycleEstimate: m.female
        ? MeToggle(
            'cycleEstimate',
            '生理周期の目安',
            '体表温から、周期の目安を表示するよ',
            m.cycleEstimate,
          )
        : null,
  );
}

/// A switch on 健康モニタリング, as the ring is told (see monitorPlan).
void setMonitorToggle(AppModel m, String key, bool v) {
  final s = m.settings;
  switch (key) {
    case 'spo2':
      s.setMonitor(Monitor.spo2, v ? 'オン' : 'オフ');
    case 'hrv':
      s.setMonitor(Monitor.hrv, v ? 'オン' : 'オフ');
    case 'temperature':
      s.setMonitor(Monitor.temp, v ? '睡眠中' : 'オフ');
    case 'stress':
      s.setMonitor(Monitor.stress, v ? 'オン' : 'オフ');
    case 'bloodPressure':
      s.setMonitor(Monitor.bp, v ? '30 分ごと' : 'オフ');
    case 'cycleEstimate':
      m.cycleEstimate = v;
  }
}

/// 心拍数's interval in minutes (0 = off).
int heartMinutes(AppSettings s) {
  final v = s.monitor(Monitor.heartRate);
  return int.tryParse(v.split(' ').first) ?? 0;
}

void setHeartMinutes(AppSettings s, int minutes) =>
    s.setMonitor(Monitor.heartRate, minutes == 0 ? 'オフ' : '$minutes 分ごと');

const _noticeKeys = {
  'weekly': Notice.weekly,
  'change': Notice.change,
  'charge': Notice.battery,
  'line': Notice.line,
};

NotifySettingsData notifyData(AppModel m) {
  final s = m.settings;
  return NotifySettingsData(
    ringName: m.watcher,
    toggles: [
      MeToggle('weekly', '今週のまとめ', '毎週月曜の朝', s.notice(Notice.weekly)),
      MeToggle('change', 'いつもと違う変化', '気づいたときだけ', s.notice(Notice.change)),
      MeToggle(
        'charge',
        '充電のお知らせ',
        'バッテリーが 24 時間もたないとき、寝る前に',
        s.notice(Notice.battery),
      ),
      MeToggle(
        'line',
        'LINE でも受け取る',
        m.female ? 'まとめを LINE に届けるよ' : 'まとめを LINE に届けます',
        s.notice(Notice.line),
      ),
    ],
  );
}

void setNoticeToggle(AppSettings s, String key, bool v) {
  final n = _noticeKeys[key];
  if (n != null) s.setNotice(n, v);
}

DataAIData dataAIData(AppModel m, List<DayMetrics>? days) => DataAIData(
  summary: days == null
      ? ''
      : aiSummary(days).isEmpty
      ? 'まだ記録がありません'
      : aiSummary(days),
  appleHealth: m.appleHealth,
  includeCycle: m.female ? m.includeCycle : null,
);
