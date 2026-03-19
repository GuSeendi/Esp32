import 'package:flutter/foundation.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// FCM Service — ลงทะเบียน FCM token + รับ push notification แม้ปิดแอป
class FcmService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  /// Initialize: ขอ permission → ดึง token → เก็บ Firestore
  static Future<void> initialize() async {
    try {
      // 1. ขอ permission (Android 13+ ต้องขอ)
      final settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

      debugPrint('FCM permission: ${settings.authorizationStatus}');

      if (settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional) {
        // 2. ดึง FCM token
        final token = await _messaging.getToken();
        if (token != null) {
          debugPrint('FCM Token: ${token.substring(0, 20)}...');
          await _saveTokenToFirestore(token);
        }

        // 3. Listen token refresh (token อาจเปลี่ยนได้)
        _messaging.onTokenRefresh.listen(_saveTokenToFirestore);

        // 4. Handle foreground messages
        FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

        // 5. Handle background tap (กดที่ notification แล้วเปิดแอป)
        FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageTap);
      }
    } catch (e) {
      debugPrint('FCM init error: $e');
    }
  }

  /// เก็บ FCM token ใน Firestore (server จะดึงไปใช้ส่ง push)
  static Future<void> _saveTokenToFirestore(String token) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      final docId = user?.uid ?? 'anonymous_${token.hashCode}';

      await FirebaseFirestore.instance.collection('fcm_tokens').doc(docId).set({
        'token': token,
        'userId': user?.uid,
        'email': user?.email,
        'updatedAt': FieldValue.serverTimestamp(),
        'platform': 'android',
      }, SetOptions(merge: true));

      debugPrint('FCM token saved to Firestore');
    } catch (e) {
      debugPrint('FCM token save error: $e');
    }
  }

  /// Handle foreground message (แอปเปิดอยู่ — แสดง local notification)
  static void _handleForegroundMessage(RemoteMessage message) {
    debugPrint('FCM foreground: ${message.notification?.title}');
    // Local notification จะถูกแสดงโดย LocalNotificationService
    // ที่ integrate ใน MqttService อยู่แล้ว
  }

  /// Handle message tap (กดที่ notification → เปิดแอป)
  static void _handleMessageTap(RemoteMessage message) {
    debugPrint('FCM tap: ${message.data}');
    // สามารถ navigate ไปหน้า notification ได้ถ้าต้องการ
  }
}
