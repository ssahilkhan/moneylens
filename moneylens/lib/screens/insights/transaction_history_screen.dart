import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../providers/expense_provider.dart';
import '../../services/pdf_service.dart';
import '../../widgets/expense_tile.dart';

class TransactionHistoryScreen extends StatefulWidget {
  const TransactionHistoryScreen({super.key});

  @override
  State<TransactionHistoryScreen> createState() => _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState extends State<TransactionHistoryScreen> {
  final _searchCtl = TextEditingController();
  String? _selectedCategory;
  String _sortBy = 'date';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ExpenseProvider>().loadExpenses();
    });
  }

  @override
  void dispose() {
    _searchCtl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final expenseProvider = context.watch<ExpenseProvider>();
    final allExpenses = expenseProvider.expenses;
    final categories = expenseProvider.spendingByCategory.keys.toList()..sort();

    var filtered = allExpenses.where((e) {
      if (_selectedCategory != null && e.category != _selectedCategory) return false;
      if (_searchCtl.text.isNotEmpty) {
        final q = _searchCtl.text.toLowerCase();
        final matchesNote = e.note?.toLowerCase().contains(q) ?? false;
        final matchesCat = e.category.toLowerCase().contains(q);
        if (!matchesNote && !matchesCat) return false;
      }
      return true;
    }).toList();

    if (_sortBy == 'amount') {
      filtered.sort((a, b) => b.amount.compareTo(a.amount));
    } else {
      filtered.sort((a, b) => b.date.compareTo(a.date));
    }

    final totalAmount = filtered.fold<double>(0, (s, e) => s + e.amount);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Transaction History'),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf, color: AppTheme.mintGreen),
            tooltip: 'Export PDF',
            onPressed: () async {
              try {
                await PdfService().downloadAndShare(
                  '/api/pdf/transactions',
                  'transactions-${DateTime.now().millisecondsSinceEpoch}.pdf',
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
          PopupMenuButton<String>(
            offset: const Offset(0, 48),
            color: AppTheme.cardDark,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            onSelected: (v) => setState(() => _sortBy = v),
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'date', child: Text('Sort by Date', style: TextStyle(color: AppTheme.textPrimary))),
              const PopupMenuItem(value: 'amount', child: Text('Sort by Amount', style: TextStyle(color: AppTheme.textPrimary))),
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: AppTheme.cardDark,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.sort, color: AppTheme.textSecondary, size: 18),
                  const SizedBox(width: 4),
                  Text(_sortBy == 'date' ? 'Date' : 'Amount', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
                ],
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
            child: TextField(
              controller: _searchCtl,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(color: AppTheme.textPrimary),
              decoration: InputDecoration(
                hintText: 'Search by note or category...',
                prefixIcon: const Icon(Icons.search, color: AppTheme.textMuted),
                suffixIcon: _searchCtl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, color: AppTheme.textMuted, size: 18),
                        onPressed: () {
                          _searchCtl.clear();
                          setState(() {});
                        },
                      )
                    : null,
              ),
            ),
          ),
          if (categories.isNotEmpty)
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _filterChip('All', null),
                  ...categories.map((c) => _filterChip(c, c)),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('${filtered.length} transactions', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
                Text('Total: ₹${totalAmount.toStringAsFixed(0)}', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? const Center(child: Text('No transactions found', style: TextStyle(color: AppTheme.textMuted)))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final e = filtered[i];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: ExpenseTile(
                          category: e.category,
                          amount: e.amount,
                          note: e.note,
                          date: e.date,
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String label, String? category) {
    final selected = _selectedCategory == category;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: GestureDetector(
        onTap: () => setState(() => _selectedCategory = selected ? null : category),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppTheme.electricBlue.withOpacity(0.2) : AppTheme.cardLight,
            borderRadius: BorderRadius.circular(20),
            border: selected ? Border.all(color: AppTheme.electricBlue) : null,
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? AppTheme.electricBlue : AppTheme.textSecondary,
              fontSize: 13,
              fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }
}
