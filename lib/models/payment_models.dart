import 'package:material_ui/material_ui.dart';

class WalletPreset {
  const WalletPreset({
    required this.id,
    required this.name,
    required this.urduName,
    required this.subtitle,
    required this.color,
    required this.badgeText,
    required this.packages,
  });

  final String id;
  final String name;
  final String urduName;
  final String subtitle;
  final Color color;
  final String badgeText;
  final List<String> packages;

  static const List<WalletPreset> all = [
    WalletPreset(
      id: 'jazzcash',
      name: 'JazzCash',
      urduName: 'جاز کیش',
      subtitle: 'App notifications & 8558 SMS',
      color: Color(0xFFE11D48),
      badgeText: 'JC',
      packages: ['com.techlogix.mobilinkcustomer', 'com.jazzcash.merchant'],
    ),
    WalletPreset(
      id: 'easypaisa',
      name: 'Easypaisa',
      urduName: 'ایزی پیسہ',
      subtitle: 'App notifications & 3737 SMS',
      color: Color(0xFF00A859),
      badgeText: 'EP',
      packages: ['pk.com.telenor.phoenix', 'pk.com.telenor.easypaisamerchant'],
    ),
    WalletPreset(
      id: 'sadapay',
      name: 'SadaPay',
      urduName: 'سادہ پے',
      subtitle: 'Instant wallet & card alerts',
      color: Color(0xFFFF6B57),
      badgeText: 'SP',
      packages: ['com.sadapay.app'],
    ),
    WalletPreset(
      id: 'nayapay',
      name: 'NayaPay',
      urduName: 'نیا پے',
      subtitle: 'Wallet transfers & Raast ID',
      color: Color(0xFFFF5A1F),
      badgeText: 'NP',
      packages: ['com.nayapay.app'],
    ),
    WalletPreset(
      id: 'raast',
      name: 'Raast',
      urduName: 'راست',
      subtitle: 'Instant SBP Raast payments',
      color: Color(0xFF0F766E),
      badgeText: 'RT',
      packages: [],
    ),
    WalletPreset(
      id: 'bank',
      name: 'Bank Apps',
      urduName: 'بینک',
      subtitle: 'Meezan, HBL, UBL, Alfalah, MCB, ABL, Faysal & more',
      color: Color(0xFF2563EB),
      badgeText: 'BK',
      packages: [
        'com.ofss.digx.mobile.android.meezan',
        'com.hbl.hblmobilebanking',
        'app.com.brd',
        'com.base.bankalfalah',
        'com.mcb.live',
        'com.alliedbank.myabl',
        'com.faysalbank.digibank',
        'com.askaribank.digital',
        'com.jsbl.zindigi',
        'com.ufone.upaisa',
      ],
    ),
  ];

  static WalletPreset byId(String id) {
    final normalized = id.toLowerCase();
    for (final preset in all) {
      if (preset.id == normalized) return preset;
    }
    return const WalletPreset(
      id: 'custom',
      name: 'Custom Wallet',
      urduName: 'والیٹ',
      subtitle: 'User-added package or keyword',
      color: Color(0xFF7C3AED),
      badgeText: 'PK',
      packages: [],
    );
  }
}

class PaymentTransaction {
  const PaymentTransaction({
    required this.id,
    required this.walletId,
    required this.walletName,
    required this.walletNameUrdu,
    required this.amount,
    required this.currency,
    required this.source,
    required this.rawTitle,
    required this.rawText,
    required this.packageName,
    required this.urduAnnouncement,
    required this.timestamp,
    this.sender,
  });

  final String id;
  final String walletId;
  final String walletName;
  final String walletNameUrdu;
  final double amount;
  final String currency;
  final String? sender;
  final String source;
  final String rawTitle;
  final String rawText;
  final String packageName;
  final String urduAnnouncement;
  final DateTime timestamp;

