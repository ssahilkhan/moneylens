import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../config/theme.dart';
import '../../../providers/analytics_provider.dart';

class AiInsightsTab extends StatelessWidget {
  const AiInsightsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AnalyticsProvider>();
    final data = provider.aiInsights;
    final insights = (data?['insights'] as List?) ?? [];

    if (provider.isLoadingAi) {
      return const Center(child: CircularProgressIndicator());
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Financial Intelligence', style: TextStyle(color: AppTheme.textPrimary, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          const Text('Automatic observations based on your data', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
          const SizedBox(height: 20),
          if (insights.isEmpty) ...[
            _buildEmptyState(),
          ] else ...[
            ...insights.map((insight) => _buildInsightCard(insight as Map<String, dynamic>)),
            const SizedBox(height: 20),
            _buildActionButtons(context),
          ],
        ],
      ),
    );
  }

  Widget _buildInsightCard(Map<String, dynamic> insight) {
    final type = insight['type']?.toString() ?? '';
    final message = insight['message']?.toString() ?? '';
    final severity = insight['severity']?.toString() ?? 'info';
    final icon = insight['icon']?.toString() ?? 'lightbulb';

    Color bgColor;
    Color iconColor;
    IconData iconData;

    switch (severity) {
      case 'positive':
        bgColor = AppTheme.mintGreen.withValues(alpha: 0.1);
        iconColor = AppTheme.mintGreen;
        break;
      case 'warning':
        bgColor = AppTheme.orange.withValues(alpha: 0.1);
        iconColor = AppTheme.orange;
        break;
      default:
        bgColor = AppTheme.electricBlue.withValues(alpha: 0.1);
        iconColor = AppTheme.electricBlue;
    }

    switch (icon) {
      case 'trending_up': iconData = Icons.trending_up; break;
      case 'trending_down': iconData = Icons.trending_down; break;
      case 'pie_chart': iconData = Icons.pie_chart; break;
      case 'savings': iconData = Icons.savings; break;
      case 'warning': iconData = Icons.warning_amber; break;
      case 'flag': iconData = Icons.flag; break;
      case 'shield': iconData = Icons.shield; break;
      case 'people': iconData = Icons.people; break;
      default: iconData = Icons.lightbulb_outline;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: iconColor.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(12)),
            child: Icon(iconData, color: iconColor, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: bgColor,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        _typeLabel(type),
                        style: TextStyle(color: iconColor, fontSize: 9, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(message, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13, height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Ask AI', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _actionChip(context, Icons.trending_up, 'Why did expenses\nincrease?'),
            _actionChip(context, Icons.savings, 'Where can I\nsave money?'),
            _actionChip(context, Icons.calendar_today, 'How much can I\nsave next month?'),
            _actionChip(context, Icons.people, 'Who spends\nthe most?'),
            _actionChip(context, Icons.flag, 'Goal\nprediction'),
            _actionChip(context, Icons.trending_up, 'Investment\nsuggestions'),
          ],
        ),
      ],
    );
  }

  Widget _actionChip(BuildContext context, IconData icon, String label) {
    return GestureDetector(
      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Navigate to AI Chat: ${label.replaceAll('\n', ' ')}'),
            backgroundColor: AppTheme.cardDark,
          ),
        );
      },
      child: Container(
        width: (MediaQuery.of(context).size.width - 48) / 3,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.cardDark,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
        ),
        child: Column(
          children: [
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                color: AppTheme.electricBlue.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: AppTheme.electricBlue, size: 18),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 10, height: 1.3),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(top: 40),
        child: Column(
          children: [
            Container(
              width: 72, height: 72,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [AppTheme.electricBlue, AppTheme.purple]),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(Icons.auto_awesome, color: Colors.white, size: 32),
            ),
            const SizedBox(height: 20),
            const Text('No insights yet', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16)),
            const SizedBox(height: 8),
            const Text('Add more transactions to get AI-powered insights',
              style: TextStyle(color: AppTheme.textMuted, fontSize: 13)),
          ],
        ),
      ),
    );
  }

  String _typeLabel(String type) {
    switch (type) {
      case 'spending': return 'SPENDING';
      case 'income': return 'INCOME';
      case 'savings': return 'SAVINGS';
      case 'goal': return 'GOAL';
      case 'emergency_fund': return 'EMERGENCY FUND';
      case 'family': return 'FAMILY';
      default: return 'INSIGHT';
    }
  }
}
