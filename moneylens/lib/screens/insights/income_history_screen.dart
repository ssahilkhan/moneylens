import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../config/theme.dart';
import '../../providers/income_provider.dart';
import '../../services/pdf_service.dart';
import '../../widgets/glass_card.dart';

class IncomeHistoryScreen extends StatefulWidget {
  const IncomeHistoryScreen({super.key});

  @override
  State<IncomeHistoryScreen> createState() => _IncomeHistoryScreenState();
}

class _IncomeHistoryScreenState extends State<IncomeHistoryScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';
  String? _filterSource;
  String _sortBy = 'date_desc';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _applyFilters();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _applyFilters() {
    context.read<IncomeProvider>().loadTransactions(
      search: _searchQuery.isEmpty ? null : _searchQuery,
      sourceName: _filterSource,
      sort: _sortBy,
      limit: 100,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<IncomeProvider>();
    final transactions = provider.transactions;
    final totalAmount = transactions.fold<double>(0, (s, tx) => s + _n(tx['amount']));

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Income History'),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf, color: AppTheme.mintGreen),
            tooltip: 'Export PDF',
            onPressed: () async {
              try {
                await PdfService().downloadAndShare(
                  '/api/pdf/income',
                  'income-${DateTime.now().millisecondsSinceEpoch}.pdf',
                );
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('PDF export failed: $e'), backgroundColor: AppTheme.red),
                  );
                }
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) {
                _searchQuery = v;
                _applyFilters();
              },
              decoration: InputDecoration(
                hintText: 'Search transactions...',
                prefixIcon: const Icon(Icons.search, color: AppTheme.textMuted),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, color: AppTheme.textMuted),
                        onPressed: () {
                          _searchCtrl.clear();
                          _searchQuery = '';
                          _applyFilters();
                        },
                      )
                    : null,
              ),
              style: const TextStyle(color: AppTheme.textPrimary),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _filterSource,
                    items: [
                      const DropdownMenuItem(value: null, child: Text('All Sources', style: TextStyle(fontSize: 12))),
                      ...provider.incomeSources.map((s) => DropdownMenuItem(
                        value: s['name']?.toString(),
                        child: Text(s['name']?.toString() ?? '', style: const TextStyle(fontSize: 12)),
                      )),
                    ],
                    onChanged: (v) { _filterSource = v; _applyFilters(); },
                    dropdownColor: AppTheme.cardLight,
                    style: const TextStyle(color: AppTheme.textPrimary, fontSize: 12),
                    decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 6), border: OutlineInputBorder()),
                    isExpanded: true,
                  ),
                ),
                const SizedBox(width: 8),
                DropdownButtonFormField<String>(
                  value: _sortBy,
                  items: const [
                    DropdownMenuItem(value: 'date_desc', child: Text('Newest', style: TextStyle(fontSize: 12))),
                    DropdownMenuItem(value: 'amount_desc', child: Text('Highest', style: TextStyle(fontSize: 12))),
                    DropdownMenuItem(value: 'amount_asc', child: Text('Lowest', style: TextStyle(fontSize: 12))),
                  ],
                  onChanged: (v) { _sortBy = v ?? 'date_desc'; _applyFilters(); },
                  dropdownColor: AppTheme.cardLight,
                  style: const TextStyle(color: AppTheme.textPrimary, fontSize: 12),
                  decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 6), border: OutlineInputBorder()),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Text(
                  '${transactions.length} transaction${transactions.length == 1 ? '' : 's'}',
                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                ),
                const Spacer(),
                if (transactions.isNotEmpty)
                  Text(
                    'Total: ₹${NumberFormat('#,##0').format(totalAmount)}',
                    style: const TextStyle(color: AppTheme.mintGreen, fontSize: 13, fontWeight: FontWeight.w600),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: provider.isLoading && transactions.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: () => provider.loadTransactions(sort: _sortBy, limit: 100),
                    child: transactions.isEmpty
                        ? ListView(children: const [
                            SizedBox(height: 120),
                            Center(child: Text('No transactions found', style: TextStyle(color: AppTheme.textSecondary))),
                          ])
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            itemCount: transactions.length + 1,
                            itemBuilder: (ctx, i) {
                              if (i == transactions.length) return const SizedBox(height: 40);
                              final tx = transactions[i];
                              return _TransactionTile(tx);
                            },
                          ),
                  ),
          ),
        ],
      ),
    );
  }

  double _n(dynamic v) => (v is num) ? v.toDouble() : double.tryParse(v?.toString() ?? '0') ?? 0;

}

Color _sourceColor(String source) {
  switch (source) {
    case 'Salary': return AppTheme.electricBlue;
    case 'Business': return AppTheme.orange;
    case 'Freelancing': return AppTheme.purple;
    case 'Daily Wages': return AppTheme.mintGreen;
    case 'Rental Income': return Colors.teal;
    case 'Investment Returns': return Colors.pink;
    default: return AppTheme.textSecondary;
  }
}

class _TransactionTile extends StatelessWidget {
  final Map<String, dynamic> tx;
  const _TransactionTile(this.tx);

  @override
  Widget build(BuildContext context) {
    final amount = _n(tx['amount']);
    final source = tx['source_name']?.toString() ?? tx['type']?.toString() ?? 'Income';
    final dateStr = tx['date']?.toString() ?? '';
    final note = tx['note']?.toString();
    final desc = tx['description']?.toString();
    final method = tx['payment_method']?.toString();
    final date = DateTime.tryParse(dateStr);
    final color = _sourceColor(source);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppTheme.cardDark, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(14)),
            child: Icon(Icons.arrow_upward, color: color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(desc ?? note ?? source, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.w500)),
                const SizedBox(height: 2),
                Text(
                  date != null ? '$source • ${DateFormat('dd MMM yyyy').format(date)}${method != null ? ' • $method' : ''}' : source,
                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                ),
              ],
            ),
          ),
          Text(
            _fmtFull(amount),
            style: const TextStyle(color: AppTheme.mintGreen, fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  double _n(dynamic v) => (v is num) ? v.toDouble() : double.tryParse(v?.toString() ?? '0') ?? 0;
  String _fmtFull(double v) => '₹${NumberFormat('#,##0').format(v)}';
}
