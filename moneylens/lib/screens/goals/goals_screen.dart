import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../models/goal.dart';
import '../../providers/goal_provider.dart';
import '../../services/pdf_service.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/circular_progress.dart';
import 'add_goal_screen.dart';
import 'goal_detail_screen.dart';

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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Financial Goals',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.picture_as_pdf, color: AppTheme.mintGreen),
                  tooltip: 'Export PDF',
                  onPressed: () async {
                    final provider = context.read<GoalProvider>();
                    if (provider.goals.isNotEmpty) {
                      try {
                        if (provider.goals.first.id != null) await PdfService().goalReport(provider.goals.first.id!);
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Error: $e'), backgroundColor: AppTheme.red),
                          );
                        }
                      }
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Save smarter with AI-powered goal tracking',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
            ),
            const SizedBox(height: 20),
            if (provider.goals.isEmpty)
              _buildEmptyState()
            else
              ...provider.goals.map((goal) => _buildGoalCard(goal, provider)),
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

  Widget _buildEmptyState() {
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

  Widget _buildGoalCard(Goal goal, GoalProvider provider) {
    final progress = goal.targetAmount > 0
        ? (goal.currentAmount / goal.targetAmount)
        : 0.0;
    final remaining = goal.remainingTime;
    final insight = provider.aiInsights[goal.id];

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child:       GlassCardTappable(
        onTap: () {
          provider.getGoalInsight(goal);
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => GoalDetailScreen(goal: goal)),
          );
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
                  if (insight != null && insight.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        insight,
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
                  onPressed: () => provider.deleteGoal(goal.id!),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

}

class _GoalDetailSheet extends StatefulWidget {
  final Goal goal;
  final double progress;
  const _GoalDetailSheet({required this.goal, required this.progress});

  @override
  State<_GoalDetailSheet> createState() => _GoalDetailSheetState();
}

class _GoalDetailSheetState extends State<_GoalDetailSheet> {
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
    final goal = widget.goal;
    final progress = widget.progress;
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
          _detailRow('Target', '₹${goal.targetAmount.toStringAsFixed(0)}'),
          _detailRow('Saved', '₹${goal.currentAmount.toStringAsFixed(0)}'),
          _detailRow('Remaining', '₹${(goal.targetAmount - goal.currentAmount).toStringAsFixed(0)}'),
          if (goal.deadline != null)
            _detailRow('Deadline', '${goal.deadline!.day}/${goal.deadline!.month}/${goal.deadline!.year}'),
          if (goal.deadlineTime != null)
            _detailRow('Time', goal.deadlineTime!),
          if (goal.monthlyTarget > 0)
            _detailRow('Monthly target', '₹${goal.monthlyTarget.toStringAsFixed(0)}'),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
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