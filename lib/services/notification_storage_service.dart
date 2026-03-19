import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/notification_model.dart';

class NotificationStorageService {
  static const String _storageKey = 'esp32_notifications';
  static const int _maxStored = 100; // Keep max 100 notifications

  /// Save notifications list to local storage
  static Future<void> saveNotifications(
    List<NotificationModel> notifications,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // Only save the latest _maxStored notifications
      final toSave = notifications.take(_maxStored).toList();
      final jsonList = toSave.map((n) => json.encode(n.toJson())).toList();
      await prefs.setStringList(_storageKey, jsonList);
      debugPrint('💾 Saved ${jsonList.length} notifications to storage');
    } catch (e) {
      debugPrint('Error saving notifications: $e');
    }
  }

  /// Load notifications from local storage
  static Future<List<NotificationModel>> loadNotifications() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = prefs.getStringList(_storageKey);
      if (jsonList == null || jsonList.isEmpty) {
        debugPrint('📂 No stored notifications found');
        return [];
      }

      final notifications = jsonList.map((jsonStr) {
        final map = json.decode(jsonStr) as Map<String, dynamic>;
        return NotificationModel(
          id: map['id'] ?? '',
          title: map['title'] ?? '',
          message: map['message'] ?? '',
          timestamp:
              DateTime.tryParse(map['timestamp'] ?? '') ?? DateTime.now(),
          type: _parseType(map['type']),
          isRead: map['isRead'] ?? false,
        );
      }).toList();

      debugPrint(
        '📂 Loaded ${notifications.length} notifications from storage',
      );
      return notifications;
    } catch (e) {
      debugPrint('Error loading notifications: $e');
      return [];
    }
  }

  /// Clear all stored notifications
  static Future<void> clearNotifications() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_storageKey);
      debugPrint('🗑️ Cleared all stored notifications');
    } catch (e) {
      debugPrint('Error clearing notifications: $e');
    }
  }

  static NotificationType _parseType(String? type) {
    switch (type?.toLowerCase()) {
      case 'alert':
        return NotificationType.alert;
      case 'warning':
        return NotificationType.warning;
      case 'success':
        return NotificationType.success;
      default:
        return NotificationType.info;
    }
  }
}
