import 'package:material_ui/material_ui.dart';

import '../models/payment_models.dart';
import '../theme/awaz_theme.dart';
import '../widgets/shared_widgets.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    super.key,
    required this.transactions,
    required this.onReplay,
    required this.onDeleteTx,
    required this.onClearAll,
  });

  final List<PaymentTransaction> transactions;
  final ValueChanged<PaymentTransaction> onReplay;
  final ValueChanged<PaymentTransaction> onDeleteTx;
  final VoidCallback onClearAll;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _selectedWallet = 'all';
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final filtered = widget.transactions.where((tx) {
      if (_selectedWallet != 'all' && tx.walletId != _selectedWallet) {
        return false;
      }
      if (query.isEmpty) return true;
      return tx.walletName.toLowerCase().contains(query) ||
          (tx.sender ?? '').toLowerCase().contains(query) ||
          tx.amount.toString().contains(query) ||
          tx.rawText.toLowerCase().contains(query);
    }).toList();

    final total = filtered.fold<double>(0, (sum, tx) => sum + tx.amount);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Payment History',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AwazTheme.ink,
                  ),
                ),
                Text(
                  'Tamam suni gayi payments ka record',
                  style: TextStyle(color: AwazTheme.mutedInk, fontSize: 12.5),
                ),
              ],
            ),
            if (widget.transactions.isNotEmpty)
              IconButton(
                onPressed: widget.onClearAll,
                tooltip: 'Clear history',
                icon: const Icon(Icons.delete_sweep_outlined),
              ),
          ],
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _searchController,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Search sender, wallet, or amount...',
            prefixIcon: const Icon(Icons.search_rounded),
            filled: true,
            fillColor: AwazTheme.surface,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: AwazTheme.divider),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: AwazTheme.divider),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _chip('all', 'All'),
              ...WalletPreset.all.map((w) => _chip(w.id, w.name)),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: AwazTheme.heroNight,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Filtered Total',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.72),
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    formatPkr(total),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AwazTheme.mint.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '${filtered.length} alerts',
                  style: const TextStyle(
                    color: AwazTheme.mint,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (filtered.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 48),
            child: Center(
              child: Text(
                'Koi matching payment record nahi mila.',
                style: const TextStyle(color: AwazTheme.mutedInk),
              ),
            ),
          )
        else
          ...filtered.map(
            (tx) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TransactionCard(
                tx: tx,
                onReplay: () => widget.onReplay(tx),
                onTap: () => showTransactionDetailSheet(
                  context,
                  tx: tx,
                  onReplay: () => widget.onReplay(tx),
                  onDelete: () => widget.onDeleteTx(tx),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _chip(String id, String label) {
    final selected = _selectedWallet == id;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        selectedColor: AwazTheme.emerald.withValues(alpha: 0.18),
        labelStyle: TextStyle(
          color: selected ? AwazTheme.emeraldDark : AwazTheme.ink,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        ),
        onSelected: (_) => setState(() => _selectedWallet = id),
      ),
    );
  }
}
