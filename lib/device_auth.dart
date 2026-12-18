import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';

/// The device's own unlock: Face ID, Touch ID or fingerprint, falling
/// back to the device passcode. Screens call the two functions below.
abstract class DeviceAuth {
  /// True when the device has a passcode or enrolled biometrics.
  Future<bool> available();

  /// Shows the system prompt. True only when the owner got through.
  Future<bool> authenticate(String reason);
}

/// Replaced by a fake in tests.
@visibleForTesting
DeviceAuth deviceAuth = _LocalAuth();

/// False when the device has nothing to lock with, or cannot say.
Future<bool> deviceAuthAvailable() async {
  try {
    return await deviceAuth.available();
  } catch (_) {
    return false;
  }
}

/// False when the prompt was cancelled, failed, or the platform gave
/// an error. Never throws.
Future<bool> deviceAuthenticate({required String reason}) async {
  try {
    return await deviceAuth.authenticate(reason);
  } catch (_) {
    return false;
  }
}

class _LocalAuth implements DeviceAuth {
  final _auth = LocalAuthentication();

  @override
  Future<bool> available() => _auth.isDeviceSupported();

  @override
  Future<bool> authenticate(String reason) => _auth.authenticate(
        localizedReason: reason,
        // Android has no system wording of its own; iOS does.
        authMessages: const [
          AndroidAuthMessages(
            signInTitle: 'ロックを解除',
            signInHint: '',
            cancelButton: 'キャンセル',
          ),
        ],
      );
}
