import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../config/theme.dart';
import '../../../providers/family_provider.dart';
import '../../../widgets/glass_card.dart';
import '../../family/family_dashboard_screen.dart';
import '../../family/family_goals_screen.dart';
import '../../family/shared_expenses_screen.dart';
import '../../family/shared_income_screen.dart';
import '../../family/family_timeline_screen.dart';
import '../../family/family_management_screen.dart';

class FamilyTab extends StatelessWidget {
  const FamilyTab({super.key});

  @override
  Widget build(BuildContext context) {
    final familyProvider = context.watch<FamilyProvider>();
    final members = familyProvider.members;
    final analytics = familyProvider.analyticsData;
    final dash = familyProvider.dashboardData;

    if (familyProvider.isLoading && members.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (members.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.people_outline, size: 48, color: AppTheme.textMuted),
            const SizedBox(height: 12),
            const Text('No family members', style: TextStyle(color: AppTheme.textSecondary)),
            const SizedBox(height: 4),
            const Text('Add members to see family analytics', style: TextStyle(color: AppTheme.textMuted, fontSize: 12)),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FamilyManagementScreen())),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Member'),
            ),
          ],
        ),
      );
    }

    final totalIncome = dash != null ? _pDouble(dash['total_income']) : 0.0;
    final totalExpenses = dash != null ? _pDouble(dash['total_expenses']) : 0.0;
    final totalSavings = totalIncome - totalExpenses;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSummaryRow(totalIncome, totalExpenses, totalSavings),
          const SizedBox(height: 12),
          _buildQuickLinks(context),
          const SizedBox(height: 12),
          if (analytics != null) _buildAnalyticsCards(analytics),
          const SizedBox(height: 12),
          if (analytics != null && _list(analytics['income_distribution']).isNotEmpty)
            _buildPieChart('Income Distribution', _list(analytics['income_distribution']), AppTheme.mintGreen),
          const SizedBox(height: 12),
          if (analytics != null && _list(analytics['expense_distribution']).isNotEmpty)
            _buildPieChart('Expense Distribution', _list(analytics['expense_distribution']), AppTheme.orange),
          const SizedBox(height: 12),
          if (analytics != null && _list(analytics['savings_distribution']).isNotEmpty)
            _buildPieChart('Savings Distribution', _list(analytics['savings_distribution']), AppTheme.electricBlue),
          const SizedBox(height: 12),
          if (analytics != null && _list(analytics['contribution_chart']).isNotEmpty)
            _buildBarChart('Contributions', _list(analytics['contribution_chart']), AppTheme.purple),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(double income, double expenses, double savings) {
    return Row(
      children: [
        Expanded(child: _summaryCard('Income', income, AppTheme.mintGreen, Icons.arrow_upward)),
        const SizedBox(width: 8),
        Expanded(child: _summaryCard('Expenses', expenses, AppTheme.orange, Icons.arrow_downward)),
        const SizedBox(width: 8),
        Expanded(child: _summaryCard('Savings', savings, AppTheme.electricBlue, Icons.account_balance)),
      ],
    );
  }

  Widget _summaryCard(String label, double amount, Color color, IconData icon) {
    return GlassCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: AppTheme.textMuted, fontSize: 9)),
          const SizedBox(height: 6),
          Text('₹${_fmt(amount)}', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildQuickLinks(BuildContext context) {
    return Row(
      children: [
        Expanded(child: _linkCard(context, 'Dashboard', Icons.dashboard, AppTheme.electricBlue, const FamilyDashboardScreen())),
        const SizedBox(width: 8),
        Expanded(child: _linkCard(context, 'Goals', Icons.flag, AppTheme.mintGreen, const FamilyGoalsScreen())),
        const SizedBox(width: 8),
        Expanded(child: _linkCard(context, 'Expenses', Icons.receipt_long, AppTheme.orange, const SharedExpensesScreen())),
      ],
    );
  }

  Widget _linkCard(BuildContext context, String label, IconData icon, Color color, Widget screen) {
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => screen)),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.cardDark,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(color: AppTheme.textPrimary, fontSize: 11, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }

  Widget _buildAnalyticsCards(Map<String, dynamic> analytics) {
    final highestEarner = analytics['highest_earner'] as Map<String, dynamic>?;
    final highestSpender = analytics['highest_spender'] as Map<String, dynamic>?;
    final highestSaver = analytics['highest_saver'] as Map<String, dynamic>?;
    final topContributor = analytics['most_consistent_contributor'] as Map<String, dynamic>?;
    final mostActive = analytics['most_active_member'] as Map<String, dynamic>?;
    final topCategory = analytics['largest_expense_category'] as Map<String, dynamic>?;

    return Column(
      children: [
        Row(
          children: [
            if (highestEarner != null) Expanded(child: _insightCard('Highest Earner', highestEarner['name']?.toString() ?? '', '₹${_fmt(_pDouble(highestEarner['amount']))}', AppTheme.mintGreen)),
            if (highestEarner != null) const SizedBox(width: 8),
            if (highestSpender != null) Expanded(child: _insightCard('Highest Spender', highestSpender['name']?.toString() ?? '', '₹${_fmt(_pDouble(highestSpender['amount']))}', AppTheme.red)),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            if (highestSaver != null) Expanded(child: _insightCard('Highest Saver', highestSaver['name']?.toString() ?? '', '₹${_fmt(_pDouble(highestSaver['amount']))}', AppTheme.electricBlue)),
            if (highestSaver != null) const SizedBox(width: 8),
            if (topContributor != null) Expanded(child: _insightCard('Top Contributor', topContributor['name']?.toString() ?? '', '₹${_fmt(_pDouble(topContributor['amount']))}', AppTheme.purple)),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            if (mostActive != null) Expanded(child: _insightCard('Most Active', mostActive['name']?.toString() ?? '', '${mostActive['count']} txns', AppTheme.orange)),
            if (mostActive != null) const SizedBox(width: 8),
            if (topCategory != null) Expanded(child: _insightCard('Top Category', topCategory['category']?.toString() ?? '', '₹${_fmt(_pDouble(topCategory['amount']))}', AppTheme.textSecondary)),
          ],
        ),
      ],
    );
  }

  Widget _insightCard(String label, String name, String value, Color color) {
    return GlassCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: AppTheme.textMuted, fontSize: 9)),
          const SizedBox(height: 6),
          Text(name, style: TextStyle(color: AppTheme.textPrimary, fontSize: 13, fontWeight: FontWeight.w600)),
          Text(value, style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildPieChart(String title, List<dynamic> data, Color defaultColor) {
    final colors = [AppTheme.mintGreen, AppTheme.electricBlue, AppTheme.purple, AppTheme.orange, AppTheme.red, AppTheme.textSecondary];
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          SizedBox(
            height: 200,
            child: Row(
              children: [
                Expanded(
                  child: PieChart(
                    PieChartData(
                      sections: data.asMap().entries.map((e) {
                        final item = e.value as Map<String, dynamic>;
                        return PieChartSectionData(
                          value: _pDouble(item['amount']),
                          color: colors[e.key % colors.length],
                          radius: 50,
                          title: '',
                        );
                      }).toList(),
                      sectionsSpace: 2,
                      centerSpaceRadius: 40,
                    ),
                  ),
                ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: data.take(6).toList().asMap().entries.map((e) {
                    final item = e.value as Map<String, dynamic>;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(width: 8, height: 8, decoration: BoxDecoration(color: colors[e.key % colors.length], borderRadius: BorderRadius.circular(2))),
                          const SizedBox(width: 6),
                          Text('${item['name']}', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 11)),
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

  Widget _buildBarChart(String title, List<dynamic> data, Color color) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          SizedBox(
            height: 200,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: data.isNotEmpty ? _pDouble(data.map((e) => (e as Map)['amount']).reduce((a, b) => _pDouble(a) > _pDouble(b) ? a : b)) * 1.2 : 1,
                barGroups: data.asMap().entries.map((e) {
                  final item = e.value as Map<String, dynamic>;
                  return BarChartGroupData(
                    x: e.key,
                    barRods: [
                      BarChartRodData(toY: _pDouble(item['amount']), color: color, width: 20, borderRadius: BorderRadius.circular(4)),
                    ],
                  );
                }).toList(),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx < 0 || idx >= data.length) return const SizedBox();
                        final name = (data[idx] as Map<String, dynamic>)['name']?.toString() ?? '';
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(name.length > 6 ? '${name.substring(0, 6)}..' : name, style: const TextStyle(color: AppTheme.textMuted, fontSize: 9)),
                        );
                      },
                    ),
                  ),
                ),
                gridData: const FlGridData(show: false),
              ),
            ),
          ),
        ],
      ),
    );
  }

  double _pDouble(dynamic v) {
    if (v == null) return 0;
    if (v is double) return v;
    if (v is int) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0;
  }

  List<dynamic> _list(dynamic v) => v is List ? v : [];

  String _fmt(double v) => v >= 100000 ? '${(v / 100000).toStringAsFixed(1)}L' : v >= 1000 ? '${(v / 1000).toStringAsFixed(1)}K' : v.toStringAsFixed(0);
}
