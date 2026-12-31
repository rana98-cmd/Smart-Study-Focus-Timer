import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_notification_model.dart';
import '../repositories/notification_repository.dart';
import '../repositories/user_repository.dart';
import '../services/live_updates_service.dart';
import '../services/local_notification_service.dart';
import '../services/notification_service.dart';
import '../utils/app_snackbar.dart';
import '../views/notifications_screen.dart';
import 'user_controller.dart';

/// Business logic for notifications:
/// - live feed from Firestore (works on Android and Chrome)
/// - banner when a teacher posts something new
/// - unread badge count
/// - FCM push setup and saving the device token
class NotificationController extends GetxController {
  final NotificationRepository _repo = NotificationRepository();
  final UserRepository _userRepo = UserRepository();

  final RxList<AppNotificationModel> items = <AppNotificationModel>[].obs;
  final RxInt unreadCount = 0.obs;
  final RxBool isLoading = true.obs;
  final RxnString deviceToken = RxnString();

  StreamSubscription<List<AppNotificationModel>>? _sub;
  final Set<String> _knownIds = <String>{};
  bool _firstLoad = true;
  DateTime _lastSeen = DateTime.fromMillisecondsSinceEpoch(0);

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;
  String get _lastSeenKey => 'notifications_last_seen_${_uid ?? 'guest'}';

  @override
  void onInit() {
    super.onInit();
    _start();
  }

  Future<void> _start() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getInt(_lastSeenKey);
    if (saved != null) _lastSeen = DateTime.fromMillisecondsSinceEpoch(saved);

    _sub = _repo.watchLatest().listen(
          _onData,
          onError: (e) {
            isLoading.value = false;
            debugPrint('Notification feed error: $e');
          },
        );

    await _setupPush();
  }

  void _onData(List<AppNotificationModel> list) {
    final myUid = _uid;

    if (!_firstLoad) {
      // Only items that just appeared, were posted by someone else, and are recent
      final fresh = list
          .where((n) =>
              !_knownIds.contains(n.id) &&
              n.createdBy != myUid &&
              DateTime.now().difference(n.createdAt).inMinutes < 5)
          .toList();
      final local = LocalNotificationService.instance;
      if (local.isReady) {
        // Real phone notification with the alarm tone, the moment it is posted
        for (final n in fresh.take(3)) {
          local.showAlert(tag: n.id, title: n.title, body: n.body);
        }
      }
      // Banner at the top of the app as well, so it is seen even when the
      // phone hides pop-up notifications for the app
      if (fresh.length == 1) {
        AppSnackbar.notify(fresh.first.title, fresh.first.body);
      } else if (fresh.length > 1) {
        AppSnackbar.notify('${fresh.length} new updates', 'Open notifications to see them.');
      }
    }

    _knownIds
      ..clear()
      ..addAll(list.map((n) => n.id));
    _firstLoad = false;

    items.assignAll(list);
    isLoading.value = false;
    _updateUnread();
  }

  bool isUnread(AppNotificationModel n) =>
      n.createdBy != _uid && n.createdAt.isAfter(_lastSeen);

  void _updateUnread() {
    unreadCount.value = items.where(isUnread).length;
  }

  Future<void> markAllRead() async {
    _lastSeen = DateTime.now();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_lastSeenKey, _lastSeen.millisecondsSinceEpoch);
    _updateUnread();
    items.refresh();
  }

  Future<void> _setupPush() async {
    final uid = _uid;
    if (uid == null || !NotificationService.instance.isSupported) return;

    // The profile document must exist before the token can be saved in it
    if (Get.isRegistered<UserController>()) {
      await Get.find<UserController>().ready;
    }

    LocalNotificationService.instance.onTap = () => Get.to(() => const NotificationsScreen());

    final token = await NotificationService.instance.start(
      // The live Firestore feed above already rings for every new update,
      // so a push that arrives while the app is open is not shown twice.
      onForeground: (title, body) {
        if (!LocalNotificationService.instance.isReady) AppSnackbar.notify(title, body);
      },
      onOpened: () => Get.to(() => const NotificationsScreen()),
    );

    // Keep new updates coming while the app is closed or the phone is locked
    await LiveUpdatesService.start();

    deviceToken.value = token;
    if (token != null) {
      try {
        await _userRepo.saveFcmToken(uid, token);
      } catch (e) {
        debugPrint('Could not save FCM token: $e');
      }
    }
  }

  @override
  void onClose() {
    // Logout: stop the background listener
    LiveUpdatesService.stop();
    _sub?.cancel();
    NotificationService.instance.stop();
    super.onClose();
  }
}
