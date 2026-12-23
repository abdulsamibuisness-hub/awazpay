import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/payment_models.dart';
import '../services/payment_parser.dart';
import '../theme/awaz_theme.dart';

class WalletBadge extends StatelessWidget {
  const WalletBadge({
    super.key,
    required this.walletId,
    this.size = 44,
  });

  final String walletId;
  final double size;

  @override
  Widget build(BuildContext context) {
    final preset = WalletPreset.byId(walletId);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: preset.color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(size * 0.32),
        border: Border.all(
          color: preset.color.withValues(alpha: 0.28),
          width: 1,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        preset.badgeText,
        style: TextStyle(
          color: preset.color,
          fontWeight: FontWeight.w800,
          fontSize: size * 0.34,
          letterSpacing: -0.3,
        ),
      ),
    );
  }
}

class SoundWaveBars extends StatefulWidget {
  const SoundWaveBars({
    super.key,
    required this.active,
    this.color = AwazTheme.mint,
    this.height = 24,
  });

  final bool active;
  final Color color;
  final double height;

  @override
  State<SoundWaveBars> createState() => _SoundWaveBarsState();
}

class _SoundWaveBarsState extends State<SoundWaveBars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void initState() {
    super.initState();
    if (widget.active) _controller.repeat();
  }

  @override
  void didUpdateWidget(covariant SoundWaveBars oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.active && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return SizedBox(
          height: widget.height,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: List.generate(5, (i) {
              final phase = (_controller.value * 2 * math.pi) + (i * 0.85);
              final factor = widget.active
                  ? 0.28 + 0.72 * ((math.sin(phase) + 1) / 2)
                  : 0.22;
              return Container(
                width: 4,
                height: widget.height * factor,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  color: widget.color.withValues(alpha: widget.active ? 1 : 0.45),
                  borderRadius: BorderRadius.circular(99),
                ),
              );
            }),
          ),
        );
      },
    );
  }
}

class TransactionCard extends StatelessWidget {
  const TransactionCard({
    super.key,
    required this.tx,
    required this.onReplay,
    required this.onTap,
  });

  final PaymentTransaction tx;
  final VoidCallback onReplay;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final sourceLabel = switch (tx.source) {
      'sms' => 'SMS',
      'simulation' => 'TEST',
      _ => 'APP',
    };
    final sourceColor = switch (tx.source) {
      'sms' => const Color(0xFF2563EB),
      'simulation' => const Color(0xFFD97706),
      _ => AwazTheme.emerald,
    };

