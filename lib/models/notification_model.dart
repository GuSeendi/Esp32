import 'dart:convert';

enum NotificationType { alert, info, warning, success }

class NotificationModel {
  final String id;
  final String title;
  final String message;
  final DateTime timestamp;
  final NotificationType type;
  bool isRead;

  NotificationModel({
    required this.id,
    required this.title,
    required this.message,
    required this.timestamp,
    this.type = NotificationType.info,
    this.isRead = false,
  });

  factory NotificationModel.fromJson(String jsonStr) {
    try {
      final map = json.decode(jsonStr) as Map<String, dynamic>;
      return NotificationModel(
        id: map['id'] ?? DateTime.now().millisecondsSinceEpoch.toString(),
        title: map['title'] ?? 'ESP32 Notification',
        message: map['message'] ?? '',
        timestamp: map['timestamp'] != null
            ? DateTime.tryParse(map['timestamp']) ?? DateTime.now()
            : DateTime.now(),
        type: _parseType(map['type']),
        isRead: false,
      );
    } catch (_) {
      // If not valid JSON, treat the whole string as a message
      return NotificationModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: 'ESP32 Notification',
        message: jsonStr,
        timestamp: DateTime.now(),
        type: NotificationType.info,
        isRead: false,
      );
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

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'message': message,
        'timestamp': timestamp.toIso8601String(),
        'type': type.name,
        'isRead': isRead,
      };
}
