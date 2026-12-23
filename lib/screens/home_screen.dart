import 'package:material_ui/material_ui.dart';

import '../models/payment_models.dart';
import '../theme/awaz_theme.dart';
import '../widgets/shared_widgets.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.status,
    required this.settings,
    required this.transactions,
    required this.onToggleMaster,
    required this.onOpenNotificationSettings,
    required this.onRequestSmsPermission,
    required this.onOpenTtsSettings,
    required this.onRequestBatteryOptimization,
    required this.onQuickTest,
    required this.onLockScreenTest,
    required this.onOpenSimulator,
    required this.onReplay,
    required this.onDeleteTx,
    required this.onViewAllHistory,
  });

  final ServiceStatus status;
  final SoundboxSettings settings;
  final List<PaymentTransaction> transactions;
  final ValueChanged<bool> onToggleMaster;
  final VoidCallback onOpenNotificationSettings;
  final VoidCallback onRequestSmsPermission;
  final VoidCallback onOpenTtsSettings;
  final VoidCallback onRequestBatteryOptimization;
  final VoidCallback onQuickTest;
  final VoidCallback onLockScreenTest;
  final VoidCallback onOpenSimulator;
  final ValueChanged<PaymentTransaction> onReplay;
  final ValueChanged<PaymentTransaction> onDeleteTx;
  final VoidCallback onViewAllHistory;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final todayTxs =
        transactions.where((t) => isSameDay(t.timestamp, now)).toList();
    final todayTotal =
        todayTxs.fold<double>(0, (sum, tx) => sum + tx.amount);

    final Map<String, double> walletTotals = {};
    for (final tx in todayTxs) {
      walletTotals[tx.walletId] = (walletTotals[tx.walletId] ?? 0) + tx.amount;
    }

    final isLive = settings.masterEnabled &&
        (!status.isAndroid || status.notificationListenerEnabled);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      children: [
        // Top Brand Bar
        Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AwazTheme.emeraldDark, AwazTheme.emerald],
                ),
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(
                Icons.graphic_eq_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'AwazPay',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AwazTheme.ink,
                      letterSpacing: -0.4,
                    ),
                  ),
                  Text(
                    'آواز پے • Urdu Payment Soundbox',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AwazTheme.mutedInk,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            IconButton.filledTonal(
              onPressed: onQuickTest,
              tooltip: 'Test Urdu voice',
              style: IconButton.styleFrom(
                backgroundColor: AwazTheme.emerald.withValues(alpha: 0.12),
                foregroundColor: AwazTheme.emeraldDark,
              ),
              icon: const Icon(Icons.volume_up_rounded),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Soundbox Hero Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: settings.masterEnabled
                  ? const [
                      AwazTheme.heroNight,
                      AwazTheme.emeraldDark,
                      Color(0xFF047857),
                    ]
                  : const [Color(0xFF1F2937), Color(0xFF374151)],
            ),
            boxShadow: [
              BoxShadow(
                color: (settings.masterEnabled
                        ? AwazTheme.emeraldDark
                        : Colors.black)
                    .withValues(alpha: 0.25),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isLive
                                ? AwazTheme.mint
                                : settings.masterEnabled
                                    ? AwazTheme.gold
                                    : Colors.white54,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          !settings.masterEnabled
                              ? 'Soundbox Paused'
                              : isLive
                                  ? 'Live • Sun raha hai'
                                  : 'Setup Required',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Switch(
                    value: settings.masterEnabled,
                    onChanged: onToggleMaster,
                    activeThumbColor: AwazTheme.heroNight,
                    activeTrackColor: AwazTheme.mint,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Aaj ki Wasooli (Today)',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.78),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          formatPkr(todayTotal),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -1,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${todayTxs.length} payment${todayTxs.length == 1 ? '' : 's'} • Urdu Voice (${status.activeLocale})',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.72),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: SoundWaveBars(
                      active: isLive,
                      color: AwazTheme.mint,
                      height: 28,
                    ),
                  ),
                ],
              ),
              if (walletTotals.isNotEmpty) ...[
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: walletTotals.entries.map((entry) {
                    final preset = WalletPreset.byId(entry.key);
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.13),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${preset.name}: ${formatPkr(entry.value)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: onQuickTest,
                      icon: const Icon(Icons.campaign_rounded, size: 19),
                      label: const Text('Test Awaz'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AwazTheme.mint,
                        foregroundColor: AwazTheme.heroNight,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        textStyle: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onOpenSimulator,
                      icon: const Icon(Icons.add_alert_rounded, size: 18),
                      label: const Text('Simulate'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.35),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        textStyle: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: onLockScreenTest,
                  icon: const Icon(Icons.screen_lock_portrait_rounded, size: 17),
                  label: const Text('Lock Screen Test (10 sec baad bolay)'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AwazTheme.mint,
                    side: BorderSide(
                      color: AwazTheme.mint.withValues(alpha: 0.45),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    textStyle: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // iOS Notice or Android Permissions Checklist
        if (!status.isAndroid)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFFDE68A)),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded, color: Color(0xFFB45309)),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'iOS Note: Apple doosri apps ki notifications parhne ki ijazat nahi deta. Automatic payment announcements Android phone par 100% kaam karti hain; yahan aap Simulator & SMS Parser test kar sakte hain.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Color(0xFF78350F),
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          )
        else ...[
          _buildSetupChecklist(),
        ],
        const SizedBox(height: 20),

        // Recent Payments Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Recent Payments',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AwazTheme.ink,
              ),
            ),
            if (transactions.isNotEmpty)
              TextButton(
                onPressed: onViewAllHistory,
                child: const Text('See All'),
              ),
          ],
        ),
        const SizedBox(height: 8),

        if (transactions.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AwazTheme.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AwazTheme.divider),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.notifications_active_outlined,
                  size: 40,
                  color: AwazTheme.emerald.withValues(alpha: 0.7),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Abhi koi payment nahi aayi',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: AwazTheme.ink,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'JazzCash, Easypaisa, SadaPay, NayaPay ya Bank alert aate hi Urdu mein awaaz aayegi.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AwazTheme.mutedInk,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton.tonalIcon(
                  onPressed: onOpenSimulator,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Demo Payment Bhejein'),
                ),
              ],
            ),
          )
        else
          ...transactions.take(6).map(
                (tx) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: TransactionCard(
                    tx: tx,
                    onReplay: () => onReplay(tx),
                    onTap: () => showTransactionDetailSheet(
                      context,
                      tx: tx,
                      onReplay: () => onReplay(tx),
                      onDelete: () => onDeleteTx(tx),
                    ),
                  ),
                ),
              ),
      ],
    );
  }

  Widget _buildSetupChecklist() {
    final items = [
      (
        'Notification Access',
        'JazzCash, Easypaisa, SadaPay, NayaPay parhne ke liye zaroori',
        status.notificationListenerEnabled,
        onOpenNotificationSettings,
        Icons.notifications_active_rounded,
      ),
      (
        'Urdu Voice (TTS)',
        status.urduVoiceAvailable
            ? 'Ready (${status.activeLocale})'
            : 'Google Urdu voice download karein',
        status.urduVoiceAvailable,
        onOpenTtsSettings,
        Icons.record_voice_over_rounded,
      ),
      (
        'SMS Bank Alerts',
        '8558, 3737 aur bank SMS alerts pakarne ke liye',
        status.smsPermissionGranted,
        onRequestSmsPermission,
        Icons.sms_rounded,
      ),
      (
        'Background Battery',
        'Screen off hone par bhi app band na ho',
        status.batteryOptimizationIgnored,
        onRequestBatteryOptimization,
        Icons.battery_saver_rounded,
      ),
    ];

    final allReady = items.every((item) => item.$3);
    if (allReady) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AwazTheme.emerald.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AwazTheme.emerald.withValues(alpha: 0.28),
          ),
        ),
        child: const Row(
          children: [
            Icon(Icons.verified_rounded, color: AwazTheme.emeraldDark, size: 22),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Sab permissions ON hain! Phone lock ho tab bhi payment bolay gi.',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AwazTheme.emeraldDark,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AwazTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AwazTheme.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Zaroori Setup (One-time)',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14.5,
              color: AwazTheme.ink,
            ),
          ),
          const SizedBox(height: 10),
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                onTap: item.$4,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: item.$3
                        ? AwazTheme.emerald.withValues(alpha: 0.08)
                        : AwazTheme.canvas,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        item.$3 ? Icons.check_circle_rounded : item.$5,
                        color: item.$3 ? AwazTheme.emerald : AwazTheme.gold,
                        size: 22,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.$1,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                                color: AwazTheme.ink,
                              ),
                            ),
                            Text(
                              item.$2,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AwazTheme.mutedInk,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!item.$3)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AwazTheme.emeraldDark,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            'Allow',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 11.5,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
