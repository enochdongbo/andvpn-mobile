import 'package:andvpn_mobile/app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('AndVPN shell shows Home branding', (tester) async {
    await tester.pumpWidget(const AndVpnApp());
    expect(find.text('AndVPN'), findsWidgets);
  });
}
