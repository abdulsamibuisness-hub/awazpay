import '../models/payment_models.dart';

class _WalletMatch {
  const _WalletMatch(this.id, this.name, this.urduName);

  final String id;
  final String name;
  final String urduName;
}

/// Dart mirror of the Android native `PaymentParser.kt`.
/// Used for unit testing, cross-platform parsing, and the in-app SMS tester.
class PaymentParser {
  static const Map<String, _WalletMatch> _packageMap = {
    'com.techlogix.mobilinkcustomer':
        _WalletMatch('jazzcash', 'JazzCash', 'جاز کیش'),
    'com.jazzcash.merchant':
        _WalletMatch('jazzcash', 'JazzCash Business', 'جاز کیش'),
    'pk.com.telenor.phoenix':
        _WalletMatch('easypaisa', 'Easypaisa', 'ایزی پیسہ'),
    'pk.com.telenor.easypaisamerchant':
        _WalletMatch('easypaisa', 'Easypaisa Merchant', 'ایزی پیسہ'),
    'com.sadapay.app': _WalletMatch('sadapay', 'SadaPay', 'سادہ پے'),
    'com.nayapay.app': _WalletMatch('nayapay', 'NayaPay', 'نیا پے'),
    'com.ofss.digx.mobile.android.meezan':
        _WalletMatch('bank', 'Meezan Bank', 'میزان بینک'),
    'com.hbl.hblmobilebanking': _WalletMatch('bank', 'HBL', 'ایچ بی ایل'),
    'app.com.brd': _WalletMatch('bank', 'UBL Digital', 'یو بی ایل'),
    'com.base.bankalfalah':
        _WalletMatch('bank', 'Bank Alfalah', 'بینک الفلاح'),
    'com.mcb.live': _WalletMatch('bank', 'MCB Live', 'ایم سی بی'),
    'com.alliedbank.myabl':
        _WalletMatch('bank', 'Allied Bank', 'الائیڈ بینک'),
  };

  static const List<(List<String>, _WalletMatch)> _keywordWallets = [
    (['jazzcash', 'jazz cash', 'jazz-cash', '8558'],
        _WalletMatch('jazzcash', 'JazzCash', 'جاز کیش')),
    (['easypaisa', 'easy paisa', 'easy-paisa', '3737'],
        _WalletMatch('easypaisa', 'Easypaisa', 'ایزی پیسہ')),
    (['sadapay', 'sada pay'], _WalletMatch('sadapay', 'SadaPay', 'سادہ پے')),
    (['nayapay', 'naya pay'], _WalletMatch('nayapay', 'NayaPay', 'نیا پے')),
    (['raast'], _WalletMatch('raast', 'Raast', 'راست')),
    (['meezan'], _WalletMatch('bank', 'Meezan Bank', 'میزان بینک')),
    (['konnect'], _WalletMatch('bank', 'HBL Konnect', 'ایچ بی ایل کونیکٹ')),
    (['hbl'], _WalletMatch('bank', 'HBL', 'ایچ بی ایل')),
    (['ubl'], _WalletMatch('bank', 'UBL', 'یو بی ایل')),
    (['alfalah'], _WalletMatch('bank', 'Bank Alfalah', 'بینک الفلاح')),
    (['al habib', 'bank al habib'],
        _WalletMatch('bank', 'Bank AL Habib', 'بینک الحبیب')),
    (['mcb'], _WalletMatch('bank', 'MCB', 'ایم سی بی')),
    (['myabl', 'allied bank', 'abl'],
        _WalletMatch('bank', 'Allied Bank', 'الائیڈ بینک')),
    (['faysal'], _WalletMatch('bank', 'Faysal Bank', 'فیصل بینک')),
    (['askari'], _WalletMatch('bank', 'Askari Bank', 'عسکری بینک')),
    (['zindigi'], _WalletMatch('bank', 'Zindigi', 'زندگی')),
    (['upaisa', 'u paisa'], _WalletMatch('bank', 'UPaisa', 'یو پیسہ')),
  ];

