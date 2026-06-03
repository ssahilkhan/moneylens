import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../models/goal.dart';
import '../../providers/goal_provider.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/circular_progress.dart';
import 'add_goal_screen.dart';

class GoalsScreen extends StatefulWidget {
  const GoalsScreen({super.key});

  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<GoalProvider>();

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Financial Goals',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Save smarter with AI-powered goal tracking',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
            ),
            const SizedBox(height: 20),
            if (provider.goals.isEmpty)
              _buildEmptyState(context)
            else
              ...provider.goals.map((goal) => _buildGoalCard(context, goal)),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AddGoalScreen()),
                ),
                icon: const Icon(Icons.add),
                label: const Text('New Goal'),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return GlassCard(
      child: Column(
        children: [
          const Text('🎯', style: TextStyle(fontSize: 48)),
          const SizedBox(height: 16),
          const Text(
            'No goals yet',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 16),
          ),
          const SizedBox(height: 8),
          const Text(
            'Set your first financial goal',
            style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AddGoalScreen()),
            ),
            icon: const Icon(Icons.add),
            label: const Text('Create Goal'),
          ),
        ],
      ),
    );
  }

  Widget _buildGoalCard(BuildContext context, Goal goal) {
    final progress = goal.targetAmount > 0
        ? (goal.currentAmount / goal.targetAmount)
        : 0.0;
    final remaining = goal.remainingTime;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: GlassCardTappable(
        onTap: () {
          context.read<GoalProvider>().getGoalInsight(goal);
          _showGoalDetail(context, goal, progress);
        },
        child: Row(
          children: [
            CircularProgress(
              progress: progress.clamp(0.0, 1.0),
              size: 70,
              strokeWidth: 6,
              centerText: '${(progress * 100).toInt()}%',
              color: progress >= 1.0
                  ? AppTheme.mintGreen
                  : progress >= 0.5
                      ? AppTheme.electricBlue
                      : AppTheme.orange,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${goal.emoji ?? '🎯'} ${goal.title}',
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '₹${goal.currentAmount.toStringAsFixed(0)} / ₹${goal.targetAmount.toStringAsFixed(0)}',
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 14,
                    ),
                  ),
                  if (remaining.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      remaining,
                      style: TextStyle(
                        color: remaining == 'Deadline passed'
                            ? AppTheme.red
                            : AppTheme.electricBlue,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                  if (context.watch<GoalProvider>().aiInsight != null &&
                      context.read<GoalProvider>().aiInsight!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        context.watch<GoalProvider>().aiInsight!,
                        style: const TextStyle(
                          color: AppTheme.mintGreen,
                          fontSize: 12,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit_outlined, color: AppTheme.electricBlue, size: 20),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => AddGoalScreen(goal: goal)),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: AppTheme.textMuted, size: 20),
                  onPressed: () => context.read<GoalProvider>().deleteGoal(goal.id!),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showGoalDetail(BuildContext context, Goal goal, double progress) {
    final remaining = goal.remainingTime;
    final dt = goal.deadlineDateTime;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          Timer.periodic(const Duration(seconds: 1), (_) {
            if (context.mounted) setModalState(() {});
          });
          final liveRemaining = goal.remainingTime;
          return Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              color: AppTheme.cardDark,
              borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.textMuted,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 24),
                CircularProgress(
                  progress: progress.clamp(0.0, 1.0),
                  size: 100,
                  strokeWidth: 8,
                  centerText: '${(progress * 100).toInt()}%',
                ),
                const SizedBox(height: 20),
                Text(
                  '${goal.emoji ?? '🎯'} ${goal.title}',
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                if (liveRemaining.isNotEmpty)
                  Text(
                    liveRemaining,
                    style: TextStyle(
                      color: liveRemaining == 'Deadline passed'
                          ? AppTheme.red
                          : AppTheme.electricBlue,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                const SizedBox(height: 16),
                _buildDetailRow('Target', '₹${goal.targetAmount.toStringAsFixed(0)}'),
                _buildDetailRow('Saved', '₹${goal.currentAmount.toStringAsFixed(0)}'),
                _buildDetailRow('Remaining', '₹${(goal.targetAmount - goal.currentAmount).toStringAsFixed(0)}'),
                if (goal.deadline != null)
                  _buildDetailRow('Deadline', '${goal.deadline!.day}/${goal.deadline!.month}/${goal.deadline!.year}'),
                if (goal.deadlineTime != null)
                  _buildDetailRow('Time', goal.deadlineTime!),
                if (goal.monthlyTarget > 0)
                  _buildDetailRow('Monthly target', '₹${goal.monthlyTarget.toStringAsFixed(0)}'),
                const SizedBox(height: 20),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 14)),
          Text(value, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}