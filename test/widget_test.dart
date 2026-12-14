import 'package:flutter_test/flutter_test.dart';
import 'package:ping_app/main.dart';
import 'package:ping_app/screens/dashboard_screen.dart';

void main() {
  testWidgets('PingApp smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const PingApp());

    // Verify that the dashboard is loaded by finding the DashboardScreen.
    expect(find.byType(DashboardScreen), findsOneWidget);
  });
}
