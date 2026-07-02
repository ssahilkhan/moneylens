import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../config/theme.dart';
import '../../../providers/analytics_provider.dart';
import '../../../widgets/glass_card.dart';
import '../../../widgets/shimmer_loading.dart';

class OverviewTab extends StatelessWidget {
  const OverviewTab({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AnalyticsProvider>();
    final overview = provider.overview;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildMonthSelector(context, provider),
          const SizedBox(height: 16),
          if (provider.isLoadingOverview)
            ...List.generate(4, (_) => const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: ShimmerCard(height: 140),
            ))
          else if (overview != null) ...[
            _buildSummaryCard(overview),
            const SizedBox(height: 12),
            _buildNetWorthCard(overview),
            const SizedBox(height: 12),
            _buildHealthScoreCard(overview),
            const SizedBox(height: 12),
            _buildCalendarSection(context, provider),
            const SizedBox(height: 12),
            _buildRecentActivity(context, provider),
          ] else
            _buildEmptyState(),
        ],
      ),
    );
  }

  Widget _buildMonthSelector(BuildContext context, AnalyticsProvider provider) {
    final months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: () => provider.previousMonth(),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.cardLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.chevron_left, color: AppTheme.textPrimary, size: 20),
            ),
          ),
          Column(
            children: [
              Text(
                '${months[provider.selectedMonth - 1]} ${provider.selectedYear}',
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Tap ← → to change month',
                style: TextStyle(color: AppTheme.textMuted, fontSize: 11),
              ),
            ],
          ),
          GestureDetector(
            onTap: () => provider.nextMonth(),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.cardLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.chevron_right, color: AppTheme.textPrimary, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(Map<String, dynamic> data) {
    final income = _num(data['income']);
    final expenses = _num(data['expenses']);
    final savings = _num(data['savings']);
    final rate = _num(data['savings_rate']);
    final comp = data['comparison'] as Map<String, dynamic>?;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Financial Summary', style: TextStyle(color: AppTheme.textPrimary, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          _statRow(Icons.arrow_upward, 'Income', income, AppTheme.mintGreen),
          const SizedBox(height: 10),
          _statRow(Icons.arrow_downward, 'Expenses', expenses, AppTheme.red),
          const SizedBox(height: 10),
          const Divider(color: AppTheme.cardLight, height: 1),
          const SizedBox(height: 10),
          _statRow(Icons.account_balance, 'Savings', savings, savings >= 0 ? AppTheme.electricBlue : AppTheme.red),
          const SizedBox(height: 6),
          Row(
            children: [
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: rate >= 20 ? AppTheme.mintGreen.withValues(alpha: 0.15) : AppTheme.orange.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${rate.toStringAsFixed(1)}% Savings Rate',
                  style: TextStyle(
                    color: rate >= 20 ? AppTheme.mintGreen : AppTheme.orange,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (comp != null) ...[
            const SizedBox(height: 12),
            const Divider(color: AppTheme.cardLight, height: 1),
            const SizedBox(height: 10),
            const Text('vs Previous Month', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
            const SizedBox(height: 8),
            Row(
              children: [
                _changeChip('Income', _num(comp['income_change']), true),
                const SizedBox(width: 8),
                _changeChip('Expenses', _num(comp['expense_change']), false),
                const SizedBox(width: 8),
                _changeChip('Savings', _num(comp['savings_change']), true),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _statRow(IconData icon, String label, double amount, Color color) {
    return Row(
      children: [
        Container(
          width: 36, height: 36,
          decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 12),
        Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 14)),
        const Spacer(),
        Text(
          '₹${_format(amount)}',
          style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _changeChip(String label, double change, bool positiveIsGood) {
    final isPositive = change >= 0;
    final good = positiveIsGood ? isPositive : !isPositive;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: AppTheme.cardLight,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(label, style: const TextStyle(color: AppTheme.textMuted, fontSize: 10)),
            const SizedBox(height: 2),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(isPositive ? Icons.arrow_upward : Icons.arrow_downward, color: good ? AppTheme.mintGreen : AppTheme.red, size: 12),
                const SizedBox(width: 2),
                Text(
                  '${change.toStringAsFixed(1)}%',
                  style: TextStyle(color: good ? AppTheme.mintGreen : AppTheme.red, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNetWorthCard(Map<String, dynamic> data) {
    final nw = data['net_worth_components'] as Map<String, dynamic>?;
    final inv = _num(nw?['investments']);
    final ef = _num(nw?['emergency_fund']);
    final cash = _num(nw?['cash_balance']);
    final total = _num(data['net_worth']);

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Net Worth', style: TextStyle(color: AppTheme.textPrimary, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Center(
            child: Text(
              '₹${_format(total)}',
              style: const TextStyle(color: AppTheme.textPrimary, fontSize: 32, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _netWorthItem('Investments', inv, AppTheme.purple),
              const SizedBox(width: 8),
              _netWorthItem('Emergency', ef, AppTheme.orange),
              const SizedBox(width: 8),
              _netWorthItem('Cash', cash, AppTheme.mintGreen),
            ],
          ),
        ],
      ),
    );
  }

  Widget _netWorthItem(String label, double amount, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: AppTheme.cardLight, borderRadius: BorderRadius.circular(12)),
        child: Column(
          children: [
            Text('₹${_format(amount)}', style: TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(color: AppTheme.textMuted, fontSize: 10)),
          ],
        ),
      ),
    );
  }

  Widget _buildHealthScoreCard(Map<String, dynamic> data) {
    final score = _num(data['health_score']).toInt();
    final label = data['health_label']?.toString() ?? 'N/A';

    Color scoreColor;
    if (score >= 80) scoreColor = AppTheme.mintGreen;
    else if (score >= 60) scoreColor = AppTheme.electricBlue;
    else scoreColor = AppTheme.red;

    return GlassCard(
      child: Row(
        children: [
          SizedBox(
            width: 80, height: 80,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 80, height: 80,
                  child: CircularProgressIndicator(
                    value: score / 100,
                    strokeWidth: 6,
                    backgroundColor: AppTheme.cardLight,
                    valueColor: AlwaysStoppedAnimation<Color>(scoreColor),
                  ),
                ),
                Text('$score', style: TextStyle(color: AppTheme.textPrimary, fontSize: 22, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Financial Health', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(label, style: TextStyle(color: scoreColor, fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(
                  'Based on savings rate, expense stability, goals, and emergency fund.',
                  style: TextStyle(color: AppTheme.textMuted, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalendarSection(BuildContext context, AnalyticsProvider provider) {
    final cal = provider.calendar;
    if (cal == null) return const SizedBox();

    final days = cal['days'] as List? ?? [];
    final daysInMonth = days.length;
    if (daysInMonth == 0) return const SizedBox();

    final firstDay = DateTime(provider.selectedYear, provider.selectedMonth, 1);
    final firstWeekday = firstDay.weekday % 7;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Monthly Calendar', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
              Row(
                children: [
                  _legendDot(Colors.green, 'Income'),
                  const SizedBox(width: 8),
                  _legendDot(Colors.red, 'Expense'),
                  const SizedBox(width: 8),
                  _legendDot(AppTheme.electricBlue, 'Both'),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'].map((d) => Expanded(
              child: Center(
                child: Text(d, style: const TextStyle(color: AppTheme.textMuted, fontSize: 10, fontWeight: FontWeight.w600)),
              ),
            )).toList(),
          ),
          const SizedBox(height: 6),
          Wrap(
            children: [
              ...List.generate(firstWeekday, (_) => SizedBox(width: (MediaQuery.of(context).size.width - 32) / 7, height: 52)),
              ...days.map((d) {
                final day = d['day'] as int? ?? 0;
                final income = _num(d['income']);
                final expense = _num(d['expense']);
                final hasIncome = income > 0;
                final hasExpense = expense > 0;
                Color bgColor;
                if (hasIncome && hasExpense) bgColor = AppTheme.electricBlue.withValues(alpha: 0.15);
                else if (hasExpense) bgColor = Colors.red.withValues(alpha: 0.1);
                else if (hasIncome) bgColor = Colors.green.withValues(alpha: 0.1);
                else bgColor = Colors.transparent;

                return GestureDetector(
                  onTap: () => hasIncome || hasExpense ? _showDayDetail(context, d, income, expense) : null,
                  child: Container(
                    width: (MediaQuery.of(context).size.width - 32) / 7,
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(6)),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('$day', style: TextStyle(color: AppTheme.textPrimary, fontSize: 10, fontWeight: FontWeight.w500)),
                        if (hasIncome)
                          Text('+${_numStr(income)}', style: const TextStyle(color: Colors.green, fontSize: 7), overflow: TextOverflow.ellipsis),
                        if (hasExpense)
                          Text('-${_numStr(expense)}', style: const TextStyle(color: Colors.red, fontSize: 7), overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ],
      ),
    );
  }

  void _showDayDetail(BuildContext context, Map<String, dynamic> day, double income, double expense) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.cardDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(color: AppTheme.textMuted, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              day['date']?.toString() ?? '',
              style: const TextStyle(color: AppTheme.textPrimary, fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            if (income > 0) ...[
              Row(
                children: [
                  Icon(Icons.arrow_upward, color: AppTheme.mintGreen, size: 16),
                  const SizedBox(width: 8),
                  Text('Income: ₹${_format(income)}', style: const TextStyle(color: AppTheme.mintGreen, fontSize: 14, fontWeight: FontWeight.w600)),
                ],
              ),
              const SizedBox(height: 8),
            ],
            if (expense > 0) ...[
              Row(
                children: [
                  Icon(Icons.arrow_downward, color: AppTheme.red, size: 16),
                  const SizedBox(width: 8),
                  Text('Expenses: ₹${_format(expense)}', style: const TextStyle(color: AppTheme.red, fontSize: 14, fontWeight: FontWeight.w600)),
                ],
              ),
              const SizedBox(height: 12),
            ],
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Net', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
                Text(
                  '₹${_format(income - expense)}',
                  style: TextStyle(
                    color: income >= expense ? AppTheme.mintGreen : AppTheme.red,
                    fontSize: 16, fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(color: AppTheme.textMuted, fontSize: 9)),
      ],
    );
  }

  Widget _buildRecentActivity(BuildContext context, AnalyticsProvider provider) {
    final overview = provider.overview;
    if (overview == null) return const SizedBox();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Recent Activity', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
            TextButton(
              onPressed: () => Navigator.pushNamed(context, '/transaction-history'),
              child: const Text('View All', style: TextStyle(color: AppTheme.electricBlue, fontSize: 12)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...List.generate(5, (i) => Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppTheme.cardDark, borderRadius: BorderRadius.circular(12)),
          child: Row(
            children: [
              Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                  color: AppTheme.cardLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  i % 2 == 0 ? Icons.arrow_upward : Icons.shopping_bag_outlined,
                  color: i % 2 == 0 ? AppTheme.mintGreen : AppTheme.orange,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(i % 2 == 0 ? 'Income Entry' : 'Expense Entry',
                      style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13, fontWeight: FontWeight.w500)),
                    Text(i % 2 == 0 ? 'Salary' : 'Category',
                      style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
                  ],
                ),
              ),
              Text(
                '${i % 2 == 0 ? '+' : '-'}₹${_format((i + 1) * 1000.0)}',
                style: TextStyle(
                  color: i % 2 == 0 ? AppTheme.mintGreen : AppTheme.textPrimary,
                  fontSize: 14, fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        )),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(top: 60),
        child: Column(
          children: [
            Icon(Icons.analytics_outlined, size: 64, color: AppTheme.textMuted),
            const SizedBox(height: 16),
            const Text('No data yet', style: TextStyle(color: AppTheme.textSecondary, fontSize: 16)),
            const SizedBox(height: 8),
            Text('Add expenses and income to see insights',
              style: TextStyle(color: AppTheme.textMuted, fontSize: 13)),
          ],
        ),
      ),
    );
  }

  double _num(dynamic v) => (v is num) ? v.toDouble() : double.tryParse(v?.toString() ?? '0') ?? 0;
  String _format(double v) => v >= 100000 ? '${(v / 100000).toStringAsFixed(1)}L' : v >= 1000 ? '${(v / 1000).toStringAsFixed(1)}K' : v.toStringAsFixed(0);
  String _numStr(dynamic v) => _format(_num(v));
}
