import 'package:flutter_test/flutter_test.dart';
import 'package:voltgen_ring/device_auth.dart';
import 'package:voltgen_ring/app/pages/me_pages.dart' show cycleUnlockReason;

/// The device unlock the test drives.
class FakeAuth implements DeviceAuth {
  FakeAuth({this.has = true, this.allow = true, this.error});
  bool has;
  bool allow;
  Object? error;
  final reasons = <String>[];

  @override
  Future<bool> available() async {
    if (error != null) throw error!;
    return has;
  }

  @override
  Future<bool> authenticate(String reason) async {
    reasons.add(reason);
    if (error != null) throw error!;
    return allow;
  }
}

void main() {
  late FakeAuth fake;
  late DeviceAuth real;

  setUp(() {
    real = deviceAuth;
    deviceAuth = fake = FakeAuth();
  });
  tearDown(() => deviceAuth = real);

  group('device auth', () {
    test('a cancelled prompt is a refusal', () async {
      fake.allow = false;
      expect(await deviceAuthenticate(reason: 'r'), isFalse);
      fake.allow = true;
      expect(await deviceAuthenticate(reason: 'r'), isTrue);
    });

    test('a platform error is a refusal, not a crash', () async {
      fake.error = StateError('no activity');
      expect(await deviceAuthenticate(reason: 'r'), isFalse);
      expect(await deviceAuthAvailable(), isFalse);
    });

    test('without the native side nothing is available or allowed', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      deviceAuth = real;
      expect(await deviceAuthAvailable(), isFalse);
      expect(await deviceAuthenticate(reason: 'r'), isFalse);
    });

    test('the reason is short Japanese', () {
      expect(cycleUnlockReason, '生理周期を開きます');
    });
  });
}
