import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const _channel = MethodChannel('jp.voltgen/privacy');

/// Keeps what is on screen out of the app switcher while [on].
///
/// Android: the window is marked secure, which leaves the recents
/// thumbnail blank and also blocks screenshots until turned off again.
/// iOS: a plain cover is put over the app whenever it stops being active;
/// screenshots still work.
///
/// Never throws: without the native side (tests, other platforms) it
/// does nothing.
Future<void> setSecureScreen(bool on) async {
  try {
    await _channel.invokeMethod<void>('setSecure', {'on': on});
  } catch (e) {
    debugPrint('privacy cover not set: $e');
  }
}
