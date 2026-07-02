import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../config/theme.dart';
import '../../providers/income_provider.dart';
import '../../widgets/glass_card.dart';

class IncomeHistoryScreen extends StatefulWidget {
  const IncomeHistoryScreen({super.key});

  @override
  State<IncomeHistoryScreen> createState() => _IncomeHistoryScreenState();
}

class _IncomeHistoryScreenState extends State<IncomeHistoryScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<IncomeProvider>().loadTransactions();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<IncomeProvider>();
    final transactions = provider.transactions;

    final filtered = _searchQuery.isEmpty
        ? transactions
        : transactions.where((tx) {
            final source = (tx['source']?.toString() ?? '').toLowerCase();
            final note = (tx['note']?.toString() ?? '').toLowerCase();
            final q = _searchQuery.toLowerCase();
            return source.contains(q) || note.contains(q);
          }).toList();

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Income History'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _searchQuery = v),
              decoration: InputDecoration(
                hintText: 'Search transactions...',
                prefixIcon: const Icon(Icons.search, color: AppTheme.textMuted),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, color: AppTheme.textMuted),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
              ),
              style: const TextStyle(color: AppTheme.textPrimary),
            ),
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Text(
                  '${filtered.length} transaction${filtered.length == 1 ? '' : 's'}',
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 13,
                  ),
                ),
                const Spacer(),
                if (filtered.isNotEmpty)
                  Text(
                    'Total: ₹${NumberFormat('#,##0').format(filtered.fold<double>(0, (s, tx) => s + _parseDouble(tx['amount'])))}',
                    style: const TextStyle(
                      color: AppTheme.mintGreen,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: provider.isLoading && transactions.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: () => provider.loadTransactions(),
                    child: filtered.isEmpty
                        ? ListView(
                            children: const [
                              SizedBox(height: 120),
                              Center(
                                child: Text(
                                  'No transactions found',
                                  style:
                                      TextStyle(color: AppTheme.textSecondary),
                                ),
                              ),
                            ],
                          )
                        : ListView.builder(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 20),
                            itemCount: filtered.length + 1,
                            itemBuilder: (ctx, i) {
                              if (i == filtered.length) {
                                return const SizedBox(height: 40);
                              }
                              final tx = filtered[i];
                              return _buildTransactionTile(
                                tx,
                                _parseDouble(tx['amount']),
                                tx['source']?.toString() ?? 'Income',
                                tx['date']?.toString() ?? '',
                                tx['note']?.toString(),
                              );
                            },
                          ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionTile(
    Map<String, dynamic> tx,
    double amount,
    String source,
    String dateStr,
    String? note,
  ) {
    final date = DateTime.tryParse(dateStr);
    final icon = _getSourceIcon(source);
    final color = _getSourceColor(source);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  note ?? source,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  date != null
                      ? '${source} • ${date.day}/${date.month}/${date.year}'
                      : source,
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '₹${NumberFormat('#,##0').format(amount)}',
            style: const TextStyle(
              color: AppTheme.mintGreen,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  IconData _getSourceIcon(String source) {
    switch (source) {
      case 'Salary':
        return Icons.business_center_outlined;
      case 'Daily Wage':
        return Icons.construction_outlined;
      case 'Freelance':
        return Icons.laptop_outlined;
      case 'Business':
        return Icons.store_outlined;
      default:
        return Icons.attach_money_outlined;
    }
  }

  Color _getSourceColor(String source) {
    switch (source) {
      case 'Salary':
        return AppTheme.electricBlue;
      case 'Daily Wage':
        return AppTheme.orange;
      case 'Freelance':
        return AppTheme.purple;
      case 'Business':
        return AppTheme.mintGreen;
      default:
        return AppTheme.textSecondary;
    }
  }

  double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0.0;
  }
}
