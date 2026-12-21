// Prototype values of the sign-in and setup screens (group onb).
import 'package:voltgen_ring/ui/screens/onb/setup.dart';
import 'package:voltgen_ring/ui/screens/onb/welcome_back.dart';

const onbWelcomeBackFixture = WelcomeBackData(
  days: 289,
  ringName: 'ルナ',
  serial: 'A1F3',
  gender: '男性',
  consent: '済み',
);

const onbFoundRingsFixture = [
  FoundRing('A1F3', 'すぐ近く ・ バッテリー 78%'),
  FoundRing('7C02', '少し離れた場所', inReach: false),
];

const onbRingNameHasFixture = RingNameData(serial: 'A1F3', name: 'ルナ');
const onbRingNameNoneFixture = RingNameData(serial: 'B7C2');

const onbRingName = 'ルナ';

const onbDoneFixture = OnbDoneData(
  ringName: 'ルナ',
  settings: [('心拍・血中酸素の自動測定', 'オン'), ('Apple ヘルスケアに保存', 'オン')],
);

const onbSyncFixture = OnbSyncData(percent: 64, days: 7);

// Female (plum) screens.
const onbFWelcomeBackFixture = WelcomeBackData(
  days: 289,
  ringName: 'ルナ',
  serial: 'A1F3',
  gender: '女性',
  consent: '済み',
);

const onbFDoneFixture = OnbDoneData(
  ringName: 'ルナ',
  settings: [('心拍・血中酸素の自動記録', 'オン'), ('Apple ヘルスケアに保存', 'オン')],
);
