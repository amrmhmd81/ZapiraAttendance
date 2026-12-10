import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../../domain/models/class_session.dart';
import '../../domain/models/group_model.dart';
import '../../domain/utils/date_key_utils.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Handled by Firebase SDK and OS notification tray automatically when
  // notification payload is present.
}

class NotificationService {
  NotificationService();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static const String _androidChannelId = 'zapira_attendance_channel';
  static const String _androidChannelName = 'ZapiraAttendance Notifications';
  static const String _androidChannelDesc =
      'Daily attendance voting reminders and squad join requests';

  bool _initialized = false;
  bool _tzInitialized = false;
  AuthorizationStatus _permissionStatus = AuthorizationStatus.notDetermined;

  AuthorizationStatus get permissionStatus => _permissionStatus;
  bool get isAuthorized =>
      _permissionStatus == AuthorizationStatus.authorized ||
      _permissionStatus == AuthorizationStatus.provisional;

  /// Public Web Push VAPID key from Firebase Console -> Cloud Messaging.
  /// Can be overridden via --dart-define=FCM_WEB_VAPID_KEY=...
  static const String _webVapidKey = String.fromEnvironment(
    'FCM_WEB_VAPID_KEY',
    defaultValue:
        'BHGPaMHcYQGM8losOCF7TdfK7l4NHFapSpQOpC-vkYpYk37tYh9BBe8mo7lUJyhkhhEOJQPQKEsnMC1HWW8TXEM',
  );

  Stream<RemoteMessage> get foregroundMessages => FirebaseMessaging.onMessage;

  Future<void> initialize({
    required Future<void> Function(String token) onToken,
    void Function(Map<String, dynamic> data)? onNotificationTap,
  }) async {
    if (_initialized) return;
    _initialized = true;

    try {
      if (!kIsWeb) {
        _ensureTimezoneInitialized();
        const androidInit = AndroidInitializationSettings(
          '@mipmap/ic_launcher',
        );
        const initSettings = InitializationSettings(android: androidInit);
        await _localNotifications.initialize(initSettings);

        const channel = AndroidNotificationChannel(
          _androidChannelId,
          _androidChannelName,
          description: _androidChannelDesc,
          importance: Importance.high,
        );
        await _localNotifications
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.createNotificationChannel(channel);
      }

      final settings = await _messaging.getNotificationSettings();
      _permissionStatus = settings.authorizationStatus;

      if (isAuthorized) {
        await _fetchAndPublishToken(onToken);
      }

      _messaging.onTokenRefresh.listen((token) {
        if (token.isNotEmpty) {
          onToken(token);
        }
      });

      FirebaseMessaging.onMessage.listen((message) {
        _showForegroundNotification(message);
      });

      FirebaseMessaging.onMessageOpenedApp.listen((message) {
        if (onNotificationTap != null && message.data.isNotEmpty) {
          onNotificationTap(message.data);
        }
      });

      final initialMessage = await _messaging.getInitialMessage();
      if (initialMessage != null &&
          onNotificationTap != null &&
          initialMessage.data.isNotEmpty) {
        onNotificationTap(initialMessage.data);
      }
    } catch (e) {
      debugPrint('NotificationService initialize skipped: $e');
    }
  }

  Future<bool> requestPermission({
    required Future<void> Function(String token) onToken,
  }) async {
    try {
      final settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      _permissionStatus = settings.authorizationStatus;
      if (isAuthorized) {
        await _fetchAndPublishToken(onToken);
        return true;
      }
    } catch (e) {
      debugPrint('NotificationService permission error: $e');
    }
    return false;
  }

  static const int _localReminderWindowDays = 14;

  int _groupBaseNotificationId(String groupId) {
    return (groupId.hashCode.abs() % 50000) * 20;
  }

  /// Schedules Android local reminders ONLY for upcoming evenings where the
  /// following day actually has at least one scheduled lecture or section.
  /// Clears any stale reminders for days without classes.
  Future<void> syncGroupClassReminders({
    required GroupModel group,
    required List<ClassSession> sessions,
    required String localeCode,
  }) async {
    if (kIsWeb) return;
    try {
      await cancelGroupReminder(group.id);
      if (!isAuthorized || sessions.isEmpty) return;

      _ensureTimezoneInitialized();
      final baseId = _groupBaseNotificationId(group.id);
      final now = tz.TZDateTime.now(tz.local);

      for (var dayOffset = 0; dayOffset < _localReminderWindowDays; dayOffset++) {
        final notifyDay = DateKeyUtils.dateOnly(
          DateTime(now.year, now.month, now.day).add(Duration(days: dayOffset)),
        );
        final classDay = notifyDay.add(const Duration(days: 1));
        final classCount = sessions
            .where((s) => s.occursOnDate(classDay, group: group))
            .length;
        if (classCount == 0) continue;

        final scheduled = tz.TZDateTime(
          tz.local,
          notifyDay.year,
          notifyDay.month,
          notifyDay.day,
          group.notificationHour.clamp(0, 23),
          group.notificationMinute.clamp(0, 59),
        );
        if (!scheduled.isAfter(now)) continue;

        final title = localeCode == 'en'
            ? 'ZapiraAttendance • ${group.name}'
            : 'حضور الزبيرة • ${group.name}';
        final body = localeCode == 'en'
            ? 'You have $classCount class(es) tomorrow! Tap to confirm if you’re attending.'
            : 'بكرة عندكم $classCount محاضرة/سكشن! ادخل أكد هتحضر ولا لا.';

        await _localNotifications.zonedSchedule(
          baseId + dayOffset,
          title,
          body,
          scheduled,
          const NotificationDetails(
            android: AndroidNotificationDetails(
              _androidChannelId,
              _androidChannelName,
              channelDescription: _androidChannelDesc,
              importance: Importance.high,
              priority: Priority.high,
              icon: '@mipmap/ic_launcher',
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    } catch (e) {
      debugPrint('NotificationService syncGroupClassReminders error: $e');
    }
  }

  Future<void> cancelGroupReminder(String groupId) async {
    if (kIsWeb) return;
    try {
      final baseId = _groupBaseNotificationId(groupId);
      // Cancel legacy single ID + all 14 upcoming day slots
      await _localNotifications.cancel(groupId.hashCode.abs() % 100000);
      for (var i = 0; i < _localReminderWindowDays; i++) {
        await _localNotifications.cancel(baseId + i);
      }
    } catch (e) {
      debugPrint('NotificationService cancelGroupReminder error: $e');
    }
  }

  void _ensureTimezoneInitialized() {
    if (_tzInitialized) return;
    tz_data.initializeTimeZones();
    _tzInitialized = true;
  }

  Future<void> _fetchAndPublishToken(
    Future<void> Function(String token) onToken,
  ) async {
    try {
      final token = kIsWeb
          ? (_webVapidKey.isNotEmpty
              ? await _messaging.getToken(vapidKey: _webVapidKey)
              : null)
          : await _messaging.getToken();
      if (token != null && token.isNotEmpty) {
        await onToken(token);
      }
    } catch (e) {
      debugPrint('NotificationService getToken error: $e');
    }
  }

  Future<void> _showForegroundNotification(RemoteMessage message) async {
    if (kIsWeb) return;
    final notification = message.notification;
    if (notification == null) return;

    await _localNotifications.show(
      notification.hashCode,
      notification.title,
      notification.body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          _androidChannelId,
          _androidChannelName,
          channelDescription: _androidChannelDesc,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
      ),
    );
  }
}
