import 'package:andvpn_mobile/app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('AndVPN shell shows Home branding', (tester) async {
    await tester.pumpWidget(const AndVpnApp());
    await tester.pumpAndSettle();
    expect(find.textContaining('AndVPN'), findsWidgets);
    expect(find.text('Home'), findsOneWidget);
  });
}