  factory PaymentTransaction.fromMap(Map<dynamic, dynamic> map) {
    final rawSender = (map['sender'] ?? '').toString().trim();
    final ts = map['timestampMs'];
    final millis = ts is num
        ? ts.toInt()
        : DateTime.now().millisecondsSinceEpoch;
    return PaymentTransaction(
      id: (map['id'] ?? '').toString(),
      walletId: (map['walletId'] ?? 'custom').toString(),
      walletName: (map['walletName'] ?? 'Wallet').toString(),
      walletNameUrdu: (map['walletNameUrdu'] ?? 'والیٹ').toString(),
      amount: (map['amount'] is num)
          ? (map['amount'] as num).toDouble()
          : double.tryParse(map['amount']?.toString() ?? '') ?? 0,
      currency: (map['currency'] ?? 'PKR').toString(),
      sender: rawSender.isEmpty ? null : rawSender,
      source: (map['source'] ?? 'notification').toString(),
      rawTitle: (map['rawTitle'] ?? '').toString(),
      rawText: (map['rawText'] ?? '').toString(),
      packageName: (map['packageName'] ?? '').toString(),
      urduAnnouncement: (map['urduAnnouncement'] ?? '').toString(),
      timestamp: DateTime.fromMillisecondsSinceEpoch(millis),
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'walletId': walletId,
        'walletName': walletName,
        'walletNameUrdu': walletNameUrdu,
        'amount': amount,
        'currency': currency,
        'sender': sender ?? '',
        'source': source,
        'rawTitle': rawTitle,
        'rawText': rawText,
        'packageName': packageName,
        'urduAnnouncement': urduAnnouncement,
        'timestampMs': timestamp.millisecondsSinceEpoch,
      };
}

class SoundboxSettings {
  const SoundboxSettings({
    this.masterEnabled = true,
    this.smsEnabled = true,
    this.enabledWallets = const {
      'jazzcash',
      'easypaisa',
      'sadapay',
      'nayapay',
      'raast',
      'bank',
      'custom',
    },
    this.customPackages = const [],
    this.customKeywords = const [],
    this.speechRate = 1.12,
    this.chimeEnabled = true,
    this.announceSender = true,
    this.boostVolume = true,
    this.extraLoudBoost = true,
    this.targetVolumePercent = 100,
    this.repeatCount = 1,
    this.minAmount = 0,
    this.duplicateCooldownSeconds = 20,
    this.quietHoursEnabled = false,
    this.quietStartHour = 23,
    this.quietEndHour = 7,
    this.settingsVersion = 2,
  });

  final bool masterEnabled;
  final bool smsEnabled;
  final Set<String> enabledWallets;
  final List<String> customPackages;
  final List<String> customKeywords;
  final double speechRate;
  final bool chimeEnabled;
  final bool announceSender;
  final bool boostVolume;
  final bool extraLoudBoost;
  final int targetVolumePercent;
  final int repeatCount;
  final double minAmount;
  final int duplicateCooldownSeconds;
  final bool quietHoursEnabled;
  final int quietStartHour;
  final int quietEndHour;
  final int settingsVersion;

  SoundboxSettings copyWith({
    bool? masterEnabled,
    bool? smsEnabled,
    Set<String>? enabledWallets,
    List<String>? customPackages,
    List<String>? customKeywords,
    double? speechRate,
    bool? chimeEnabled,
    bool? announceSender,
    bool? boostVolume,
    bool? extraLoudBoost,
    int? targetVolumePercent,
    int? repeatCount,
    double? minAmount,
    int? duplicateCooldownSeconds,
    bool? quietHoursEnabled,
    int? quietStartHour,
    int? quietEndHour,
    int? settingsVersion,
  }) {
    return SoundboxSettings(
      masterEnabled: masterEnabled ?? this.masterEnabled,
      smsEnabled: smsEnabled ?? this.smsEnabled,
      enabledWallets: enabledWallets ?? this.enabledWallets,
      customPackages: customPackages ?? this.customPackages,
      customKeywords: customKeywords ?? this.customKeywords,
      speechRate: speechRate ?? this.speechRate,
      chimeEnabled: chimeEnabled ?? this.chimeEnabled,
      announceSender: announceSender ?? this.announceSender,
      boostVolume: boostVolume ?? this.boostVolume,
      extraLoudBoost: extraLoudBoost ?? this.extraLoudBoost,
      targetVolumePercent: targetVolumePercent ?? this.targetVolumePercent,
      repeatCount: repeatCount ?? this.repeatCount,
      minAmount: minAmount ?? this.minAmount,
      duplicateCooldownSeconds:
          duplicateCooldownSeconds ?? this.duplicateCooldownSeconds,
      quietHoursEnabled: quietHoursEnabled ?? this.quietHoursEnabled,
      quietStartHour: quietStartHour ?? this.quietStartHour,
      quietEndHour: quietEndHour ?? this.quietEndHour,
      settingsVersion: settingsVersion ?? this.settingsVersion,
    );
  }

