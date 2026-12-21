import 'dart:async';

/// Services the first-run setup needs. Both are interfaces with a fake
/// implementation; the real ones (auth server, BLE bridge) plug in later
/// without touching the screens.

enum Gender { female, male }

enum SignInMethod { apple, google, line, email, phone }

/// What the server knows about the person after sign-in.
class Account {
  const Account({
    required this.id,
    required this.method,
    this.returning = false,
    this.gender,
    this.ringName,
    this.ringSerial,
    this.recordDays = 0,
    this.healthConsent = false,
  });

  final String id;
  final SignInMethod method;

  /// True when the account already existed (re-install, new phone).
  final bool returning;
  final Gender? gender;
  final String? ringName;
  final String? ringSerial;
  final int recordDays;
  final bool healthConsent;
}

class AuthException implements Exception {
  const AuthException(this.message);
  final String message;
  @override
  String toString() => message;
}

abstract interface class AuthService {
  Future<Account> signInWithApple();
  Future<Account> signInWithGoogle();
  Future<Account> signInWithLine();

  /// Sends a 6-digit code. [phone] is a national number such as 09012345678.
  Future<void> sendEmailCode(String email);
  Future<void> sendSmsCode(String phone);

  /// Throws [AuthException] when the code is wrong or expired.
  Future<Account> verifyEmailCode(String email, String code);
  Future<Account> verifySmsCode(String phone, String code);
}

/// Accepts any 6-digit code except 000000. Identifiers in [known] come back
/// as returning accounts so the おかえりなさい path can be tried.
class FakeAuthService implements AuthService {
  FakeAuthService({
    this.known = const {'back@example.com', '09000000000'},
    this.delay = const Duration(milliseconds: 400),
  });

  final Set<String> known;
  final Duration delay;

  Account _account(String id, SignInMethod m) => known.contains(id)
      ? Account(
          id: id,
          method: m,
          returning: true,
          gender: Gender.male,
          ringName: 'ルナ',
          ringSerial: 'A1F3',
          recordDays: 289,
          healthConsent: true,
        )
      : Account(id: id, method: m);

  Future<void> _wait() => Future<void>.delayed(delay);

  @override
  Future<Account> signInWithApple() async {
    await _wait();
    return _account('apple', SignInMethod.apple);
  }

  @override
  Future<Account> signInWithGoogle() async {
    await _wait();
    return _account('google', SignInMethod.google);
  }

  @override
  Future<Account> signInWithLine() async {
    await _wait();
    return _account('line', SignInMethod.line);
  }

  @override
  Future<void> sendEmailCode(String email) => _wait();

  @override
  Future<void> sendSmsCode(String phone) => _wait();

  Future<Account> _verify(String id, String code, SignInMethod m) async {
    await _wait();
    if (code == '000000') {
      throw const AuthException('コードが違います');
    }
    return _account(id, m);
  }

  @override
  Future<Account> verifyEmailCode(String email, String code) =>
      _verify(email.trim().toLowerCase(), code, SignInMethod.email);

  @override
  Future<Account> verifySmsCode(String phone, String code) =>
      _verify(phone, code, SignInMethod.phone);
}

/// A ring seen during the scan. [serial] is the 4 characters engraved
/// inside the ring.
class FoundRing {
  const FoundRing({
    required this.serial,
    required this.rssi,
    this.battery,
    String? id,
  }) : id = id ?? serial;

  /// What the bridge connects to: MAC address on Android, peripheral
  /// UUID on iOS.
  final String id;
  final String serial;
  final int rssi;
  final int? battery;

  bool get near => rssi >= -60;
}

/// Pairing steps of the setup. The BLE bridge implements this; screens
/// never see the vendor SDK.
abstract interface class RingSetup {
  /// Asks the OS for Bluetooth access. False when the person declines.
  Future<bool> requestBluetooth();

  /// Emits the rings seen so far, nearest first. Ends when scanning stops.
  Stream<List<FoundRing>> scan();

  Future<void> connect(FoundRing ring);

  /// Copies the history kept on the ring (3 to 7 days) into the app.
  /// Emits progress from 0 to 1.
  Stream<double> importHistory();
}

class FakeRingSetup implements RingSetup {
  FakeRingSetup({
    this.findAfter = const Duration(milliseconds: 1500),
    this.step = const Duration(milliseconds: 250),
    this.rings = const [
      FoundRing(serial: 'A1F3', rssi: -48, battery: 78),
      FoundRing(serial: '7C02', rssi: -78),
    ],
    this.bluetoothGranted = true,
  });

  final Duration findAfter;
  final Duration step;
  final List<FoundRing> rings;
  final bool bluetoothGranted;

  @override
  Future<bool> requestBluetooth() async => bluetoothGranted;

  @override
  Stream<List<FoundRing>> scan() async* {
    await Future<void>.delayed(findAfter);
    yield [...rings]..sort((a, b) => b.rssi.compareTo(a.rssi));
  }

  @override
  Future<void> connect(FoundRing ring) =>
      Future<void>.delayed(const Duration(milliseconds: 600));

  @override
  Stream<double> importHistory() async* {
    for (var i = 1; i <= 10; i++) {
      await Future<void>.delayed(step);
      yield i / 10;
    }
  }
}