    return Material(
      color: AwazTheme.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AwazTheme.divider),
          ),
          child: Row(
            children: [
              WalletBadge(walletId: tx.walletId, size: 46),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            tx.walletName,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: AwazTheme.ink,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: sourceColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            sourceLabel,
                            style: TextStyle(
                              color: sourceColor,
                              fontWeight: FontWeight.w700,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tx.sender != null
                          ? 'From ${tx.sender}'
                          : 'Incoming payment',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AwazTheme.mutedInk,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Directionality(
                      textDirection: TextDirection.rtl,
                      child: Text(
                        tx.urduAnnouncement,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AwazTheme.emeraldDark,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '+${formatPkr(tx.amount)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14.5,
                      color: AwazTheme.emeraldDark,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    formatRelativeTime(tx.timestamp),
                    style: const TextStyle(
                      fontSize: 11,
                      color: AwazTheme.mutedInk,
                    ),
                  ),
                  const SizedBox(height: 6),
                  InkWell(
                    onTap: onReplay,
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AwazTheme.emerald.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.volume_up_rounded,
                            size: 14,
                            color: AwazTheme.emerald,
                          ),
                          SizedBox(width: 3),
                          Text(
                            'Bol',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AwazTheme.emerald,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void showTransactionDetailSheet(
  BuildContext context, {
  required PaymentTransaction tx,
  required VoidCallback onReplay,
  required VoidCallback onDelete,
}) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: AwazTheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  WalletBadge(walletId: tx.walletId, size: 52),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tx.walletName,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AwazTheme.ink,
                          ),
                        ),
                        Text(
                          '${tx.source.toUpperCase()} • ${formatRelativeTime(tx.timestamp)}',
                          style: const TextStyle(
                            color: AwazTheme.mutedInk,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '+${formatPkr(tx.amount)}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AwazTheme.emeraldDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AwazTheme.emerald.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AwazTheme.emerald.withValues(alpha: 0.22),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Urdu Voice Announcement',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AwazTheme.emeraldDark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Directionality(
                        textDirection: TextDirection.rtl,
                        child: Text(
                          tx.urduAnnouncement,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AwazTheme.ink,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (tx.rawText.isNotEmpty) ...[
                const SizedBox(height: 14),
                const Text(
                  'Original Notification / SMS',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AwazTheme.mutedInk,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AwazTheme.canvas,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    tx.rawText,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AwazTheme.ink,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        onDelete();
                      },
                      icon: const Icon(Icons.delete_outline_rounded),
                      label: const Text('Delete'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AwazTheme.danger,
                        side: BorderSide(
                          color: AwazTheme.danger.withValues(alpha: 0.4),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      onPressed: () {
                        onReplay();
                      },
                      icon: const Icon(Icons.volume_up_rounded),
                      label: const Text('Dobara Sunain'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AwazTheme.emeraldDark,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

class SimulatePaymentSheet extends StatefulWidget {
  const SimulatePaymentSheet({
    super.key,
    required this.settings,
    required this.onSimulate,
  });

  final SoundboxSettings settings;
  final Future<void> Function({
    required String walletId,
    required String walletName,
    required double amount,
    String? sender,
  }) onSimulate;

  @override
  State<SimulatePaymentSheet> createState() => _SimulatePaymentSheetState();
}

class _SimulatePaymentSheetState extends State<SimulatePaymentSheet> {
  String _selectedWalletId = 'jazzcash';
  final TextEditingController _amountController =
      TextEditingController(text: '1500');
  final TextEditingController _senderController =
      TextEditingController(text: 'Ali Raza');
  final TextEditingController _smsController = TextEditingController();
  bool _smsMode = false;
  String? _smsError;

  @override
  void dispose() {
    _amountController.dispose();
    _senderController.dispose();
    _smsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final preset = WalletPreset.byId(_selectedWalletId);
    final previewAmount = double.tryParse(_amountController.text.trim()) ?? 0;
    final previewSender = widget.settings.announceSender
        ? _senderController.text.trim()
        : null;
    final previewUrdu = PaymentParser.buildUrduAnnouncement(
      walletNameUrdu: preset.urduName,
      amount: previewAmount > 0 ? previewAmount : 500,
      sender: (previewSender?.isEmpty ?? true) ? null : previewSender,
    );

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          4,
          20,
          MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Payment Awaz Test Karein',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: AwazTheme.ink,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Dekhein aur sunein ke jab paise aayenge to Urdu mein kaise bolay ga.',
                style: TextStyle(color: AwazTheme.mutedInk, fontSize: 13),
              ),
              const SizedBox(height: 14),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(
                    value: false,
                    label: Text('Quick Test'),
                    icon: Icon(Icons.flash_on_rounded, size: 16),
                  ),
                  ButtonSegment(
                    value: true,
                    label: Text('Paste SMS'),
                    icon: Icon(Icons.sms_outlined, size: 16),
                  ),
                ],
                selected: {_smsMode},
                onSelectionChanged: (s) {
                  setState(() {
                    _smsMode = s.first;
                    _smsError = null;
                  });
                },
              ),
              const SizedBox(height: 16),
              if (!_smsMode) ...[
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: WalletPreset.all.map((w) {
                    final selected = w.id == _selectedWalletId;
                    return ChoiceChip(
                      label: Text(w.name),
                      selected: selected,
                      selectedColor: w.color.withValues(alpha: 0.16),
                      onSelected: (_) => setState(() => _selectedWalletId = w.id),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _amountController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Raqam (PKR)',
                    prefixText: 'Rs. ',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _senderController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Bhejne wale ka naam (optional)',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AwazTheme.emerald.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Urdu Preview',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AwazTheme.emeraldDark,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Directionality(
                          textDirection: TextDirection.rtl,
                          child: Text(
                            previewUrdu,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: AwazTheme.ink,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                TextField(
                  controller: _smsController,
                  maxLines: 4,
                  decoration: InputDecoration(
                    labelText: 'Bank / Wallet SMS paste karein',
                    hintText:
                        'You have received Rs. 2,500 from Muhammad Usman via Raast into your JazzCash account.',
                    errorText: _smsError,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    ActionChip(
                      label: const Text('JazzCash Sample'),
                      onPressed: () => setState(() {
                        _smsController.text =
                            'You have received Rs. 1,250 from Ahmed Khan in your JazzCash account. Balance Rs. 9,400.';
                        _smsError = null;
                      }),
                    ),
                    ActionChip(
                      label: const Text('OTP Sample (Blocked)'),
                      onPressed: () => setState(() {
                        _smsController.text =
                            'Your Easypaisa OTP verification code is 482910. Do not share with anyone.';
                        _smsError = null;
                      }),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () async {
                    if (_smsMode) {
                      final parsed = PaymentParser.parseMessage(
                        title: 'SMS Alert',
                        body: _smsController.text,
                        source: 'sms',
                        settings: widget.settings,
                      );
                      if (parsed == null) {
                        setState(() {
                          _smsError =
                              'Ignored: Ye incoming payment nahi lag raha (OTP, debit, ya amount missing).';
                        });
                        return;
                      }
                      Navigator.pop(context);
                      await widget.onSimulate(
                        walletId: parsed.walletId,
                        walletName: parsed.walletName,
                        amount: parsed.amount,
                        sender: parsed.sender,
                      );
                    } else {
                      final amount =
                          double.tryParse(_amountController.text.trim()) ?? 500;
                      if (amount <= 0) return;
                      Navigator.pop(context);
                      await widget.onSimulate(
                        walletId: preset.id,
                        walletName: preset.name,
                        amount: amount,
                        sender: _senderController.text.trim(),
                      );
                    }
                  },
                  icon: const Icon(Icons.record_voice_over_rounded),
                  label: Text(
                    _smsMode ? 'Parse & Speak Urdu Alert' : 'Test Urdu Alert',
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AwazTheme.emeraldDark,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