  factory SoundboxSettings.fromMap(Map<dynamic, dynamic> map) {
    final defaults = const SoundboxSettings();
    final walletsRaw = map['enabledWallets'];
    final wallets = walletsRaw is List
        ? walletsRaw.map((e) => e.toString().toLowerCase()).toSet()
        : defaults.enabledWallets;

    return SoundboxSettings(
      masterEnabled: map['masterEnabled'] as bool? ?? defaults.masterEnabled,
      smsEnabled: map['smsEnabled'] as bool? ?? defaults.smsEnabled,
      enabledWallets: wallets,
      customPackages: (map['customPackages'] as List?)
              ?.map((e) => e.toString())
              .where((e) => e.trim().isNotEmpty)
              .toList() ??
          defaults.customPackages,
      customKeywords: (map['customKeywords'] as List?)
              ?.map((e) => e.toString())
              .where((e) => e.trim().isNotEmpty)
              .toList() ??
          defaults.customKeywords,
      speechRate: (map['speechRate'] as num?)?.toDouble() ?? defaults.speechRate,
      chimeEnabled: map['chimeEnabled'] as bool? ?? defaults.chimeEnabled,
      announceSender: map['announceSender'] as bool? ?? defaults.announceSender,
      boostVolume: map['boostVolume'] as bool? ?? defaults.boostVolume,
      extraLoudBoost:
          map['extraLoudBoost'] as bool? ?? defaults.extraLoudBoost,
      targetVolumePercent:
          (map['targetVolumePercent'] as num?)?.toInt() ??
              defaults.targetVolumePercent,
      repeatCount:
          (map['repeatCount'] as num?)?.toInt() ?? defaults.repeatCount,
      minAmount: (map['minAmount'] as num?)?.toDouble() ?? defaults.minAmount,
      duplicateCooldownSeconds:
          (map['duplicateCooldownSeconds'] as num?)?.toInt() ??
              defaults.duplicateCooldownSeconds,
      quietHoursEnabled:
          map['quietHoursEnabled'] as bool? ?? defaults.quietHoursEnabled,
      quietStartHour:
          (map['quietStartHour'] as num?)?.toInt() ?? defaults.quietStartHour,
      quietEndHour:
          (map['quietEndHour'] as num?)?.toInt() ?? defaults.quietEndHour,
      settingsVersion: (map['settingsVersion'] as num?)?.toInt() ?? 2,
    );
  }

  Map<String, dynamic> toMap() => {
        'masterEnabled': masterEnabled,
        'smsEnabled': smsEnabled,
        'enabledWallets': enabledWallets.toList(),
        'customPackages': customPackages,
        'customKeywords': customKeywords,
        'speechRate': speechRate,
        'chimeEnabled': chimeEnabled,
        'announceSender': announceSender,
        'boostVolume': boostVolume,
        'extraLoudBoost': extraLoudBoost,
        'targetVolumePercent': targetVolumePercent,
        'repeatCount': repeatCount,
        'minAmount': minAmount,
        'duplicateCooldownSeconds': duplicateCooldownSeconds,
        'quietHoursEnabled': quietHoursEnabled,
        'quietStartHour': quietStartHour,
        'quietEndHour': quietEndHour,
        'settingsVersion': settingsVersion,
      };
}

class DiagnosticsSnapshot {
  const DiagnosticsSnapshot({
    this.foregroundRunning = false,
    this.listenerConnectedAt = 'Never',
    this.lastSpeechAt = 'None yet',
    this.ttsState = 'Unknown',
    this.logs = const [],
  });