  static const List<String> _blockedKeywords = [
    'otp',
    'one time password',
    'one-time password',
    'verification code',
    'verify code',
    'security code',
    'do not share',
    'never share',
    'login alert',
    'logged in',
    'mpin',
    'passcode',
    'pin code',
    'password reset',
    'discount',
    'cashback offer',
    'win rs',
    'loan offer',
    'pre-approved',
    'subscribe',
    'bundle activated',
    'package activated',
    'payment failed',
    'transaction failed',
    'declined',
    'unsuccessful',
    'insufficient balance',
    'failed to',
  ];

  static const List<String> _debitKeywords = [
    'you sent',
    'you have sent',
    'you paid',
    'debited',
    'deducted',
    'withdrawn',
    'withdrawal',
    'purchase of',
    'spent',
    'charged',
    'transfer to',
    'bill payment successful',
    'easy load sent',
    'easyload sent',
    'mobile load',
    'bundle subscribed',
  ];

  static const List<String> _creditKeywords = [
    'received',
    'credited',
    'deposited',
    'has sent you',
    'sent you',
    'you got',
    'incoming',
    'money in',
    'payment in',
    'funds received',
    'raast payment',
    'amount added',
    'wasool',
    'transfer from',
    'credited to your',
    'credited with',
    'deposited into',
  ];

  static final RegExp _amountNearCredit = RegExp(
    r'(?:received|credited|deposited|sent\s+you|you\s+got|added|wasool|amount\s+of|payment\s+of|transfer\s+of)[^0-9]{0,22}(?:rs\.?|pkr|rupees|rp\.?)\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)',
    caseSensitive: false,
  );

  static final RegExp _amountBeforeCredit = RegExp(
    r'(?:rs\.?|pkr|rupees|rp\.?)\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)[^0-9]{0,28}(?:received|credited|deposited|added|wasool|has\s+been\s+credited)',
    caseSensitive: false,
  );

  static final List<RegExp> _genericAmounts = [
    RegExp(
      r'(?:rs\.?|pkr|rupees)\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)',
      caseSensitive: false,
    ),
    RegExp(
      r'([0-9][0-9,]*(?:\.[0-9]{1,2})?)\s*(?:rs\.?|pkr|rupees|/-)',
      caseSensitive: false,
    ),
  ];

  static final List<RegExp> _senderPatterns = [
    RegExp(
      r"(?:from|by)\s+([A-Za-z][A-Za-z0-9 .'\-]{1,36}?)(?=\s+(?:in|on|at|via|ref|tid|trx|txn|dated|with|into|to|your|new|bal|balance|account|a/c|ending|id|for|has|through|using|raast|iban)|[.,;\n\r]|$)",
      caseSensitive: false,
    ),
    RegExp(
      r"(?:^|[.;\n\r]\s*)([A-Za-z][A-Za-z '\-]{1,32}?)\s+(?:has\s+)?sent\s+you",
      caseSensitive: false,
    ),
  ];

  static PaymentTransaction? parseMessage({
    required String title,
    required String body,
    String packageName = '',
    String source = 'sms',
    SoundboxSettings settings = const SoundboxSettings(),
  }) {
    final combined = '$title. $body'.trim();
    if (combined.isEmpty) return null;
    final lower = combined.toLowerCase();

    final wallet = _identifyWallet(packageName, combined, settings);
    if (wallet == null) return null;
    if (!settings.enabledWallets.contains(wallet.id)) return null;

    if (_blockedKeywords.any(lower.contains)) return null;
    if (!_creditKeywords.any(lower.contains)) return null;

    final hasDebit = _debitKeywords.any(lower.contains);
    if (hasDebit &&
        !lower.contains('received') &&
        !lower.contains('credited') &&
        !lower.contains('sent you')) {
      return null;
    }

    final amount = extractAmount(combined);
    if (amount == null || amount <= 0 || amount < settings.minAmount) {
      return null;
    }

    final sender =
        extractSender(body, wallet.name) ?? extractSender(combined, wallet.name);
    final announcement = buildUrduAnnouncement(
      walletNameUrdu: wallet.urduName,
      amount: amount,
      sender: settings.announceSender ? sender : null,
    );

    return PaymentTransaction(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      walletId: wallet.id,
      walletName: wallet.name,
      walletNameUrdu: wallet.urduName,
      amount: amount,
      currency: 'PKR',
      sender: sender,
      source: source,
      rawTitle: title,
      rawText: body,
      packageName: packageName,
      urduAnnouncement: announcement,
      timestamp: DateTime.now(),
    );
  }

