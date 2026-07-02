import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../config/theme.dart';
import '../../../providers/analytics_provider.dart';
import '../../../services/pdf_service.dart';
import '../../../widgets/glass_card.dart';

class ExpensesTab extends StatelessWidget {
  const ExpensesTab({super.key});

  static const _catColors = {
    'Food': AppTheme.orange,
    'Travel': AppTheme.electricBlue,
    'Shopping': AppTheme.purple,
    'Bills': AppTheme.red,
    'Entertainment': AppTheme.mintGreen,
    'Healthcare': AppTheme.orange,
    'Education': AppTheme.electricBlue,
    'Rent': AppTheme.purple,
  };

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AnalyticsProvider>();
    final data = provider.expenseAnalytics;

    if (provider.isLoadingExpenses) {
      return const Center(child: CircularProgressIndicator());
    }
    if (data == null) {
      return const Center(child: Text('No expense data', style: TextStyle(color: AppTheme.textSecondary)));
    }

    final categories = (data['categories'] as List?) ?? [];
    final trend = (data['trend'] as List?) ?? [];
    final grandTotal = _num(data['grand_total']);
    final avgMonthly = _num(data['average_monthly']);
    final extremes = data['extremes'] as Map<String, dynamic>?;
    final heatmap = data['heatmap'] as Map<String, dynamic>?;

