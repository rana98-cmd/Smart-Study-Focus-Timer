import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Silent Mode: turns on Android "Do Not Disturb" (alarms only) during a focus
/// session, and puts the phone back the way it was afterwards.
///
/// The Android side is in MainActivity.kt (channel "smart_study/silent_mode").
/// Android asks the user once to allow "Do Not Disturb access" for the app.
class SilentModeService {
  SilentModeService._();
  static final SilentModeService instance = SilentModeService._();

  static const MethodChannel _channel = MethodChannel('smart_study/silent_mode');

  bool _active = false;
  bool get isActive => _active;

  bool get isSupported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<bool> hasAccess() async {
    if (!isSupported) return false;
    try {
      return await _channel.invokeMethod<bool>('hasAccess') ?? false;
    } catch (e) {
      debugPrint('Silent Mode access check failed: $e');
      return false;
    }
  }

  /// Opens the Android screen where the user allows Do Not Disturb access.
  Future<void> openAccessSettings() async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>('openSettings');
    } catch (e) {
      debugPrint('Could not open Do Not Disturb settings: $e');
    }
  }

  /// Returns true if notifications are now muted.
  Future<bool> enable() async {
    if (!isSupported) return false;
    try {
      _active = await _channel.invokeMethod<bool>('enable') ?? false;
    } catch (e) {
      debugPrint('Silent Mode enable failed: $e');
      _active = false;
    }
    return _active;
  }

  /// Restores the user's previous sound setting. Safe to call any time:
  /// Android only changes something if Smart Study turned Silent Mode on.
  Future<void> disable() async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>('disable');
    } catch (e) {
      debugPrint('Silent Mode disable failed: $e');
    }
    _active = false;
  }
}
