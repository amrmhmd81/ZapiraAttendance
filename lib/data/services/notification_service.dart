import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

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
  AuthorizationStatus _permissionStatus = AuthorizationStatus.notDetermined;

  AuthorizationStatus get permissionStatus => _permissionStatus;
  bool get isAuthorized =>
      _permissionStatus == AuthorizationStatus.authorized ||
      _permissionStatus == AuthorizationStatus.provisional;

  /// Optional Web Push VAPID key configured via --dart-define=FCM_WEB_VAPID_KEY=...
  static const String _webVapidKey = String.fromEnvironment(
    'FCM_WEB_VAPID_KEY',
    defaultValue: '',
  );

  Future<void> initialize({
    required Future<void> Function(String token) onToken,
    void Function(Map<String, dynamic> data)? onNotificationTap,
  }) async {
    if (_initialized) return;
    _initialized = true;

    try {
      if (!kIsWeb) {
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