    final catWithPct = categories.map((c) => {
      'category': c['category'] ?? '',
      'total': _num(c['total']),
      'percentage': _num(c['percentage']),
      'rank': c['rank'] ?? 0,
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              IconButton(
                icon: const Icon(Icons.picture_as_pdf, color: AppTheme.mintGreen),
                tooltip: 'Export PDF',
                onPressed: () async {
                  try {
                    await PdfService().incomeReport();
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Error: $e'), backgroundColor: AppTheme.red),
                      );
                    }
                  }
                },
              ),
            ],
          ),
          if (catWithPct.isNotEmpty) ...[
            _buildPieChart(context, catWithPct, grandTotal),
            const SizedBox(height: 12),
          ],
          if (trend.isNotEmpty) ...[
            _buildTrendGraph(trend),
            const SizedBox(height: 12),
            _buildTrendStats(avgMonthly, data),
          ],
          if (catWithPct.isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildCategoryBreakdown(catWithPct, grandTotal),
          ],
          if (extremes != null) ...[
            const SizedBox(height: 12),
            _buildExtremes(extremes),
          ],
          if (heatmap != null) ...[
            const SizedBox(height: 12),
            _buildHeatmap(heatmap),
          ],
        ],
      ),
    );
  }

  Widget _buildPieChart(BuildContext context, List<Map<String, dynamic>> cats, double total) {
    final colors = [
      AppTheme.orange, AppTheme.electricBlue, AppTheme.purple,
      AppTheme.red, AppTheme.mintGreen, AppTheme.textMuted,
    ];

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Category Distribution', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          SizedBox(
            height: 220,
            child: Row(
              children: [
                Expanded(
                  child: PieChart(
                    PieChartData(
                      sections: cats.asMap().entries.map((e) {
                        return PieChartSectionData(
                          value: e.value['total'] as double,
                          color: colors[e.key % colors.length],
                          radius: (e.value['percentage'] as double) > 20 ? 65 : 50,
                          title: '${(e.value['percentage'] as double).toStringAsFixed(0)}%',
                          titleStyle: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                        );
                      }).toList(),
                      sectionsSpace: 2,
                      centerSpaceRadius: 45,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: cats.take(6).toList().asMap().entries.map((e) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(width: 10, height: 10,
                            decoration: BoxDecoration(color: colors[e.key % colors.length], borderRadius: BorderRadius.circular(3))),
                          const SizedBox(width: 6),
                          Text('${e.value['category']} (${(e.value['percentage'] as double).toStringAsFixed(0)}%)',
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
          const Text('Monthly Trend', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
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
                        color: AppTheme.electricBlue,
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
        Expanded(child: GlassCard(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Avg Monthly', style: TextStyle(color: AppTheme.textMuted, fontSize: 10)),
              const SizedBox(height: 4),
              Text('₹${_format(avgMonthly)}', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
            ],
          ),
        )),
        const SizedBox(width: 8),
        if (highest != null)
          Expanded(child: GlassCard(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Highest', style: TextStyle(color: AppTheme.textMuted, fontSize: 10)),
                const SizedBox(height: 4),
                Text('₹${_format(_num(highest['total']))}', style: const TextStyle(color: AppTheme.red, fontSize: 16, fontWeight: FontWeight.bold)),
                Text(months[(_num(highest['month']).toInt() - 1) % 12], style: TextStyle(color: AppTheme.textMuted, fontSize: 9)),
              ],
            ),
          )),
        const SizedBox(width: 8),
        if (lowest != null)
          Expanded(child: GlassCard(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Lowest', style: TextStyle(color: AppTheme.textMuted, fontSize: 10)),
                const SizedBox(height: 4),
                Text('₹${_format(_num(lowest['total']))}', style: const TextStyle(color: AppTheme.mintGreen, fontSize: 16, fontWeight: FontWeight.bold)),
                Text(months[(_num(lowest['month']).toInt() - 1) % 12], style: TextStyle(color: AppTheme.textMuted, fontSize: 9)),
              ],
            ),
          )),
      ],
    );
  }

  Widget _buildCategoryBreakdown(List<Map<String, dynamic>> cats, double total) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Top Spending Categories', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          ...cats.map((c) {
            final pct = (c['percentage'] as double) / 100;
            final cat = c['category'] as String;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(cat, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13, fontWeight: FontWeight.w500)),
                      Text('₹${_format(c['total'] as double)}  ${(c['percentage'] as double).toStringAsFixed(0)}%',
                        style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: pct.clamp(0, 1),
                      backgroundColor: AppTheme.cardLight,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        _getCatColor(cat),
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

  Widget _buildExtremes(Map<String, dynamic> extremes) {
    final highest = extremes['highest_expense'] as Map<String, dynamic>?;
    final lowest = extremes['lowest_expense'] as Map<String, dynamic>?;

    return Row(
      children: [
        if (highest != null)
          Expanded(child: GlassCard(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.arrow_upward, color: AppTheme.red, size: 14),
                    const SizedBox(width: 4),
                    Text('Highest', style: TextStyle(color: AppTheme.textMuted, fontSize: 10)),
                  ],
                ),
                const SizedBox(height: 6),
                Text('₹${_format(_num(highest['total']))}', style: const TextStyle(color: AppTheme.red, fontSize: 18, fontWeight: FontWeight.bold)),
                Text(highest['date']?.toString() ?? '', style: TextStyle(color: AppTheme.textMuted, fontSize: 10)),
              ],
            ),
          )),
        const SizedBox(width: 8),
        if (lowest != null)
          Expanded(child: GlassCard(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.arrow_downward, color: AppTheme.mintGreen, size: 14),
                    const SizedBox(width: 4),
                    Text('Lowest', style: TextStyle(color: AppTheme.textMuted, fontSize: 10)),
                  ],
                ),
                const SizedBox(height: 6),
                Text('₹${_format(_num(lowest['total']))}', style: const TextStyle(color: AppTheme.mintGreen, fontSize: 18, fontWeight: FontWeight.bold)),
                Text(lowest['date']?.toString() ?? '', style: TextStyle(color: AppTheme.textMuted, fontSize: 10)),
              ],
            ),
          )),
      ],
    );
  }

  Widget _buildHeatmap(Map<String, dynamic> heatmap) {
    final data = heatmap['data'] as Map<String, dynamic>? ?? {};
    final maxVal = _num(heatmap['max_value']);
    final weekLabels = ['W1', 'W2', 'W3', 'W4', 'W5'];
    final dayLabels = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Daily Spending Heatmap', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                Column(
                  children: [
                    const SizedBox(height: 16),
                    ...weekLabels.map((l) => Container(
                      height: 28, width: 28,
                      alignment: Alignment.center,
                      child: Text(l, style: TextStyle(color: AppTheme.textMuted, fontSize: 9)),
                    )),
                  ],
                ),
                const SizedBox(width: 4),
                ...dayLabels.asMap().entries.map((entry) {
                  return Column(
                    children: [
                      Text(entry.value, style: TextStyle(color: AppTheme.textMuted, fontSize: 9)),
                      const SizedBox(height: 4),
                      ...weekLabels.asMap().entries.map((w) {
                        final key = 'w${w.key + 1}_d${entry.key}';
                        final val = _num(data[key]);
                        final intensity = maxVal > 0 ? (val / maxVal).clamp(0, 1) : 0;
                        return Container(
                          width: 28, height: 28,
                          margin: const EdgeInsets.all(1),
                          decoration: BoxDecoration(
                            color: val > 0
                                ? Color.lerp(AppTheme.cardLight, AppTheme.orange, intensity.toDouble())
                                : AppTheme.cardDark,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          alignment: Alignment.center,
                          child: val > 0
                              ? Text('${val ~/ 1000}', style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 7))
                              : null,
                        );
                      }),
                    ],
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _getCatColor(String cat) => _catColors[cat] ?? AppTheme.textSecondary;
  double _num(dynamic v) => (v is num) ? v.toDouble() : double.tryParse(v?.toString() ?? '0') ?? 0;
  String _format(double v) => v >= 100000 ? '${(v / 100000).toStringAsFixed(1)}L' : v >= 1000 ? '${(v / 1000).toStringAsFixed(1)}K' : v.toStringAsFixed(0);
}
