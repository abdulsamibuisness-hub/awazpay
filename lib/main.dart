import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'models/payment_models.dart';
import 'screens/history_screen.dart';
import 'screens/home_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/wallets_screen.dart';
import 'services/native_bridge.dart';
import 'services/payment_parser.dart';
import 'theme/awaz_theme.dart';
import 'widgets/shared_widgets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AwazPayApp());
}

class AwazPayApp extends StatelessWidget {
  const AwazPayApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AwazPay — Urdu Payment Soundbox',
      debugShowCheckedModeBanner: false,
      theme: AwazTheme.light(),
      home: const AwazPayShell(),
    );
  }
}

class AwazPayShell extends StatefulWidget {
  const AwazPayShell({super.key});

  @override
  State<AwazPayShell> createState() => _AwazPayShellState();
}

class _AwazPayShellState extends State<AwazPayShell>
    with WidgetsBindingObserver {
  final NativeBridge _bridge = NativeBridge.instance;

  int _tabIndex = 0;
  ServiceStatus _status = const ServiceStatus();
  SoundboxSettings _settings = const SoundboxSettings();
  DiagnosticsSnapshot _diagnostics = const DiagnosticsSnapshot();
  List<PaymentTransaction> _transactions = [];
  StreamSubscription<PaymentTransaction>? _paymentSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _bootstrap();
    _paymentSub = _bridge.livePayments.listen((tx) {
      if (!mounted) return;
      setState(() {
        _transactions = [tx, ..._transactions.where((e) => e.id != tx.id)];
      });
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _paymentSub?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshStatusAndHistory();
    }
  }

  Future<void> _bootstrap() async {
    final results = await Future.wait([
      _bridge.getServiceStatus(),
      _bridge.getSettings(),
      _bridge.getTransactions(),
      _bridge.getDiagnostics(),
    ]);
    if (!mounted) return;
    setState(() {
      _status = results[0] as ServiceStatus;
      _settings = results[1] as SoundboxSettings;
      _transactions = results[2] as List<PaymentTransaction>;
      _diagnostics = results[3] as DiagnosticsSnapshot;
    });
  }

  Future<void> _refreshStatusAndHistory() async {
    final status = await _bridge.getServiceStatus();
    final txs = await _bridge.getTransactions();
    final diag = await _bridge.getDiagnostics();
    if (!mounted) return;
    setState(() {
      _status = status;
      _diagnostics = diag;
      if (txs.isNotEmpty || status.isAndroid) {
        _transactions = txs;
      }
    });
  }

  Future<void> _updateSettings(SoundboxSettings updated) async {
    setState(() => _settings = updated);
    await _bridge.saveSettings(updated);
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _speakQuickTest() async {
    final sender = _settings.announceSender ? 'احمد' : null;
    final sample = PaymentParser.buildUrduAnnouncement(
      walletNameUrdu: 'جاز کیش',
      amount: 500,
      sender: sender,
    );
    final roman = PaymentParser.buildRomanAnnouncement(
      walletName: 'JazzCash',
      amount: 500,
      sender: _settings.announceSender ? 'Ahmed' : null,
    );
    await _bridge.speakUrdu(sample, romanFallback: roman);
    _showSnack('Urdu Alert: $sample');
  }

  void _openSimulatorSheet() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: AwazTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SimulatePaymentSheet(
        settings: _settings,
        onSimulate: ({
          required String walletId,
          required String walletName,
          required double amount,
          String? sender,
        }) async {
          final tx = await _bridge.simulatePayment(
            walletId: walletId,
            walletName: walletName,
            amount: amount,
            sender: sender,
            settings: _settings,
          );
          if (!mounted) return;
          setState(() {
            _transactions = [tx, ..._transactions.where((e) => e.id != tx.id)];
          });
          _showSnack('Bol raha hai: ${tx.urduAnnouncement}');
        },
      ),
    );
  }

  Future<void> _replayTx(PaymentTransaction tx) async {
    final roman = PaymentParser.buildRomanAnnouncement(
      walletName: tx.walletName,
      amount: tx.amount,
      sender: _settings.announceSender ? tx.sender : null,
    );
    await _bridge.speakUrdu(tx.urduAnnouncement, romanFallback: roman);
    _showSnack(tx.urduAnnouncement);
  }

  Future<void> _deleteTx(PaymentTransaction tx) async {
    setState(() {
      _transactions = _transactions.where((e) => e.id != tx.id).toList();
    });
    await _bridge.deleteTransaction(tx.id);
    _showSnack('Record delete ho gaya');
  }

  Future<void> _clearHistory() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('History saaf karein?'),
        content: const Text(
          'Tamam saved payment alerts phone se delete ho jayengi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: AwazTheme.danger),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    setState(() => _transactions = []);
    await _bridge.clearTransactions();
    _showSnack('History clear ho gayi');
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      HomeScreen(
        status: _status,
        settings: _settings,
        transactions: _transactions,
        onToggleMaster: (enabled) =>
            _updateSettings(_settings.copyWith(masterEnabled: enabled)),
        onOpenNotificationSettings: _bridge.openNotificationListenerSettings,
        onRequestSmsPermission: () async {
          await _bridge.requestSmsPermission();
          await Future<void>.delayed(const Duration(milliseconds: 500));
          await _refreshStatusAndHistory();
        },
        onOpenTtsSettings: _bridge.openTtsSettings,
        onRequestBatteryOptimization: _bridge.requestIgnoreBatteryOptimization,
        onQuickTest: _speakQuickTest,
        onLockScreenTest: () async {
          final ok = await _bridge.scheduleLockScreenTest(delaySeconds: 10);
          _showSnack(
            ok
                ? 'Abhi phone LOCK karein — 10 second baad tez awaaz mein bolay ga!'
                : 'Lock test schedule nahi ho saka.',
          );
          await _refreshStatusAndHistory();
        },
        onOpenSimulator: _openSimulatorSheet,
        onReplay: _replayTx,
        onDeleteTx: _deleteTx,
        onViewAllHistory: () => setState(() => _tabIndex = 1),
      ),
      HistoryScreen(
        transactions: _transactions,
        onReplay: _replayTx,
        onDeleteTx: _deleteTx,
        onClearAll: _clearHistory,
      ),
      WalletsScreen(
        settings: _settings,
        onUpdateSettings: _updateSettings,
        onOpenSimulator: _openSimulatorSheet,
      ),
      SettingsScreen(
        status: _status,
        settings: _settings,
        onUpdateSettings: _updateSettings,
        onSpeakSample: (phrase) async {
          await _bridge.speakUrdu(phrase);
          _showSnack(phrase);
        },
        onOpenTtsSettings: _bridge.openTtsSettings,
        onClearHistory: _clearHistory,
        diagnostics: _diagnostics,
        onRefreshDiagnostics: _refreshStatusAndHistory,
        onClearDiagnostics: () async {
          await _bridge.clearDiagnostics();
          await _refreshStatusAndHistory();
        },
      ),
    ];

    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: _tabIndex,
          children: screens,
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        backgroundColor: AwazTheme.surface,
        indicatorColor: AwazTheme.emerald.withValues(alpha: 0.16),
        onDestinationSelected: (index) => setState(() => _tabIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.graphic_eq_rounded),
            selectedIcon:
                Icon(Icons.graphic_eq_rounded, color: AwazTheme.emeraldDark),
            label: 'Soundbox',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon:
                Icon(Icons.receipt_long_rounded, color: AwazTheme.emeraldDark),
            label: 'History',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(
              Icons.account_balance_wallet_rounded,
              color: AwazTheme.emeraldDark,
            ),
            label: 'Wallets',
          ),
          NavigationDestination(
            icon: Icon(Icons.tune_outlined),
            selectedIcon:
                Icon(Icons.tune_rounded, color: AwazTheme.emeraldDark),
            label: 'Voice',
          ),
        ],
      ),
    );
  }
}