  final bool foregroundRunning;
  final String listenerConnectedAt;
  final String lastSpeechAt;
  final String ttsState;
  final List<String> logs;

  factory DiagnosticsSnapshot.fromMap(Map<dynamic, dynamic> map) {
    return DiagnosticsSnapshot(
      foregroundRunning: map['foregroundRunning'] as bool? ?? false,
      listenerConnectedAt: (map['listenerConnectedAt'] ?? 'Never').toString(),
      lastSpeechAt: (map['lastSpeechAt'] ?? 'None yet').toString(),
      ttsState: (map['ttsState'] ?? 'Unknown').toString(),
      logs: (map['logs'] as List?)?.map((e) => e.toString()).toList() ??
          const [],
    );
  }
}

class ServiceStatus {
  const ServiceStatus({
    this.platform = 'android',
    this.notificationListenerEnabled = false,
    this.smsPermissionGranted = false,
    this.batteryOptimizationIgnored = false,
    this.ttsInitialized = false,
    this.urduVoiceAvailable = false,
    this.activeLocale = 'ur-PK',
    this.enginePackage = '',
    this.alarmVolume = '',
    this.musicVolume = '',
  });

  final String platform;
  final bool notificationListenerEnabled;
  final bool smsPermissionGranted;
  final bool batteryOptimizationIgnored;
  final bool ttsInitialized;
  final bool urduVoiceAvailable;
  final String activeLocale;
  final String enginePackage;
  final String alarmVolume;
  final String musicVolume;

  bool get isAndroid => platform == 'android';
  bool get isReady =>
      isAndroid && notificationListenerEnabled && urduVoiceAvailable;

  factory ServiceStatus.fromMap(Map<dynamic, dynamic> map) {
    return ServiceStatus(
      platform: (map['platform'] ?? 'android').toString(),
      notificationListenerEnabled:
          map['notificationListenerEnabled'] as bool? ?? false,
      smsPermissionGranted: map['smsPermissionGranted'] as bool? ?? false,
      batteryOptimizationIgnored:
          map['batteryOptimizationIgnored'] as bool? ?? false,
      ttsInitialized: map['ttsInitialized'] as bool? ?? false,
      urduVoiceAvailable: map['urduVoiceAvailable'] as bool? ?? false,
      activeLocale: (map['activeLocale'] ?? 'ur-PK').toString(),
      enginePackage: (map['enginePackage'] ?? '').toString(),
      alarmVolume: (map['alarmVolume'] ?? '').toString(),
      musicVolume: (map['musicVolume'] ?? '').toString(),
    );
  }
}

String formatPkr(double amount, {bool includePrefix = true}) {
  final isWhole = (amount - amount.roundToDouble()).abs() < 0.005;
  final fixed = isWhole ? amount.round().toString() : amount.toStringAsFixed(2);
  final parts = fixed.split('.');
  final whole = parts[0];
  final buffer = StringBuffer();
  for (var i = 0; i < whole.length; i++) {
    final posFromRight = whole.length - i;
    buffer.write(whole[i]);
    if (posFromRight > 1 && posFromRight % 3 == 1) {
      buffer.write(',');
    }
  }
  final formatted =
      parts.length > 1 ? '${buffer.toString()}.${parts[1]}' : buffer.toString();
  return includePrefix ? 'Rs. $formatted' : formatted;
}

String formatRelativeTime(DateTime dateTime) {
  final now = DateTime.now();
  final diff = now.difference(dateTime);
  if (diff.inSeconds < 60) return 'Abhi';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24 && now.day == dateTime.day) {
    final hour12 = dateTime.hour % 12 == 0 ? 12 : dateTime.hour % 12;
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final period = dateTime.hour >= 12 ? 'PM' : 'AM';
    return '$hour12:$minute $period';
  }
  final day = dateTime.day.toString().padLeft(2, '0');
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '$day ${months[dateTime.month - 1]}';
}

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
