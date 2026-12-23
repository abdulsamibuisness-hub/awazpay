import 'package:material_ui/material_ui.dart';

import '../models/payment_models.dart';
import '../theme/awaz_theme.dart';
import '../widgets/shared_widgets.dart';

class WalletsScreen extends StatefulWidget {
  const WalletsScreen({
    super.key,
    required this.settings,
    required this.onUpdateSettings,
    required this.onOpenSimulator,
  });

  final SoundboxSettings settings;
  final ValueChanged<SoundboxSettings> onUpdateSettings;
  final VoidCallback onOpenSimulator;

  @override
  State<WalletsScreen> createState() => _WalletsScreenState();
}

class _WalletsScreenState extends State<WalletsScreen> {
  final TextEditingController _keywordController = TextEditingController();
  final TextEditingController _packageController = TextEditingController();

  @override
  void dispose() {
    _keywordController.dispose();
    _packageController.dispose();
    super.dispose();
  }

  void _toggleWallet(String id, bool enabled) {
    final updated = Set<String>.from(widget.settings.enabledWallets);
    if (enabled) {
      updated.add(id);
    } else {
      updated.remove(id);
    }
    widget.onUpdateSettings(widget.settings.copyWith(enabledWallets: updated));
  }

  void _addKeyword() {
    final value = _keywordController.text.trim();
    if (value.isEmpty) return;
    if (widget.settings.customKeywords.contains(value)) return;
    final list = [...widget.settings.customKeywords, value];
    _keywordController.clear();
    widget.onUpdateSettings(widget.settings.copyWith(customKeywords: list));
  }

  void _addPackage() {
    final value = _packageController.text.trim();
    if (value.isEmpty) return;
    if (widget.settings.customPackages.contains(value)) return;
    final list = [...widget.settings.customPackages, value];
    _packageController.clear();
    widget.onUpdateSettings(widget.settings.copyWith(customPackages: list));
  }

  @override
  Widget build(BuildContext context) {
    final settings = widget.settings;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        const Text(
          'Wallets & Bank Alerts',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: AwazTheme.ink,
          ),
        ),
        const SizedBox(height: 2),
        const Text(
          'Choose karein kin apps aur SMS ki awaaz sunni hai',
          style: TextStyle(color: AwazTheme.mutedInk, fontSize: 12.5),
        ),
        const SizedBox(height: 16),

        // SMS Alerts Master Switch
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AwazTheme.emerald.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: AwazTheme.emerald.withValues(alpha: 0.25),
            ),
          ),
          child: Row(
            children: [
              const Icon(Icons.sms_rounded, color: AwazTheme.emeraldDark),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bank & Wallet SMS Alerts',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                        color: AwazTheme.ink,
                      ),
                    ),
                    Text(
                      '8558, 3737, Raast aur tamam bank SMS se amount parhta hai',
                      style: TextStyle(
                        fontSize: 12,
                        color: AwazTheme.mutedInk,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: settings.smsEnabled,
                onChanged: (v) =>
                    widget.onUpdateSettings(settings.copyWith(smsEnabled: v)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Wallet toggles
        ...WalletPreset.all.map((wallet) {
          final enabled = settings.enabledWallets.contains(wallet.id);
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AwazTheme.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AwazTheme.divider),
              ),
              child: Row(
                children: [
                  WalletBadge(walletId: wallet.id, size: 46),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              wallet.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                color: AwazTheme.ink,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              wallet.urduName,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AwazTheme.emeraldDark,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          wallet.subtitle,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AwazTheme.mutedInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: enabled,
                    onChanged: (v) => _toggleWallet(wallet.id, v),
                  ),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 16),

        // Custom keywords & packages
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AwazTheme.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AwazTheme.divider),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Custom Bank / App Rules',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: AwazTheme.ink,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Agar kisi aur bank ya wallet ki app add karni ho to keyword ya package ID likhein.',
                style: TextStyle(fontSize: 12, color: AwazTheme.mutedInk),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _keywordController,
                      decoration: InputDecoration(
                        hintText: 'Keyword (e.g. Mashreq)',
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _addKeyword,
                    style: FilledButton.styleFrom(
                      backgroundColor: AwazTheme.emeraldDark,
                    ),
                    child: const Text('Add'),
                  ),
                ],
              ),
              if (settings.customKeywords.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: settings.customKeywords.map((kw) {
                    return Chip(
                      label: Text(kw),
                      onDeleted: () {
                        final list = settings.customKeywords
                            .where((e) => e != kw)
                            .toList();
                        widget.onUpdateSettings(
                          settings.copyWith(customKeywords: list),
                        );
                      },
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _packageController,
                      decoration: InputDecoration(
                        hintText: 'Package (e.g. com.bank.app)',
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonal(
                    onPressed: _addPackage,
                    child: const Text('Add'),
                  ),
                ],
              ),
              if (settings.customPackages.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: settings.customPackages.map((pkg) {
                    return Chip(
                      label: Text(pkg, style: const TextStyle(fontSize: 11.5)),
                      onDeleted: () {
                        final list = settings.customPackages
                            .where((e) => e != pkg)
                            .toList();
                        widget.onUpdateSettings(
                          settings.copyWith(customPackages: list),
                        );
                      },
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: widget.onOpenSimulator,
                  icon: const Icon(Icons.bug_report_outlined),
                  label: const Text('Test Any Bank / Wallet SMS'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
