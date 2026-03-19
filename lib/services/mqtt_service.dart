import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';
import '../models/notification_model.dart';
import 'local_notification_service.dart';
import 'notification_storage_service.dart';

// Conditional import for browser client
import 'mqtt_client_factory.dart' if (dart.library.html) 'mqtt_client_factory_web.dart';

enum AppConnectionState { disconnected, connecting, connected, error }

class MqttService extends ChangeNotifier {
  MqttClient? _client;

  AppConnectionState _connectionState = AppConnectionState.disconnected;
  AppConnectionState get connectionState => _connectionState;

  final List<NotificationModel> _notifications = [];
  List<NotificationModel> get notifications =>
      List.unmodifiable(_notifications);

  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  String _topic = 'esp32/notifications';
  String get topic => _topic;

  final StreamController<NotificationModel> _notificationController =
      StreamController<NotificationModel>.broadcast();
  Stream<NotificationModel> get onNotification =>
      _notificationController.stream;

  Timer? _reconnectTimer;

  Future<void> connect({String? userId}) async {
    if (_connectionState == AppConnectionState.connecting) return;

    _connectionState = AppConnectionState.connecting;
    notifyListeners();

    // Load saved notifications from local storage
    if (_notifications.isEmpty) {
      final saved = await NotificationStorageService.loadNotifications();
      if (saved.isNotEmpty) {
        _notifications.addAll(saved);
        notifyListeners();
      }
    }

    // Set topic with userId if available
    if (userId != null && userId.isNotEmpty) {
      _topic = 'esp32/notifications/$userId';
    }

    final clientId = 'flutter_${DateTime.now().millisecondsSinceEpoch}';

    // Create client based on platform
    _client = createMqttClient(clientId);

    _client!.keepAlivePeriod = 30;
    _client!.autoReconnect = true;
    _client!.onAutoReconnect = _onAutoReconnect;
    _client!.onAutoReconnected = _onAutoReconnected;
    _client!.onDisconnected = _onDisconnected;
    _client!.onConnected = _onConnected;
    _client!.onSubscribed = _onSubscribed;
    _client!.logging(on: false);

    final connMessage = MqttConnectMessage()
        .withClientIdentifier(clientId)
        .startClean()
        .withWillQos(MqttQos.atLeastOnce);
    _client!.connectionMessage = connMessage;

    try {
      await _client!.connect();
    } catch (e) {
      debugPrint('MQTT Connection Error: $e');
      _connectionState = AppConnectionState.error;
      notifyListeners();
      _scheduleReconnect();
      return;
    }

    if (_client!.connectionStatus?.state == MqttConnectionState.connected) {
      _connectionState = AppConnectionState.connected;
      notifyListeners();

      // Subscribe to topic
      _client!.subscribe(_topic, MqttQos.atLeastOnce);

      // Also subscribe to general topic
      _client!.subscribe('esp32/notifications', MqttQos.atLeastOnce);

      // Listen for messages
      _client!.updates?.listen(_onMessage);
    } else {
      _connectionState = AppConnectionState.error;
      notifyListeners();
      _scheduleReconnect();
    }
  }

  void _onMessage(List<MqttReceivedMessage<MqttMessage>> messages) {
    for (final msg in messages) {
      final payload = msg.payload as MqttPublishMessage;
      final text = MqttPublishPayload.bytesToStringAsString(
        payload.payload.message,
      );

      debugPrint('MQTT Message received: $text');

      final notification = NotificationModel.fromJson(text);
      _notifications.insert(0, notification);
      _notificationController.add(notification);
      notifyListeners();

      // Show push notification with sound & vibration
      if (!kIsWeb) {
        LocalNotificationService.showNotification(notification);
      }

      // Save to local storage
      _saveToStorage();
    }
  }

  void _onConnected() {
    debugPrint('MQTT Connected');
    _connectionState = AppConnectionState.connected;
    _reconnectTimer?.cancel();
    notifyListeners();
  }

  void _onDisconnected() {
    debugPrint('MQTT DisDisconnected');
    _connectionState = AppConnectionState.disconnected;
    notifyListeners();
    _scheduleReconnect();
  }

  void _onAutoReconnect() {
    debugPrint('MQTT Auto-reconnecting...');
    _connectionState = AppConnectionState.connecting;
    notifyListeners();
  }

  void _onAutoReconnected() {
    debugPrint('MQTT Auto-reconnected');
    _connectionState = AppConnectionState.connected;
    notifyListeners();
  }

  void _onSubscribed(String topic) {
    debugPrint('MQTT Subscribed to $topic');
  }

  void _scheduleReconnect() {
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 5), () {
      if (_connectionState != AppConnectionState.connected) {
        connect();
      }
    });
  }

  void markAsRead(String id) {
    final index = _notifications.indexWhere((n) => n.id == id);
    if (index != -1) {
      _notifications[index].isRead = true;
      notifyListeners();
      _saveToStorage();
    }
  }

  void markAllAsRead() {
    for (final n in _notifications) {
      n.isRead = true;
    }
    notifyListeners();
    _saveToStorage();
  }

  void removeNotification(String id) {
    _notifications.removeWhere((n) => n.id == id);
    notifyListeners();
    _saveToStorage();
  }

  /// Save current notifications to local storage
  void _saveToStorage() {
    NotificationStorageService.saveNotifications(
      List<NotificationModel>.from(_notifications),
    );
  }

  void clearAll() {
    _notifications.clear();
    notifyListeners();
    NotificationStorageService.clearNotifications();
  }

  void disconnect() {
    _reconnectTimer?.cancel();
    _client?.disconnect();
    _connectionState = AppConnectionState.disconnected;
    notifyListeners();
  }

  @override
  void dispose() {
    _reconnectTimer?.cancel();
    _client?.disconnect();
    _notificationController.close();
    super.dispose();
  }
}