  static _WalletMatch? _identifyWallet(
    String packageName,
    String text,
    SoundboxSettings settings,
  ) {
    final pkgLower = packageName.toLowerCase();
    final textLower = text.toLowerCase();

    if (_packageMap.containsKey(pkgLower)) return _packageMap[pkgLower];

    if (pkgLower.isNotEmpty &&
        settings.customPackages.any((p) => p.toLowerCase() == pkgLower)) {
      final label = pkgLower.split('.').last;
      final pretty = label.isEmpty
          ? 'Custom'
          : label[0].toUpperCase() + label.substring(1);
      return _WalletMatch('custom', pretty, pretty);
    }

    for (final kw in settings.customKeywords) {
      if (kw.trim().isNotEmpty && textLower.contains(kw.toLowerCase())) {
        return _WalletMatch('custom', kw, kw);
      }
    }

    for (final entry in _keywordWallets) {
      for (final kw in entry.$1) {
        if (kw.length <= 4) {
          final reg = RegExp('\\b${RegExp.escape(kw)}\\b', caseSensitive: false);
          if (reg.hasMatch(textLower)) return entry.$2;
        } else if (textLower.contains(kw)) {
          return entry.$2;
        }
      }
    }

    if (textLower.contains('a/c') ||
        textLower.contains('account') ||
        textLower.contains('iban')) {
      return const _WalletMatch('bank', 'Bank Alert', 'بینک');
    }
    return null;
  }

  static double? extractAmount(String text) {
    final near = _amountNearCredit.firstMatch(text);
    if (near != null) {
      final v = _parseNum(near.group(1));
      if (v != null && v > 0) return v;
    }
    final before = _amountBeforeCredit.firstMatch(text);
    if (before != null) {
      final v = _parseNum(before.group(1));
      if (v != null && v > 0) return v;
    }
    for (final reg in _genericAmounts) {
      final m = reg.firstMatch(text);
      if (m != null) {
        final v = _parseNum(m.group(1));
        if (v != null && v > 0) return v;
      }
    }
    return null;
  }

  static double? _parseNum(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    return double.tryParse(raw.replaceAll(',', ''));
  }

  static String? extractSender(String text, String walletName) {
    const noise = {
      'jazzcash', 'easypaisa', 'sadapay', 'nayapay', 'raast', 'you',
      'your', 'account', 'bank', 'the', 'a', 'pkr', 'rs', 'transfer',
      'payment', 'money', 'alert', 'mobile', 'wallet', 'app',
    };
    for (final reg in _senderPatterns) {
      final match = reg.firstMatch(text);
      if (match == null) continue;
      final candidate = (match.group(1) ?? '')
          .trim()
          .replaceAll(RegExp(r'\s+'), ' ')
          .replaceAll(RegExp(r'[.,:;\-]+$'), '');
      final lower = candidate.toLowerCase();
      if (candidate.length >= 2 &&
          lower != walletName.toLowerCase() &&
          !noise.contains(lower)) {
        return candidate;
      }
    }
    return null;
  }

  static String buildUrduAnnouncement({
    required String walletNameUrdu,
    required double amount,
    String? sender,
  }) {
    final whole = amount.floor();
    final paisa = ((amount - whole) * 100).round();
    final amountPart =
        paisa > 0 ? '$whole روپے $paisa پیسے' : '$whole روپے';
    if (sender != null && sender.trim().isNotEmpty) {
      return '$walletNameUrdu پر ${sender.trim()} سے $amountPart وصول ہوئے';
    }
    return '$walletNameUrdu سے $amountPart وصول ہوئے';
  }

  static String buildRomanAnnouncement({
    required String walletName,
    required double amount,
    String? sender,
  }) {
    final whole = amount.floor();
    final paisa = ((amount - whole) * 100).round();
    final amountPart =
        paisa > 0 ? '$whole rupees $paisa paisa' : '$whole rupees';
    if (sender != null && sender.trim().isNotEmpty) {
      return '$walletName par ${sender.trim()} se $amountPart wasool hue';
    }
    return '$walletName se $amountPart wasool hue';
  }
}
