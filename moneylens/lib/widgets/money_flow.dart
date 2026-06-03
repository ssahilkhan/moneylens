import 'package:flutter/material.dart';
import '../config/theme.dart';

class MoneyFlowWidget extends StatelessWidget {
  final Map<String, double> incomeSources;
  final Map<String, double> expenseCategories;
  final double totalIncome;
  final double totalExpenses;

  const MoneyFlowWidget({
    super.key,
    required this.incomeSources,
    required this.expenseCategories,
    required this.totalIncome,
    required this.totalExpenses,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _FlowNode(
          label: 'Income',
          amount: totalIncome,
          color: AppTheme.mintGreen,
          icon: Icons.arrow_downward,
        ),
        _FlowDivider(),
        ...expenseCategories.entries.map((e) => _FlowNode(
          label: e.key,
          amount: e.value,
          color: AppTheme.red.withOpacity(0.7),
          icon: Icons.arrow_upward,
          isExpense: true,
        )),
        _FlowDivider(),
        _FlowNode(
          label: 'Savings',
          amount: totalIncome - totalExpenses,
          color: totalIncome - totalExpenses >= 0
              ? AppTheme.mintGreen
              : AppTheme.red,
          icon: totalIncome - totalExpenses >= 0
              ? Icons.savings
              : Icons.warning,
          isExpense: false,
        ),
      ],
    );
  }
}

class _FlowNode extends StatelessWidget {
  final String label;
  final double amount;
  final Color color;
  final IconData icon;
  final bool isExpense;

  const _FlowNode({
    required this.label,
    required this.amount,
    required this.color,
    required this.icon,
    this.isExpense = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 14,
              ),
            ),
          ),
          Text(
            '₹${amount.toStringAsFixed(0)}',
            style: TextStyle(
              color: isExpense ? AppTheme.textSecondary : color,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _FlowDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      height: 1,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.transparent,
            AppTheme.textMuted.withOpacity(0.3),
            Colors.transparent,
          ],
        ),
      ),
    );
  }
}
