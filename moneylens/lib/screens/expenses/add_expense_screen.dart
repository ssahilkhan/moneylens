import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../config/constants.dart';
import '../../models/expense.dart';
import '../../providers/expense_provider.dart';
import '../../providers/family_provider.dart';
import '../../widgets/glass_card.dart';

class AddExpenseScreen extends StatefulWidget {
  const AddExpenseScreen({super.key});

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  String _selectedCategory = 'Food';
  DateTime _selectedDate = DateTime.now();
  bool _isAutoCategorizing = false;
  bool _isSubmitting = false;
  String? _selectedBeneficiary;

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _autoCategorize() async {
    final note = _noteController.text.trim();
    final amount = double.tryParse(_amountController.text.trim()) ?? 0;
    if (note.isEmpty && amount <= 0) return;

    setState(() => _isAutoCategorizing = true);
    final provider = context.read<ExpenseProvider>();
    final category = await provider.categorizeExpense(note, amount);
    if (mounted) {
      setState(() {
        _selectedCategory = category;
        _isAutoCategorizing = false;
      });
    }
  }

  Future<void> _submit() async {
    final amountText = _amountController.text.trim();
    final amount = double.tryParse(amountText);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid amount')),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    final familyProvider = context.read<FamilyProvider>();
    final beneficiaryName = _selectedBeneficiary != null
        ? familyProvider.memberById(_selectedBeneficiary!)?.name
        : null;

    final expense = Expense(
      userId: '',
      amount: amount,
      category: _selectedCategory,
      date: _selectedDate,
      note: _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
      beneficiary: beneficiaryName ?? 'Self',
    );

    try {
      await context.read<ExpenseProvider>().addExpense(expense);
      if (mounted) {
        _amountController.clear();
        _noteController.clear();
        setState(() {
          _selectedCategory = 'Food';
          _selectedDate = DateTime.now();
          _isSubmitting = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Expense added!'),
            backgroundColor: AppTheme.mintGreen,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Add Expense',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Track where your money goes',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
            ),
            const SizedBox(height: 32),
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Amount',
                    style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _amountController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                    decoration: const InputDecoration(
                      prefixText: '₹ ',
                      prefixStyle: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                      hintText: '0',
                      hintStyle: TextStyle(color: AppTheme.textMuted),
                      border: InputBorder.none,
                      filled: false,
                    ),
                    onChanged: (_) => _autoCategorize(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Note',
                    style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _noteController,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 16,
                    ),
                    decoration: const InputDecoration(
                      hintText: 'e.g. Burger King, Swiggy order',
                      hintStyle: TextStyle(color: AppTheme.textMuted),
                      border: InputBorder.none,
                      filled: false,
                    ),
                    onChanged: (_) => _autoCategorize(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Category',
                        style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                      ),
                      if (_isAutoCategorizing)
                        const SizedBox(
                          height: 16,
                          width: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: AppConstants.expenseCategories.map((cat) {
                      final isSelected = _selectedCategory == cat;
                      final emoji = AppConstants.categoryEmojis[cat] ?? '';
                      return GestureDetector(
                        onTap: () => setState(() => _selectedCategory = cat),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppTheme.electricBlue.withOpacity(0.2)
                                : AppTheme.cardLight,
                            borderRadius: BorderRadius.circular(12),
                            border: isSelected
                                ? Border.all(color: AppTheme.electricBlue)
                                : Border.all(color: Colors.transparent),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(emoji, style: const TextStyle(fontSize: 16)),
                              const SizedBox(width: 6),
                              Text(
                                cat,
                                style: TextStyle(
                                  color: isSelected
                                      ? AppTheme.electricBlue
                                      : AppTheme.textSecondary,
                                  fontSize: 13,
                                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Paid For', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
                  const SizedBox(height: 8),
                  Consumer<FamilyProvider>(
                    builder: (ctx, fp, _) {
                      final members = fp.members.where((m) => m.status == 'active').toList();
                      return Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text('Self'),
                            selected: _selectedBeneficiary == null,
                            onSelected: (_) => setState(() => _selectedBeneficiary = null),
                            selectedColor: AppTheme.electricBlue.withOpacity(0.2),
                            labelStyle: TextStyle(
                              color: _selectedBeneficiary == null ? AppTheme.electricBlue : AppTheme.textSecondary,
                              fontSize: 12,
                            ),
                            backgroundColor: AppTheme.cardLight,
                            side: BorderSide.none,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          ...members.map((m) => ChoiceChip(
                            label: Text(m.name),
                            selected: _selectedBeneficiary == m.id,
                            onSelected: (_) => setState(() => _selectedBeneficiary = m.id),
                            selectedColor: AppTheme.electricBlue.withOpacity(0.2),
                            labelStyle: TextStyle(
                              color: _selectedBeneficiary == m.id ? AppTheme.electricBlue : AppTheme.textSecondary,
                              fontSize: 12,
                            ),
                            backgroundColor: AppTheme.cardLight,
                            side: BorderSide.none,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            avatar: Container(
                              width: 20, height: 20,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(colors: [AppTheme.electricBlue, AppTheme.purple]),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Center(child: Text(m.name[0].toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold))),
                            ),
                          )),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            GlassCard(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Date',
                    style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                  ),
                  GestureDetector(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _selectedDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now(),
                        builder: (context, child) => Theme(
                          data: Theme.of(context).copyWith(
                            datePickerTheme: DatePickerThemeData(
                              backgroundColor: AppTheme.cardDark,
                              surfaceTintColor: Colors.transparent,
                            ),
                          ),
                          child: child!,
                        ),
                      );
                      if (picked != null) setState(() => _selectedDate = picked);
                    },
                    child: Text(
                      '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                      style: const TextStyle(
                        color: AppTheme.electricBlue,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _submit,
                child: _isSubmitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Add Expense'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
