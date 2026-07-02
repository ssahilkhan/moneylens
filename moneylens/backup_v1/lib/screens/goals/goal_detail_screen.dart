import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../config/theme.dart';
import '../../models/goal.dart';
import '../../providers/goal_provider.dart';
import '../../services/api_service.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/circular_progress.dart';

class GoalDetailScreen extends StatefulWidget {
  final Goal goal;
  const GoalDetailScreen({super.key, required this.goal});

  @override
  State<GoalDetailScreen> createState() => _GoalDetailScreenState();
}

class _GoalDetailScreenState extends State<GoalDetailScreen> {
  final _amountCtl = TextEditingController();
  final _noteCtl = TextEditingController();

  Future<void> _addContribution() async {
    final amount = double.tryParse(_amountCtl.text);
    if (amount == null || amount <= 0) return;
    try {
      final api = ApiService();
      await api.post('/goals/${widget.goal.id}/contribute', {
        'amount': amount,
        'note': _noteCtl.text,
      });
      if (mounted) {
        context.read<GoalProvider>().loadGoals();
        Navigator.pop(context);
      }
    } catch (_) {}
  }

  Future<void> _showAddContributionDialog() async {
    _amountCtl.clear();
    _noteCtl.clear();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Add Contribution', style: TextStyle(color: AppTheme.textPrimary)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _amountCtl,
              keyboardType: TextInputType.number,
              style: const TextStyle(color: AppTheme.textPrimary),
              decoration: const InputDecoration(labelText: 'Amount', prefixText: '₹ ', labelStyle: TextStyle(color: AppTheme.textSecondary)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteCtl,
              style: const TextStyle(color: AppTheme.textPrimary),
              decoration: const InputDecoration(labelText: 'Note (optional)', labelStyle: TextStyle(color: AppTheme.textSecondary)),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(onPressed: _addContribution, child: const Text('Add')),
        ],
      ),
    );
  }

  Future<void> _deleteGoal() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardDark,
        title: const Text('Delete Goal', style: TextStyle(color: AppTheme.textPrimary)),
        content: const Text('Are you sure? This cannot be undone.', style: TextStyle(color: AppTheme.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: AppTheme.red)),
          ),
        ],
      ),
    );
    if (confirmed == true && widget.goal.id != null && mounted) {
      try {
        await context.read<GoalProvider>().deleteGoal(widget.goal.id!);
        if (mounted) Navigator.pop(context);
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    final goal = widget.goal;
    final progress = goal.progress;
    final remaining = goal.targetAmount - goal.currentAmount;
    final pct = (progress * 100).toStringAsFixed(1);

    String healthText;
    Color healthColor;
    if (progress >= 0.75) {
      healthText = 'Excellent';
      healthColor = AppTheme.mintGreen;
    } else if (progress >= 0.5) {
      healthText = 'On Track';
      healthColor = AppTheme.electricBlue;
    } else if (progress >= 0.25) {
      healthText = 'At Risk';
      healthColor = AppTheme.orange;
    } else {
      healthText = 'Critical';
      healthColor = AppTheme.red;
    }

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text(goal.title),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline, color: AppTheme.red),
            onPressed: _deleteGoal,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GlassCard(
              height: 220,
              child: Stack(
                children: [
                  Positioned(
                    right: -30,
                    top: -30,
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(colors: [
                          healthColor.withOpacity(0.2),
                          Colors.transparent,
                        ]),
                      ),
                    ),
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(goal.emoji ?? '🎯', style: const TextStyle(fontSize: 40)),
                      const SizedBox(height: 12),
                      Text(
                        '₹${goal.currentAmount.toStringAsFixed(0)}',
                        style: const TextStyle(color: AppTheme.textPrimary, fontSize: 36, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'of ₹${goal.targetAmount.toStringAsFixed(0)}',
                        style: const TextStyle(color: AppTheme.textSecondary, fontSize: 16),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: healthColor.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '$pct% - $healthText',
                          style: TextStyle(color: healthColor, fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: GlassCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        const Text('Remaining', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                        const SizedBox(height: 4),
                        Text('₹${remaining.toStringAsFixed(0)}', style: const TextStyle(color: AppTheme.orange, fontSize: 18, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GlassCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        const Text('Monthly Target', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                        const SizedBox(height: 4),
                        Text('₹${goal.monthlyTarget.toStringAsFixed(0)}', style: const TextStyle(color: AppTheme.electricBlue, fontSize: 18, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GlassCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        const Text('Deadline', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                        const SizedBox(height: 4),
                        Text(
                          goal.deadline != null ? DateFormat('MMM dd').format(goal.deadline!) : 'No deadline',
                          style: const TextStyle(color: AppTheme.purple, fontSize: 14, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            if (goal.remainingTime.isNotEmpty) ...[
              const SizedBox(height: 16),
              GlassCard(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    const Icon(Icons.timer_outlined, color: AppTheme.textSecondary, size: 20),
                    const SizedBox(width: 10),
                    Text(goal.remainingTime, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 15)),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _showAddContributionDialog,
                icon: const Icon(Icons.add),
                label: const Text('Add Contribution'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
