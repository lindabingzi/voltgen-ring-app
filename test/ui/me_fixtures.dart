import 'package:voltgen_ring/ui/screens/me/cycle.dart';
import 'package:voltgen_ring/ui/screens/me/data_ai.dart';
import 'package:voltgen_ring/ui/screens/me/lock_notify.dart';
import 'package:voltgen_ring/ui/screens/me/me.dart';
import 'package:voltgen_ring/ui/screens/me/monitoring.dart';
import 'package:voltgen_ring/ui/screens/me/notify_settings.dart';
import 'package:voltgen_ring/ui/screens/me/ring.dart';
import 'package:voltgen_ring/ui/screens/me/toggles.dart';

const meFixture = MeData(
  ringName: 'ルナ',
  ringId: 'A1F3',
  status: '接続中 ・ 3分前に同期',
  battery: 78,
  batteryLeft: 'あと約 4 日',
  account: '未ログイン',
  gender: '男性',
);

const ringFixture = RingData(
  name: 'ルナ',
  battery: 78,
  size: 9,
  firmware: '1.0.91',
  firmwareStatus: '最新です',
  gestures: true,
  remoteShutter: false,
  quietHours: '23:00–7:00',
);

const monitoringFixture = MonitoringData(
  ringName: 'ルナ',
  heartInterval: '30 分ごと',
  toggles: [
    MeToggle('spo2', '血中酸素', '睡眠中', true),
    MeToggle('hrv', '心拍変動 (HRV)', '30 分ごと', true),
    MeToggle('temperature', '体表温', '睡眠中', true),
    MeToggle('stress', 'ストレス', '日中 1 時間ごと', false),
  ],
  bloodPressure: MeToggle('bloodPressure', '血圧 (推定・参考値)', '医療機器ではありません', false),
);

const notifyFixture = NotifySettingsData(
  ringName: 'ルナ',
  toggles: [
    MeToggle('weekly', '今週のまとめ', '毎週月曜の朝', true),
    MeToggle('change', 'いつもと違う変化', '気づいたときだけ', true),
    MeToggle('charge', '充電のお知らせ', 'バッテリーが 24 時間もたないとき、寝る前に', true),
    MeToggle('line', 'LINE でも受け取る', 'まとめを LINE に届けます', false),
  ],
);

const dataAIFixture = DataAIData(
  summary:
      '12/1〜12/30 の記録: 平均睡眠 6時間58分、就寝 23:42 (±24分)、安静時心拍数 59 bpm、1日平均 7,120 歩…',
  appleHealth: true,
);

final cycleFixture = CycleData(
  phase: '生理のあと',
  day: 11,
  line: '体が軽く感じやすいころだよ。',
  next: '次の生理は 12月30日ごろ',
  phaseEnds: const [5, 13, 21, 28],
  phaseOpacity: const [1, 0.2, 0.2, 0.42],
  today: DateTime(2026, 12, 12),
  periodDays: {for (var d = 2; d <= 6; d++) DateTime(2026, 12, d)},
  predictedDays: {DateTime(2026, 12, 30), DateTime(2026, 12, 31)},
  cycleLength: 28,
  periodLength: 5,
);

const lockFixture = LockNotifyData(
  date: '12月15日 月曜日',
  time: '7:42',
  notes: [
    LockNote(
      when: 'いま',
      title: 'ルナより：今週のまとめ',
      body: '寝る時刻がそろって、平均睡眠が先週より 18 分伸びました。',
    ),
    LockNote(
      when: '日 21:00',
      title: 'ルナより：寝る前に充電をお願いします',
      body: '今夜の途中でバッテリーが切れそうです。いま充電すると、今夜も眠りを見守れます。',
    ),
    LockNote(
      when: '木 7:30',
      title: 'ルナより：昨夜はぐっすりでした',
      body: '深い睡眠がいつもより 20 分長め。昨日よく歩いたからかもしれません。',
    ),
    LockNote(
      when: '土 9:00',
      title: 'ルナに 3 日分の記録がたまっています',
      body: 'ルナが覚えていられるのは約 7 日分です。開くだけで保存します。',
    ),
  ],
);
