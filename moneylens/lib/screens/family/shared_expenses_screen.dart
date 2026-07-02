import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../config/theme.dart';
import '../../providers/family_provider.dart';
import '../../models/family_shared_expense.dart';
import '../../widgets/glass_card.dart';

class SharedExpensesScreen extends StatefulWidget {
  const SharedExpensesScreen({super.key});

  @override
  State<SharedExpensesScreen> createState() => _SharedExpensesScreenState();
}

class _SharedExpensesScreenState extends State<SharedExpensesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FamilyProvider>().loadSharedExpenses();
      context.read<FamilyProvider>().loadMembers();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FamilyProvider>();
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Shared Expenses')),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppTheme.orange,
        onPressed: () => _showAddDialog(),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: RefreshIndicator(
        onRefresh: () => provider.loadSharedExpenses(),
        child: provider.isLoading && provider.sharedExpenses.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : provider.sharedExpenses.isEmpty
                ? Center(
                    child: GlassCard(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.receipt_long, color: AppTheme.textMuted, size: 48),
                          const SizedBox(height: 16),
                          const Text('No shared expenses yet', style: TextStyle(color: AppTheme.textSecondary, fontSize: 16)),
                          const SizedBox(height: 8),
                          const Text('Track expenses that affect multiple family members', style: TextStyle(color: AppTheme.textMuted, fontSize: 13)),
                          const SizedBox(height: 20),
                          ElevatedButton.icon(
                            onPressed: () => _showAddDialog(),
                            icon: const Icon(Icons.add),
                            label: const Text('Add Expense'),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(20),
                    itemCount: provider.sharedExpenses.length,
                    itemBuilder: (ctx, i) => _buildExpenseCard(provider.sharedExpenses[i]),
                  ),
      ),
    );
  }

  Widget _buildExpenseCard(FamilySharedExpense expense) {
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
                    color: _getCategoryColor(expense.category).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(child: Text(_getCategoryEmoji(expense.category), style: const TextStyle(fontSize: 18))),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(expense.expenseName, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
                      Text(expense.category, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                    ],
                  ),
                ),
                Text('₹${_fmt(expense.amount)}', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.person, size: 14, color: AppTheme.textMuted),
                const SizedBox(width: 4),
                Text('Paid by: ', style: const TextStyle(color: AppTheme.textMuted, fontSize: 12)),
                Text(expense.paidByName ?? 'Unknown', style: const TextStyle(color: AppTheme.electricBlue, fontSize: 12, fontWeight: FontWeight.w600)),
                const Spacer(),
                Icon(Icons.calendar_today, size: 14, color: AppTheme.textMuted),
                const SizedBox(width: 4),
                Text(DateFormat('MMM dd, yyyy').format(expense.date), style: const TextStyle(color: AppTheme.textMuted, fontSize: 12)),
              ],
            ),
            if (expense.notes != null && expense.notes!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(expense.notes!, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
            ],
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 16, color: AppTheme.textMuted),
                  onPressed: () => _showEditDialog(expense),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 16, color: AppTheme.red),
                  onPressed: () => _confirmDelete(expense),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showAddDialog() {
    final nameCtl = TextEditingController();
    final amountCtl = TextEditingController();
    final notesCtl = TextEditingController();
    final provider = context.read<FamilyProvider>();
    String selectedCategory = 'Other';
    String? selectedPayer;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          backgroundColor: AppTheme.cardDark,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Add Shared Expense', style: TextStyle(color: AppTheme.textPrimary)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtl,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Expense Name', labelStyle: TextStyle(color: AppTheme.textSecondary)),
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
                  value: selectedPayer,
                  dropdownColor: AppTheme.cardDark,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Paid By', labelStyle: TextStyle(color: AppTheme.textSecondary)),
                  items: provider.members.where((m) => m.status == 'active').map((m) =>
                    DropdownMenuItem(value: m.id, child: Text(m.name))
                  ).toList(),
                  onChanged: (v) => setState(() => selectedPayer = v),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedCategory,
                  dropdownColor: AppTheme.cardDark,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Category', labelStyle: TextStyle(color: AppTheme.textSecondary)),
                  items: ['Rent', 'Groceries', 'Electricity', 'Internet', 'School Fees', 'Medical', 'Food', 'Travel', 'Entertainment', 'Other'].map((c) =>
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
                final name = nameCtl.text.trim();
                final amount = double.tryParse(amountCtl.text.trim());
                if (name.isEmpty || amount == null || amount <= 0) return;
                provider.addSharedExpense({
                  'expense_name': name,
                  'amount': amount,
                  'paid_by': selectedPayer,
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

  void _showEditDialog(FamilySharedExpense expense) {
    final nameCtl = TextEditingController(text: expense.expenseName);
    final amountCtl = TextEditingController(text: expense.amount.toString());
    final notesCtl = TextEditingController(text: expense.notes ?? '');
    final provider = context.read<FamilyProvider>();
    String selectedCategory = expense.category;
    String? selectedPayer = expense.paidBy;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          backgroundColor: AppTheme.cardDark,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Edit Shared Expense', style: TextStyle(color: AppTheme.textPrimary)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameCtl, style: const TextStyle(color: AppTheme.textPrimary), decoration: const InputDecoration(labelText: 'Expense Name')),
                const SizedBox(height: 12),
                TextField(controller: amountCtl, keyboardType: TextInputType.number, style: const TextStyle(color: AppTheme.textPrimary), decoration: const InputDecoration(labelText: 'Amount (₹)')),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedPayer,
                  dropdownColor: AppTheme.cardDark,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Paid By'),
                  items: provider.members.map((m) => DropdownMenuItem(value: m.id, child: Text(m.name))).toList(),
                  onChanged: (v) => setState(() => selectedPayer = v),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedCategory,
                  dropdownColor: AppTheme.cardDark,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: ['Rent', 'Groceries', 'Electricity', 'Internet', 'School Fees', 'Medical', 'Other'].map((c) =>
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
                final name = nameCtl.text.trim();
                final amount = double.tryParse(amountCtl.text.trim());
                if (name.isEmpty || amount == null || amount <= 0) return;
                provider.updateSharedExpense(expense.id!, {
                  'expense_name': name,
                  'amount': amount,
                  'paid_by': selectedPayer,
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

  void _confirmDelete(FamilySharedExpense expense) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete', style: TextStyle(color: AppTheme.textPrimary)),
        content: Text('Delete "${expense.expenseName}"?', style: const TextStyle(color: AppTheme.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () { context.read<FamilyProvider>().deleteSharedExpense(expense.id!); Navigator.pop(ctx); },
            child: const Text('Delete', style: TextStyle(color: AppTheme.red)),
          ),
        ],
      ),
    );
  }

  Color _getCategoryColor(String cat) {
    switch (cat) {
      case 'Rent': return AppTheme.purple;
      case 'Groceries': return AppTheme.mintGreen;
      case 'Electricity': return AppTheme.orange;
      case 'Internet': return AppTheme.electricBlue;
      case 'School Fees': return AppTheme.red;
      case 'Medical': return AppTheme.red;
      default: return AppTheme.textSecondary;
    }
  }

  String _getCategoryEmoji(String cat) {
    switch (cat) {
      case 'Rent': return '🏠';
      case 'Groceries': return '🛒';
      case 'Electricity': return '⚡';
      case 'Internet': return '🌐';
      case 'School Fees': return '📚';
      case 'Medical': return '🏥';
      case 'Food': return '🍔';
      case 'Travel': return '🚗';
      case 'Entertainment': return '🎬';
      default: return '📦';
    }
  }

  String _fmt(double v) => v >= 100000 ? '${(v / 100000).toStringAsFixed(1)}L' : v.toStringAsFixed(0);
}
