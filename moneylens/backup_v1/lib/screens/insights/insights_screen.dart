import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../config/theme.dart';
import '../../models/expense.dart';
import '../../providers/expense_provider.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/ai_insight_card.dart';
import 'ai_chat_screen.dart';

class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final byCategory = provider.spendingByCategory;
    final total = provider.totalSpending;
    final sorted = byCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final monthlyData = _groupByMonth(provider.expenses);
    final currentMonth = DateFormat('MMM').format(DateTime.now());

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
                  'AI Insights',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AiChatScreen()),
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.electricBlue.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.chat,
                      color: AppTheme.electricBlue,
                      size: 22,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Understand your money better',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
            ),
            const SizedBox(height: 20),
            _buildAiAnalyzeCard(context, provider),
            const SizedBox(height: 20),

            if (sorted.isNotEmpty) ...[
              _buildPieChart(sorted, total),
              const SizedBox(height: 20),
            ],

            if (monthlyData.isNotEmpty) ...[
              _buildMonthlyTrend(monthlyData, currentMonth),
              const SizedBox(height: 20),
            ],

            if (sorted.isNotEmpty) ...[
              _buildCategoryBreakdown(sorted, total),
              const SizedBox(height: 20),
            ],

            _buildSpendingTimeline(provider),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Map<String, double> _groupByMonth(List<Expense> expenses) {
    final map = <String, double>{};
    for (final e in expenses) {
      final key = DateFormat('MMM yy').format(e.date);
      map[key] = (map[key] ?? 0) + e.amount;
    }
    final sortedKeys = map.keys.toList()..sort((a, b) {
      final da = DateFormat('MMM yy').parse(a);
      final db = DateFormat('MMM yy').parse(b);
      return da.compareTo(db);
    });
    return {for (final k in sortedKeys) k: map[k]!};
  }

  Widget _buildAiAnalyzeCard(BuildContext context, ExpenseProvider provider) {
    if (provider.isAnalyzing) {
      return const GlassCard(
        child: Row(
          children: [
            SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 12),
            Text('Analyzing...', style: TextStyle(color: AppTheme.textSecondary)),
          ],
        ),
      );
    }

    if (provider.aiInsight != null) {
      return AiInsightCard(
        insight: provider.aiInsight!,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AiChatScreen()),
        ),
      );
    }

    return GlassCardTappable(
      onTap: () => provider.analyzeSpending(),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppTheme.electricBlue, AppTheme.purple],
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.auto_awesome, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Text(
              'Tap to analyze your spending with AI',
              style: TextStyle(color: AppTheme.textPrimary, fontSize: 14),
            ),
          ),
          const Icon(Icons.chevron_right, color: AppTheme.textMuted),
        ],
      ),
    );
  }

  Widget _buildPieChart(List<MapEntry<String, double>> sorted, double total) {
    final colors = [
      AppTheme.orange,
      AppTheme.electricBlue,
      AppTheme.purple,
      AppTheme.mintGreen,
      AppTheme.red,
      AppTheme.textMuted,
    ];

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Spending Distribution',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '₹${total.toStringAsFixed(0)} total',
                style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 220,
            child: Row(
              children: [
                Expanded(
                  child: PieChart(
                    PieChartData(
                      sections: sorted.take(6).toList().asMap().entries.map((e) {
                        final percentage = total > 0 ? (e.value.value / total) * 100 : 0.0;
                        return PieChartSectionData(
                          value: e.value.value,
                          color: colors[e.key % colors.length],
                          radius: percentage > 20 ? 65 : 50,
                          title: '${percentage.toStringAsFixed(0)}%',
                          titleStyle: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        );
                      }).toList(),
                      sectionsSpace: 2,
                      centerSpaceRadius: 45,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: sorted.take(6).toList().asMap().entries.map((e) {
                    final percentage = total > 0 ? (e.value.value / total) * 100 : 0.0;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: colors[e.key % colors.length],
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${e.value.key} (${percentage.toStringAsFixed(0)}%)',
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthlyTrend(Map<String, double> monthlyData, String currentMonth) {
    final entries = monthlyData.entries.toList();
    final maxAmount = entries.fold<double>(0, (m, e) => e.value > m ? e.value : m);

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Monthly Trend',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                currentMonth,
                style: const TextStyle(color: AppTheme.electricBlue, fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 180,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: maxAmount * 1.2,
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      return BarTooltipItem(
                        '₹${rod.toY.toStringAsFixed(0)}',
                        const TextStyle(color: Colors.white, fontSize: 12),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx < 0 || idx >= entries.length) return const SizedBox();
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            entries[idx].key.split(' ').first,
                            style: const TextStyle(color: AppTheme.textMuted, fontSize: 10),
                          ),
                        );
                      },
                      reservedSize: 28,
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                ),
                borderData: FlBorderData(show: false),
                barGroups: entries.asMap().entries.map((e) {
                  return BarChartGroupData(
                    x: e.key,
                    barRods: [
                      BarChartRodData(
                        toY: e.value.value,
                        color: AppTheme.electricBlue,
                        width: 20,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                        backDrawRodData: BackgroundBarChartRodData(
                          show: true,
                          toY: maxAmount * 1.2,
                          color: AppTheme.cardLight,
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryBreakdown(List<MapEntry<String, double>> sorted, double total) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Category Breakdown',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          ...sorted.map((entry) {
            final percentage = total > 0 ? (entry.value / total) * 100 : 0.0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        entry.key,
                        style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14),
                      ),
                      Text(
                        '₹${entry.value.toStringAsFixed(0)} (${percentage.toStringAsFixed(1)}%)',
                        style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: percentage / 100,
                      backgroundColor: AppTheme.cardLight,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        _getCategoryColor(entry.key),
                      ),
                      minHeight: 6,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildSpendingTimeline(ExpenseProvider provider) {
    final expenses = provider.expenses.take(10).toList();
    if (expenses.isEmpty) return const SizedBox();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Recent Activity',
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        ...expenses.map((e) {
          final emoji = _getEmoji(e.category);
          final isIncome = e.category == 'Salary';
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.cardDark,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Text(emoji, style: const TextStyle(fontSize: 20)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        e.note ?? e.category,
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        '${e.category} • ${e.date.day}/${e.date.month}',
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${isIncome ? '+' : '-'}₹${e.amount.toStringAsFixed(0)}',
                  style: TextStyle(
                    color: isIncome ? AppTheme.mintGreen : AppTheme.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'Food': return AppTheme.orange;
      case 'Travel': return AppTheme.electricBlue;
      case 'Shopping': return AppTheme.purple;
      case 'Bills': return AppTheme.red;
      case 'Entertainment': return AppTheme.mintGreen;
      case 'Healthcare': return AppTheme.orange;
      case 'Education': return AppTheme.electricBlue;
      case 'Rent': return AppTheme.purple;
      default: return AppTheme.textSecondary;
    }
  }

  String _getEmoji(String category) {
    switch (category) {
      case 'Food': return '🍔';
      case 'Travel': return '🚗';
      case 'Shopping': return '🛍️';
      case 'Bills': return '📄';
      case 'Entertainment': return '🎬';
      case 'Healthcare': return '🏥';
      case 'Education': return '📚';
      case 'Rent': return '🏠';
      case 'Salary': return '💰';
      case 'Investment': return '📈';
      default: return '📦';
    }
  }
}