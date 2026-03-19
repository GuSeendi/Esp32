import 'dart:typed_data';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../models/notification_model.dart';

class LocalNotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static bool _initialized = false;
  static int _notificationId = 0;

  /// Initialize the notification plugin
  static Future<void> initialize() async {
    if (_initialized) return;

    // Android settings
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    // iOS settings
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    // Request permission on Android 13+
    await requestPermission();

    _initialized = true;
    debugPrint('LocalNotificationService initialized');
  }

  /// Request notification permission (Android 13+)
  static Future<void> requestPermission() async {
    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidPlugin != null) {
      await androidPlugin.requestNotificationsPermission();
    }
  }

  /// Show a push notification with sound and vibration
  static Future<void> showNotification(NotificationModel notification) async {
    if (!_initialized) await initialize();

    // Choose icon and channel based on type
    String channelId;
    String channelName;
    String channelDesc;
    Importance importance;

    switch (notification.type) {
      case NotificationType.alert:
        channelId = 'esp32_alert';
        channelName = 'ESP32 Alerts';
        channelDesc = 'Critical alerts from ESP32';
        importance = Importance.max;
        break;
      case NotificationType.warning:
        channelId = 'esp32_warning';
        channelName = 'ESP32 Warnings';
        channelDesc = 'Warnings from ESP32';
        importance = Importance.high;
        break;
      case NotificationType.success:
        channelId = 'esp32_success';
        channelName = 'ESP32 Success';
        channelDesc = 'Success notifications from ESP32';
        importance = Importance.defaultImportance;
        break;
      default:
        channelId = 'esp32_info';
        channelName = 'ESP32 Info';
        channelDesc = 'Info notifications from ESP32';
        importance = Importance.defaultImportance;
    }

    final androidDetails = AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: channelDesc,
      importance: importance,
      priority: notification.type == NotificationType.alert
          ? Priority.max
          : Priority.high,
      // Sound
      playSound: true,
      // Vibration
      enableVibration: true,
      vibrationPattern: notification.type == NotificationType.alert
          ? Int64List.fromList([0, 500, 200, 500, 200, 500])
          : Int64List.fromList([0, 300, 100, 300]),
      // Visual
      icon: '@mipmap/ic_launcher',
      color: const Color(0xFFE91E63),
      enableLights: true,
      ledColor: const Color(0xFFE91E63),
      ledOnMs: 1000,
      ledOffMs: 500,
      // Auto cancel when tapped
      autoCancel: true,
      // Show timestamp
      when: notification.timestamp.millisecondsSinceEpoch,
      showWhen: true,
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    _notificationId++;
    await _plugin.show(
      _notificationId,
      notification.title,
      notification.message,
      details,
      payload: notification.id,
    );

    debugPrint('📢 Push Notification shown: ${notification.title}');
  }

  /// Handle notification tap
  static void _onNotificationTapped(NotificationResponse response) {
    debugPrint('Notification tapped: ${response.payload}');
    // Could navigate to notification detail screen here
  }

  /// Cancel all notifications
  static Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }
}
