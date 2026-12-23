import 'package:flutter_test/flutter_test.dart';

import 'package:awazpay/models/payment_models.dart';
import 'package:awazpay/services/payment_parser.dart';

void main() {
  group('PaymentParser Pakistani e-wallets & banks', () {
    test('parses JazzCash incoming payment with sender and ignores balance', () {
      final tx = PaymentParser.parseMessage(
        title: 'JazzCash',
        body:
            'You have received Rs. 1,500 from Ali Raza in your JazzCash account. New balance Rs. 14,200.',
        packageName: 'com.techlogix.mobilinkcustomer',
        source: 'notification',
      );
      expect(tx, isNotNull);
      expect(tx!.walletId, 'jazzcash');
      expect(tx.amount, 1500.0);
      expect(tx.sender, 'Ali Raza');
      expect(tx.urduAnnouncement, 'جاز کیش پر Ali Raza سے 1500 روپے وصول ہوئے');
    });

    test('parses Easypaisa SMS with paisa decimals', () {
      final tx = PaymentParser.parseMessage(
        title: '3737',
        body:
            'PKR 2,350.50 received from Muhammad Usman via Easypaisa. TID: 9918273.',
        source: 'sms',
      );
      expect(tx, isNotNull);
      expect(tx!.walletId, 'easypaisa');
      expect(tx.amount, 2350.50);
      expect(tx.sender, 'Muhammad Usman');
      expect(tx.urduAnnouncement, contains('2350 روپے 50 پیسے'));
    });

    test('parses SadaPay notification', () {
      final tx = PaymentParser.parseMessage(
        title: 'SadaPay',
        body: 'Sara Khan sent you Rs. 750 on SadaPay.',
        packageName: 'com.sadapay.app',
        source: 'notification',
      );
      expect(tx, isNotNull);
      expect(tx!.walletId, 'sadapay');
      expect(tx.amount, 750);
      expect(tx.sender, 'Sara Khan');
      expect(tx.urduAnnouncement, 'سادہ پے پر Sara Khan سے 750 روپے وصول ہوئے');
    });

    test('parses NayaPay & Raast payment', () {
      final tx = PaymentParser.parseMessage(
        title: 'NayaPay',
        body: 'Incoming Raast transfer: PKR 5,000 received from Bilal Ahmed.',
        packageName: 'com.nayapay.app',
        source: 'notification',
      );
      expect(tx, isNotNull);
      expect(tx!.walletId, 'nayapay');
      expect(tx.amount, 5000);
      expect(tx.sender, 'Bilal Ahmed');
    });

    test('parses Meezan Bank SMS alert', () {
      final tx = PaymentParser.parseMessage(
        title: 'MEEZANBANK',
        body:
            'Your A/C ending 4421 has been credited with PKR 12,000.00 from Hamza Tariq on 22-Dec.',
        source: 'sms',
      );
      expect(tx, isNotNull);
      expect(tx!.walletId, 'bank');
      expect(tx.walletName, 'Meezan Bank');
      expect(tx.amount, 12000);
      expect(tx.sender, 'Hamza Tariq');
    });

    test('blocks OTP verification messages', () {
      final tx = PaymentParser.parseMessage(
        title: '8558',
        body:
            'Your JazzCash OTP verification code is 493821. Do not share Rs. 0.',
        source: 'sms',
      );
      expect(tx, isNull);
    });

    test('blocks outgoing debit notifications', () {
      final tx = PaymentParser.parseMessage(
        title: 'Easypaisa',
        body: 'You sent Rs. 3,000 to Ahmed Ali from your Easypaisa account.',
        packageName: 'pk.com.telenor.phoenix',
        source: 'notification',
      );
      expect(tx, isNull);
    });

    test('respects minAmount and announceSender settings', () {
      const settings = SoundboxSettings(minAmount: 100, announceSender: false);
      final tiny = PaymentParser.parseMessage(
        title: 'JazzCash',
        body: 'You have received Rs. 50 from Test User.',
        packageName: 'com.techlogix.mobilinkcustomer',
        settings: settings,
      );
      expect(tiny, isNull);

      final big = PaymentParser.parseMessage(
        title: 'JazzCash',
        body: 'You have received Rs. 500 from Test User.',
        packageName: 'com.techlogix.mobilinkcustomer',
        settings: settings,
      );
      expect(big, isNotNull);
      expect(big!.urduAnnouncement, 'جاز کیش سے 500 روپے وصول ہوئے');
    });
  });

  group('formatPkr', () {
    test('formats whole and decimal PKR amounts with commas', () {
      expect(formatPkr(1500), 'Rs. 1,500');
      expect(formatPkr(125000.5), 'Rs. 125,000.50');
    });
  });
}
