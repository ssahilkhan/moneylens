import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../config/theme.dart';
import '../../../providers/analytics_provider.dart';
import '../../../widgets/glass_card.dart';

class IncomeTab extends StatelessWidget {
  const IncomeTab({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AnalyticsProvider>();
    final data = provider.incomeAnalytics;

    if (provider.isLoadingIncome) {
      return const Center(child: CircularProgressIndicator());
    }
    if (data == null) {
      return const Center(child: Text('No income data', style: TextStyle(color: AppTheme.textSecondary)));
    }

    final sources = (data['sources'] as List?) ?? [];
    final trend = (data['trend'] as List?) ?? [];
    final growth = data['growth'] as Map<String, dynamic>?;
    final avgMonthly = _num(data['average_monthly']);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (growth != null) _buildGrowthCard(growth),
          if (sources.isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildSourcePieChart(sources),
          ],
          if (trend.isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildTrendGraph(trend),
            const SizedBox(height: 12),
            _buildTrendStats(avgMonthly, data),
          ],
          if (sources.isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildSourceLeaderboard(sources),
          ],
        ],
      ),
    );
  }

  Widget _buildGrowthCard(Map<String, dynamic> growth) {
    final current = _num(growth['current_month']);
    final previous = _num(growth['previous_month']);
    final pct = _num(growth['growth_percentage']);
    final isPositive = growth['is_positive'] == true;

    return GlassCard(
      child: Row(
        children: [
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(
              color: (isPositive ? AppTheme.mintGreen : AppTheme.red).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(isPositive ? Icons.trending_up : Icons.trending_down,
              color: isPositive ? AppTheme.mintGreen : AppTheme.red, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Growth Analysis', style: TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text('Prev: ₹${_format(previous)}', style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
                    const SizedBox(width: 8),
                    Text('→', style: TextStyle(color: AppTheme.textMuted, fontSize: 11)),
                    const SizedBox(width: 8),
                    Text('Now: ₹${_format(current)}', style: TextStyle(color: AppTheme.textPrimary, fontSize: 11)),
                  ],
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: (isPositive ? AppTheme.mintGreen : AppTheme.red).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '${isPositive ? '+' : ''}$pct%',
              style: TextStyle(
                color: isPositive ? AppTheme.mintGreen : AppTheme.red,
                fontSize: 16, fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSourcePieChart(List<dynamic> sources) {
    final colors = [
      AppTheme.mintGreen, AppTheme.electricBlue, AppTheme.purple,
      AppTheme.orange, AppTheme.red, AppTheme.textMuted,
    ];

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Income Sources', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          SizedBox(
            height: 200,
            child: Row(
              children: [
                Expanded(
                  child: PieChart(
                    PieChartData(
                      sections: sources.asMap().entries.map((e) {
                        final s = e.value as Map<String, dynamic>;
                        return PieChartSectionData(
                          value: _num(s['total']),
                          color: colors[e.key % colors.length],
                          radius: (_num(s['percentage']) > 20) ? 60 : 45,
                          title: '${_num(s['percentage']).toStringAsFixed(0)}%',
                          titleStyle: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                        );
                      }).toList(),
                      sectionsSpace: 2,
                      centerSpaceRadius: 40,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: sources.take(6).toList().asMap().entries.map((e) {
                    final s = e.value as Map<String, dynamic>;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(width: 10, height: 10,
                            decoration: BoxDecoration(color: colors[e.key % colors.length], borderRadius: BorderRadius.circular(3))),
                          const SizedBox(width: 6),
                          Text(s['name']?.toString() ?? '',
                            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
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

  Widget _buildTrendGraph(List<dynamic> trend) {
    final values = trend.map((t) => _num(t['total'])).toList();
    final maxVal = values.fold<double>(0, (m, v) => v > m ? v : m);
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Income Trend', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          SizedBox(
            height: 180,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: maxVal * 1.2,
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (v, _) {
                        final i = v.toInt();
                        if (i < 0 || i >= months.length) return const SizedBox();
                        return Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(months[i], style: const TextStyle(color: AppTheme.textMuted, fontSize: 9)),
                        );
                      },
                      reservedSize: 20,
                    ),
                  ),
                  leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                barGroups: values.asMap().entries.map((e) {
                  return BarChartGroupData(
                    x: e.key,
                    barRods: [
                      BarChartRodData(
                        toY: e.value,
                        color: AppTheme.mintGreen,
                        width: 16,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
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

  Widget _buildTrendStats(double avgMonthly, Map<String, dynamic> data) {
    final highest = data['highest_month'] as Map<String, dynamic>?;
    final lowest = data['lowest_month'] as Map<String, dynamic>?;
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

    return Row(
      children: [
        Expanded(child: _statBox('Avg Monthly', '₹${_format(avgMonthly)}', AppTheme.textPrimary)),
        const SizedBox(width: 8),
        if (highest != null)
          Expanded(child: _statBox('Best Month', '₹${_format(_num(highest['total']))}', AppTheme.mintGreen,
            subtitle: months[(_num(highest['month']).toInt() - 1) % 12])),
        const SizedBox(width: 8),
        if (lowest != null)
          Expanded(child: _statBox('Lowest', '₹${_format(_num(lowest['total']))}', AppTheme.red,
            subtitle: months[(_num(lowest['month']).toInt() - 1) % 12])),
      ],
    );
  }

  Widget _statBox(String label, String value, Color color, {String? subtitle}) {
    return GlassCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: AppTheme.textMuted, fontSize: 10)),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.bold)),
          if (subtitle != null) Text(subtitle, style: TextStyle(color: AppTheme.textMuted, fontSize: 9)),
        ],
      ),
    );
  }

  Widget _buildSourceLeaderboard(List<dynamic> sources) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Source Leaderboard', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          ...sources.asMap().entries.map((e) {
            final s = e.value as Map<String, dynamic>;
            final rank = e.key + 1;
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppTheme.cardLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Container(
                    width: 28, height: 28,
                    decoration: BoxDecoration(
                      color: rank <= 3 ? AppTheme.electricBlue.withValues(alpha: 0.15) : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.center,
                    child: Text('#$rank', style: TextStyle(
                      color: rank <= 3 ? AppTheme.electricBlue : AppTheme.textMuted,
                      fontSize: 11, fontWeight: FontWeight.bold,
                    )),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(s['name']?.toString() ?? '', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13, fontWeight: FontWeight.w500)),
                  ),
                  Text('₹${_format(_num(s['total']))}', style: const TextStyle(color: AppTheme.mintGreen, fontSize: 14, fontWeight: FontWeight.bold)),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  double _num(dynamic v) => (v is num) ? v.toDouble() : double.tryParse(v?.toString() ?? '0') ?? 0;
  String _format(double v) => v >= 100000 ? '${(v / 100000).toStringAsFixed(1)}L' : v >= 1000 ? '${(v / 1000).toStringAsFixed(1)}K' : v.toStringAsFixed(0);
}
