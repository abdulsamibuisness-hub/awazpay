import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/payment_models.dart';
import 'payment_parser.dart';

class NativeBridge {
  NativeBridge._();
  static final NativeBridge instance = NativeBridge._();

  static const MethodChannel _method = MethodChannel('com.awazpay.app/native');
  static const EventChannel _events = EventChannel('com.awazpay.app/payments');

  bool get _isAndroidNative {
    if (kIsWeb) return false;
    try {
      return Platform.isAndroid;
    } catch (_) {
      return false;
    }
  }

  Stream<PaymentTransaction> get livePayments {
    if (!_isAndroidNative) return const Stream.empty();
    return _events.receiveBroadcastStream().map((event) {
      if (event is Map) {
        return PaymentTransaction.fromMap(event);
      }
      throw const FormatException('Unexpected payment payload');
    }).handleError((_) {});
  }

  Future<ServiceStatus> getServiceStatus() async {
    if (!_isAndroidNative) {
      return ServiceStatus(
        platform: kIsWeb ? 'web' : 'ios',
        notificationListenerEnabled: false,
        smsPermissionGranted: false,
        batteryOptimizationIgnored: true,
        ttsInitialized: true,
        urduVoiceAvailable: true,
        activeLocale: 'ur-PK',
      );
    }
    try {
      final result = await _method.invokeMapMethod<String, dynamic>(
        'getServiceStatus',
      );
      if (result != null) return ServiceStatus.fromMap(result);
    } catch (_) {}
    return const ServiceStatus();
  }

  Future<void> openNotificationListenerSettings() async {
    if (!_isAndroidNative) return;
    try {
      await _method.invokeMethod('openNotificationListenerSettings');
    } catch (_) {}
  }

  Future<bool> requestSmsPermission() async {
    if (!_isAndroidNative) return false;
    try {
      return await _method.invokeMethod<bool>('requestSmsPermission') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> requestIgnoreBatteryOptimization() async {
    if (!_isAndroidNative) return;
    try {
      await _method.invokeMethod('requestIgnoreBatteryOptimization');
    } catch (_) {}
  }

  Future<void> openTtsSettings() async {
    if (!_isAndroidNative) return;
    try {
      await _method.invokeMethod('openTtsSettings');
    } catch (_) {}
  }

  Future<SoundboxSettings> getSettings() async {
    if (!_isAndroidNative) return const SoundboxSettings();
    try {
      final map = await _method.invokeMapMethod<String, dynamic>('getSettings');
      if (map != null) return SoundboxSettings.fromMap(map);
    } catch (_) {}
    return const SoundboxSettings();
  }

  Future<void> saveSettings(SoundboxSettings settings) async {
    if (!_isAndroidNative) return;
    try {
      await _method.invokeMethod('saveSettings', settings.toMap());
    } catch (_) {}
  }

  Future<List<PaymentTransaction>> getTransactions() async {
    if (!_isAndroidNative) return [];
    try {
      final raw = await _method.invokeMethod<String>('getTransactionsJson');
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map(PaymentTransaction.fromMap)
            .toList();
      }
    } catch (_) {}
    return [];
  }

  Future<void> deleteTransaction(String id) async {
    if (!_isAndroidNative) return;
    try {
      await _method.invokeMethod('deleteTransaction', {'id': id});
    } catch (_) {}
  }

  Future<void> clearTransactions() async {
    if (!_isAndroidNative) return;
    try {
      await _method.invokeMethod('clearTransactions');
    } catch (_) {}
  }

  Future<void> speakUrdu(String text, {String? romanFallback}) async {
    if (!_isAndroidNative) return;
    try {
      await _method.invokeMethod('speakUrdu', {
        'text': text,
        if (romanFallback != null && romanFallback.isNotEmpty)
          'romanFallback': romanFallback,
      });
    } catch (_) {}
  }

  Future<void> stopSpeaking() async {
    if (!_isAndroidNative) return;
    try {
      await _method.invokeMethod('stopSpeaking');
    } catch (_) {}
  }

  Future<bool> scheduleLockScreenTest({int delaySeconds = 10}) async {
    if (!_isAndroidNative) return false;
    try {
      return await _method.invokeMethod<bool>(
            'scheduleLockScreenTest',
            {'delaySeconds': delaySeconds},
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<DiagnosticsSnapshot> getDiagnostics() async {
    if (!_isAndroidNative) {
      return const DiagnosticsSnapshot(
        foregroundRunning: false,
        listenerConnectedAt: 'iOS / Preview',
        lastSpeechAt: 'N/A',
        ttsState: 'Simulator mode',
      );
    }
    try {
      final map = await _method.invokeMapMethod<String, dynamic>(
        'getDiagnostics',
      );
      if (map != null) return DiagnosticsSnapshot.fromMap(map);
    } catch (_) {}
    return const DiagnosticsSnapshot();
  }

  Future<void> clearDiagnostics() async {
    if (!_isAndroidNative) return;
    try {
      await _method.invokeMethod('clearDiagnostics');
    } catch (_) {}
  }

  Future<PaymentTransaction> simulatePayment({
    required String walletId,
    required String walletName,
    required double amount,
    String? sender,
    SoundboxSettings settings = const SoundboxSettings(),
  }) async {
    if (_isAndroidNative) {
      try {
        final map = await _method.invokeMapMethod<String, dynamic>(
          'simulatePayment',
          {
            'walletId': walletId,
            'walletName': walletName,
            'amount': amount,
            'sender': sender ?? '',
            'source': 'simulation',
          },
        );
        if (map != null) return PaymentTransaction.fromMap(map);
      } catch (_) {}
    }

    final preset = WalletPreset.byId(walletId);
    final trimmedSender = sender?.trim();
    final announcement = PaymentParser.buildUrduAnnouncement(
      walletNameUrdu: preset.urduName,
      amount: amount,
      sender: settings.announceSender ? trimmedSender : null,
    );
    final rawAmount = amount == amount.roundToDouble()
        ? amount.round().toString()
        : amount.toStringAsFixed(2);
    return PaymentTransaction(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      walletId: walletId,
      walletName: walletName,
      walletNameUrdu: preset.urduName,
      amount: amount,
      currency: 'PKR',
      sender: (trimmedSender == null || trimmedSender.isEmpty)
          ? null
          : trimmedSender,
      source: 'simulation',
      rawTitle: walletName,
      rawText: (trimmedSender != null && trimmedSender.isNotEmpty)
          ? 'You have received Rs. $rawAmount from $trimmedSender in your $walletName account.'
          : 'You have received Rs. $rawAmount in your $walletName account.',
      packageName: 'com.awazpay.simulator',
      urduAnnouncement: announcement,
      timestamp: DateTime.now(),
    );
  }
}
