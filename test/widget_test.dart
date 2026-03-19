// Basic Flutter widget test for CareAnzen (ESP32 NOTI)

import 'package:flutter_test/flutter_test.dart';
import 'package:esp32_noti/main.dart';

void main() {
  testWidgets('App should build without crashing', (WidgetTester tester) async {
    // Build app with firebaseReady=false for testing (no real Firebase)
    await tester.pumpWidget(const MyApp(firebaseReady: false));

    // Verify app renders (shows something on screen)
    expect(find.byType(MyApp), findsOneWidget);
  });
}
