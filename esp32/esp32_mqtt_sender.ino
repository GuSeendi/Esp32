/*
 * ESP32 MQTT Notification Sender
 * ================================
 * ส่งการแจ้งเตือนจาก ESP32 ไปยัง Flutter App ผ่าน MQTT
 * 
 * Libraries ที่ต้องติดตั้ง:
 *   - PubSubClient by Nick O'Leary
 *   - ArduinoJson by Benoit Blanchon
 * 
 * ติดตั้งผ่าน Arduino IDE:
 *   Sketch > Include Library > Manage Libraries > ค้นหาชื่อ library
 */

#include <WiFi.h>
#include <PubSubClient.h>
#include <ArduinoJson.h>

// ===== WiFi Configuration =====
const char* WIFI_SSID = "YOUR_WIFI_SSID";      // ← เปลี่ยนเป็นชื่อ WiFi ของคุณ
const char* WIFI_PASSWORD = "YOUR_WIFI_PASS";   // ← เปลี่ยนเป็นรหัส WiFi ของคุณ

// ===== MQTT Configuration =====
const char* MQTT_BROKER = "broker.hivemq.com";  // HiveMQ Public Broker
const int   MQTT_PORT = 1883;
const char* MQTT_TOPIC = "esp32/notifications"; // Topic ที่ส่ง (ต้องตรงกับ Flutter app)
// หรือส่งไปที่ topic เฉพาะ user: "esp32/notifications/USER_ID"

// ===== Pin Configuration =====
const int BUTTON_PIN = 0;     // ปุ่ม BOOT บน ESP32
const int LED_PIN = 2;        // LED บน ESP32
const int TEMP_SENSOR = 34;   // Analog pin (optional: ต่อ sensor อุณหภูมิ)

// ===== Variables =====
WiFiClient wifiClient;
PubSubClient mqttClient(wifiClient);

unsigned long lastSendTime = 0;
const unsigned long SEND_INTERVAL = 30000;  // ส่งข้อมูลทุก 30 วินาที
int notificationId = 0;
bool lastButtonState = HIGH;

// ===== WiFi Setup =====
void setupWiFi() {
  Serial.println("Connecting to WiFi...");
  WiFi.begin(WIFI_SSID, WIFI_PASSWORD);
  
  int attempts = 0;
  while (WiFi.status() != WL_CONNECTED && attempts < 30) {
    delay(500);
    Serial.print(".");
    attempts++;
  }
  
  if (WiFi.status() == WL_CONNECTED) {
    Serial.println("\n✅ WiFi Connected!");
    Serial.print("   IP: ");
    Serial.println(WiFi.localIP());
    digitalWrite(LED_PIN, HIGH);
  } else {
    Serial.println("\n❌ WiFi Connection Failed!");
  }
}

// ===== MQTT Connect =====
void connectMQTT() {
  while (!mqttClient.connected()) {
    Serial.print("Connecting to MQTT...");
    
    String clientId = "ESP32_" + String(random(0xffff), HEX);
    
    if (mqttClient.connect(clientId.c_str())) {
      Serial.println(" ✅ Connected!");
    } else {
      Serial.print(" ❌ Failed, rc=");
      Serial.print(mqttClient.state());
      Serial.println(" Retrying in 5s...");
      delay(5000);
    }
  }
}

// ===== Send Notification =====
void sendNotification(String title, String message, String type) {
  if (!mqttClient.connected()) {
    connectMQTT();
  }
  
  notificationId++;
  
  // สร้าง JSON
  JsonDocument doc;
  doc["id"] = String(millis()) + "_" + String(notificationId);
  doc["title"] = title;
  doc["message"] = message;
  doc["type"] = type;  // "info", "alert", "warning", "success"
  doc["timestamp"] = getTimestamp();
  
  char jsonBuffer[256];
  serializeJson(doc, jsonBuffer);
  
  // ส่งผ่าน MQTT
  bool success = mqttClient.publish(MQTT_TOPIC, jsonBuffer);
  
  if (success) {
    Serial.println("📤 Sent: " + String(jsonBuffer));
    // กระพริบ LED
    digitalWrite(LED_PIN, LOW);
    delay(100);
    digitalWrite(LED_PIN, HIGH);
  } else {
    Serial.println("❌ Failed to send notification");
  }
}

// ===== Get Timestamp =====
String getTimestamp() {
  unsigned long ms = millis();
  unsigned long seconds = ms / 1000;
  unsigned long minutes = seconds / 60;
  unsigned long hours = minutes / 60;
  
  // Simple timestamp (ในการใช้งานจริงควรใช้ NTP)
  return String(hours) + ":" + 
         String(minutes % 60) + ":" + 
         String(seconds % 60);
}

// ===== Read Temperature (Mock/Real) =====
float readTemperature() {
  // อ่านค่า analog (ถ้าต่อ sensor จริง)
  int rawValue = analogRead(TEMP_SENSOR);
  // แปลงเป็นอุณหภูมิ (ปรับตาม sensor ที่ใช้)
  float temperature = (rawValue / 4095.0) * 100.0;
  return temperature;
}

// ===== Setup =====
void setup() {
  Serial.begin(115200);
  Serial.println("\n============================");
  Serial.println("  ESP32 MQTT Notification");
  Serial.println("============================\n");
  
  // Pin setup
  pinMode(LED_PIN, OUTPUT);
  pinMode(BUTTON_PIN, INPUT_PULLUP);
  
  // Connect
  setupWiFi();
  mqttClient.setServer(MQTT_BROKER, MQTT_PORT);
  connectMQTT();
  
  // ส่ง notification เริ่มต้น
  sendNotification(
    "ESP32 Online",
    "ESP32 เชื่อมต่อเรียบร้อยแล้ว! IP: " + WiFi.localIP().toString(),
    "success"
  );
}

// ===== Loop =====
void loop() {
  // Maintain MQTT connection
  if (!mqttClient.connected()) {
    connectMQTT();
  }
  mqttClient.loop();
  
  // === ตัวอย่าง 1: กดปุ่มส่ง Alert ===
  bool buttonState = digitalRead(BUTTON_PIN);
  if (buttonState == LOW && lastButtonState == HIGH) {
    delay(50);  // debounce
    sendNotification(
      "🔴 Button Pressed!",
      "ปุ่มถูกกดบน ESP32 เมื่อ " + getTimestamp(),
      "alert"
    );
  }
  lastButtonState = buttonState;
  
  // === ตัวอย่าง 2: ส่งข้อมูลอุณหภูมิตามเวลา ===
  if (millis() - lastSendTime >= SEND_INTERVAL) {
    lastSendTime = millis();
    
    float temp = readTemperature();
    
    String type = "info";
    String title = "🌡️ Temperature Update";
    String msg = "อุณหภูมิปัจจุบัน: " + String(temp, 1) + "°C";
    
    // ถ้าอุณหภูมิสูงเกินไป ส่งเป็น warning
    if (temp > 40.0) {
      type = "warning";
      title = "⚠️ High Temperature!";
      msg = "อุณหภูมิสูง: " + String(temp, 1) + "°C - กรุณาตรวจสอบ!";
    }
    
    // ถ้าอุณหภูมิสูงมาก ส่งเป็น alert
    if (temp > 50.0) {
      type = "alert";
      title = "🚨 Critical Temperature!";
      msg = "อุณหภูมิวิกฤต: " + String(temp, 1) + "°C - ต้องดำเนินการทันที!";
    }
    
    sendNotification(title, msg, type);
  }
  
  delay(100);
}
