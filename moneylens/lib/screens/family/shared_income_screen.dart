import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../config/theme.dart';
import '../../providers/family_provider.dart';
import '../../models/family_shared_income.dart';
import '../../widgets/glass_card.dart';

class SharedIncomeScreen extends StatefulWidget {
  const SharedIncomeScreen({super.key});

  @override
  State<SharedIncomeScreen> createState() => _SharedIncomeScreenState();
}

class _SharedIncomeScreenState extends State<SharedIncomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FamilyProvider>().loadSharedIncome();
      context.read<FamilyProvider>().loadMembers();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FamilyProvider>();
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Shared Income')),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppTheme.mintGreen,
        onPressed: () => _showAddDialog(),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: RefreshIndicator(
        onRefresh: () => provider.loadSharedIncome(),
        child: provider.isLoading && provider.sharedIncome.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : provider.sharedIncome.isEmpty
                ? Center(
                    child: GlassCard(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.account_balance_wallet, color: AppTheme.textMuted, size: 48),
                          const SizedBox(height: 16),
                          const Text('No shared income yet', style: TextStyle(color: AppTheme.textSecondary, fontSize: 16)),
                          const SizedBox(height: 8),
                          const Text('Track family earnings from all sources', style: TextStyle(color: AppTheme.textMuted, fontSize: 13)),
                          const SizedBox(height: 20),
                          ElevatedButton.icon(
                            onPressed: () => _showAddDialog(),
                            icon: const Icon(Icons.add),
                            label: const Text('Add Income'),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(20),
                    itemCount: provider.sharedIncome.length,
                    itemBuilder: (ctx, i) => _buildIncomeCard(provider.sharedIncome[i]),
                  ),
      ),
    );
  }

  Widget _buildIncomeCard(FamilySharedIncome income) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    color: AppTheme.mintGreen.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.arrow_upward, color: AppTheme.mintGreen, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(income.sourceName, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
                      Text(income.category, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                    ],
                  ),
                ),
                Text('₹${_fmt(income.amount)}', style: const TextStyle(color: AppTheme.mintGreen, fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.person, size: 14, color: AppTheme.textMuted),
                const SizedBox(width: 4),
                Text('Received by: ', style: const TextStyle(color: AppTheme.textMuted, fontSize: 12)),
                Text(income.receivedByName ?? 'Unknown', style: const TextStyle(color: AppTheme.mintGreen, fontSize: 12, fontWeight: FontWeight.w600)),
                const Spacer(),
                Icon(Icons.calendar_today, size: 14, color: AppTheme.textMuted),
                const SizedBox(width: 4),
                Text(DateFormat('MMM dd, yyyy').format(income.date), style: const TextStyle(color: AppTheme.textMuted, fontSize: 12)),
              ],
            ),
            if (income.notes != null && income.notes!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(income.notes!, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
            ],
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 16, color: AppTheme.textMuted),
                  onPressed: () => _showEditDialog(income),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 16, color: AppTheme.red),
                  onPressed: () => _confirmDelete(income),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showAddDialog() {
    final sourceCtl = TextEditingController();
    final amountCtl = TextEditingController();
    final notesCtl = TextEditingController();
    final provider = context.read<FamilyProvider>();
    String selectedCategory = 'Other';
    String? selectedReceiver;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          backgroundColor: AppTheme.cardDark,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Add Shared Income', style: TextStyle(color: AppTheme.textPrimary)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: sourceCtl,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Source Name', labelStyle: TextStyle(color: AppTheme.textSecondary)),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountCtl,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Amount (₹)', labelStyle: TextStyle(color: AppTheme.textSecondary), prefixText: '₹ '),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedReceiver,
                  dropdownColor: AppTheme.cardDark,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Received By', labelStyle: TextStyle(color: AppTheme.textSecondary)),
                  items: provider.members.where((m) => m.status == 'active').map((m) =>
                    DropdownMenuItem(value: m.id, child: Text(m.name))
                  ).toList(),
                  onChanged: (v) => setState(() => selectedReceiver = v),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedCategory,
                  dropdownColor: AppTheme.cardDark,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Category', labelStyle: TextStyle(color: AppTheme.textSecondary)),
                  items: ['Salary', 'Business', 'Freelance', 'Rental', 'Investment', 'Other'].map((c) =>
                    DropdownMenuItem(value: c, child: Text(c))
                  ).toList(),
                  onChanged: (v) => setState(() => selectedCategory = v ?? 'Other'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notesCtl,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Notes', labelStyle: TextStyle(color: AppTheme.textSecondary)),
                  maxLines: 2,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: AppTheme.textSecondary))),
            ElevatedButton(
              onPressed: () {
                final source = sourceCtl.text.trim();
                final amount = double.tryParse(amountCtl.text.trim());
                if (source.isEmpty || amount == null || amount <= 0) return;
                provider.addSharedIncome({
                  'source_name': source,
                  'amount': amount,
                  'received_by': selectedReceiver,
                  'category': selectedCategory,
                  'notes': notesCtl.text.trim().isNotEmpty ? notesCtl.text.trim() : null,
                });
                Navigator.pop(ctx);
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditDialog(FamilySharedIncome income) {
    final sourceCtl = TextEditingController(text: income.sourceName);
    final amountCtl = TextEditingController(text: income.amount.toString());
    final notesCtl = TextEditingController(text: income.notes ?? '');
    final provider = context.read<FamilyProvider>();
    String selectedCategory = income.category;
    String? selectedReceiver = income.receivedBy;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          backgroundColor: AppTheme.cardDark,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Edit Shared Income', style: TextStyle(color: AppTheme.textPrimary)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: sourceCtl, style: const TextStyle(color: AppTheme.textPrimary), decoration: const InputDecoration(labelText: 'Source Name')),
                const SizedBox(height: 12),
                TextField(controller: amountCtl, keyboardType: TextInputType.number, style: const TextStyle(color: AppTheme.textPrimary), decoration: const InputDecoration(labelText: 'Amount (₹)')),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedReceiver,
                  dropdownColor: AppTheme.cardDark,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Received By'),
                  items: provider.members.map((m) => DropdownMenuItem(value: m.id, child: Text(m.name))).toList(),
                  onChanged: (v) => setState(() => selectedReceiver = v),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedCategory,
                  dropdownColor: AppTheme.cardDark,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: ['Salary', 'Business', 'Freelance', 'Rental', 'Investment', 'Other'].map((c) =>
                    DropdownMenuItem(value: c, child: Text(c))
                  ).toList(),
                  onChanged: (v) => setState(() => selectedCategory = v ?? 'Other'),
                ),
                const SizedBox(height: 12),
                TextField(controller: notesCtl, style: const TextStyle(color: AppTheme.textPrimary), decoration: const InputDecoration(labelText: 'Notes'), maxLines: 2),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                final source = sourceCtl.text.trim();
                final amount = double.tryParse(amountCtl.text.trim());
                if (source.isEmpty || amount == null || amount <= 0) return;
                provider.updateSharedIncome(income.id!, {
                  'source_name': source,
                  'amount': amount,
                  'received_by': selectedReceiver,
                  'category': selectedCategory,
                  'notes': notesCtl.text.trim().isNotEmpty ? notesCtl.text.trim() : null,
                });
                Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(FamilySharedIncome income) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete', style: TextStyle(color: AppTheme.textPrimary)),
        content: Text('Delete "${income.sourceName}"?', style: TextStyle(color: AppTheme.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () { context.read<FamilyProvider>().deleteSharedIncome(income.id!); Navigator.pop(ctx); },
            child: const Text('Delete', style: TextStyle(color: AppTheme.red)),
          ),
        ],
      ),
    );
  }

  String _fmt(double v) => v >= 100000 ? '${(v / 100000).toStringAsFixed(1)}L' : v.toStringAsFixed(0);
}
