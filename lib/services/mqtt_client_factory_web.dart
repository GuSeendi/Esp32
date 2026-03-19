// Web implementation - only imported on web platform
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_browser_client.dart';

MqttClient createMqttClient(String clientId) {
  // Browser client for web platform
  final client = MqttBrowserClient('wss://broker.hivemq.com/mqtt', clientId);
  client.port = 8884;
  return client;
}
