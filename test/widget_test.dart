import 'package:flutter_test/flutter_test.dart';

import 'package:awazpay/main.dart';

void main() {
  testWidgets('AwazPay renders Soundbox shell and switches tabs',
      (WidgetTester tester) async {
    await tester.pumpWidget(const AwazPayApp());
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('AwazPay'), findsOneWidget);
    expect(find.text('Test Awaz'), findsOneWidget);
    expect(find.text('Simulate'), findsOneWidget);

    await tester.tap(find.text('Wallets'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('JazzCash'), findsOneWidget);
    expect(find.text('Easypaisa'), findsOneWidget);
    expect(find.text('SadaPay'), findsOneWidget);
    expect(find.text('NayaPay'), findsOneWidget);

    await tester.tap(find.text('Voice'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Urdu Voice & Settings'), findsOneWidget);
  });
}
