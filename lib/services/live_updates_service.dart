import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Starts the Android service that keeps new campus updates coming while the
/// app is closed or the phone is locked (like WhatsApp), with no server needed.
/// The Android side is CampusListenerService.kt.
class LiveUpdatesService {
  LiveUpdatesService._();

  static const MethodChannel _channel = MethodChannel('smart_study/live_updates');

  static bool get isSupported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// After login: keep listening even when the app is closed.
  static Future<void> start() async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<bool>('start');
    } catch (e) {
      debugPrint('Live updates could not start: $e');
    }
  }

  /// On logout: stop listening and remove the "Smart Study is on" notification.
  static Future<void> stop() async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<bool>('stop');
    } catch (e) {
      debugPrint('Live updates could not stop: $e');
    }
  }
}
