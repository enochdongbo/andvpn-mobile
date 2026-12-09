import 'package:andvpn_mobile/app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('AndVPN shell shows Home branding', (tester) async {
    await tester.pumpWidget(const AndVpnApp());
    // Avoid pumpAndSettle — NavigationBar / Material may schedule frames.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('AndVPN'), findsWidgets);
    expect(find.text('Connect'), findsWidgets);
  });
}
