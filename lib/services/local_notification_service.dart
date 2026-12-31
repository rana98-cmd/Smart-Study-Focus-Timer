import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Color;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Shows a real phone notification the moment a teacher posts something,
/// with the phone's alarm tone, so a student does not miss it.
class LocalNotificationService {
  LocalNotificationService._();
  static final LocalNotificationService instance = LocalNotificationService._();

  static const String channelId = 'campus_alarm';
  static const String channelName = 'Campus alerts';
  static const String _channelDescription = 'New assignments, announcements, exams and class changes';

  // The phone's own alarm tone, played on the alarm volume (rings even on silent)
  static const UriAndroidNotificationSound _alarmTone =
      UriAndroidNotificationSound('content://settings/system/alarm_alert');
  static const Color _brand = Color(0xFF4F46E5);

  static const String nudgeChannelId = 'focus_nudge';
  static const String nudgeChannelName = 'Focus reminders';
  static const String _nudgePayload = 'focus_nudge';
  static const int _nudgeId = 7001;

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  /// What to open when the notification is tapped
  VoidCallback? onTap;

  bool get isSupported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  bool get isReady => _ready;

  Future<void> init() async {
    if (!isSupported || _ready) return;
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@drawable/ic_stat_notify'),
        ),
        onDidReceiveNotificationResponse: (response) {
          // Tapping the focus nudge just brings the timer back
          if (response.payload != _nudgePayload) onTap?.call();
        },
      );
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await android?.createNotificationChannel(
        const AndroidNotificationChannel(
          channelId,
          channelName,
          description: _channelDescription,
          importance: Importance.max,
          playSound: true,
          sound: _alarmTone,
          audioAttributesUsage: AudioAttributesUsage.alarm,
          enableVibration: true,
        ),
      );
      await android?.createNotificationChannel(
        const AndroidNotificationChannel(
          nudgeChannelId,
          nudgeChannelName,
          description: 'Calls you back when you leave the app during a focus session',
          importance: Importance.high,
        ),
      );
      await android?.requestNotificationsPermission();
      _ready = true;
    } catch (e) {
      debugPrint('Local notifications setup failed: $e');
    }
  }

  /// Shown the moment the student leaves the app during a focus session.
  Future<void> showFocusNudge({required String title, required String body}) async {
    if (!_ready) return;
    try {
      await _plugin.show(
        id: _nudgeId,
        title: title,
        body: body,
        payload: _nudgePayload,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            nudgeChannelId,
            nudgeChannelName,
            channelDescription: 'Calls you back when you leave the app during a focus session',
            importance: Importance.high,
            priority: Priority.high,
            color: _brand,
            timeoutAfter: 60000,
            styleInformation: BigTextStyleInformation(body),
          ),
        ),
      );
    } catch (e) {
      debugPrint('Could not show focus nudge: $e');
    }
  }

  /// [tag] is the Firestore id of the notification: the push from the server
  /// uses the same tag, so Android shows it once, not twice.
  Future<void> showAlert({required String tag, required String title, required String body}) async {
    if (!_ready) return;
    try {
      await _plugin.show(
        id: 0,
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelName,
            channelDescription: _channelDescription,
            importance: Importance.max,
            priority: Priority.max,
            playSound: true,
            sound: _alarmTone,
            audioAttributesUsage: AudioAttributesUsage.alarm,
            category: AndroidNotificationCategory.alarm,
            color: _brand,
            tag: tag,
            onlyAlertOnce: true,
            styleInformation: BigTextStyleInformation(body),
          ),
        ),
      );
    } catch (e) {
      debugPrint('Could not show notification: $e');
    }
  }
}
