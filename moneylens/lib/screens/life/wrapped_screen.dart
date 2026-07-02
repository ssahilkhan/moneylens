import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../widgets/glass_card.dart';
import '../../providers/life_provider.dart';

class WrappedScreen extends StatefulWidget {
  const WrappedScreen({super.key});
  @override
  State<WrappedScreen> createState() => _WrappedScreenState();
}

class _WrappedScreenState extends State<WrappedScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LifeProvider>().loadWrapped();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('MoneyLens Wrapped')),
      body: Consumer<LifeProvider>(
        builder: (_, lp, __) {
          if (lp.loading) return const Center(child: CircularProgressIndicator());
          final w = lp.wrapped;
          if (w == null) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.auto_awesome, size: 64, color: AppTheme.textMuted),
                  const SizedBox(height: 16),
                  Text('No wrapped data yet', style: Theme.of(context).textTheme.bodyLarge),
                ],
              ),
            );
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeroCard(context, w),
                const SizedBox(height: 20),
                _buildStatsRow(context, w),
                const SizedBox(height: 20),
                if (w.topCategories.isNotEmpty) _buildTopCategories(context, w),
                const SizedBox(height: 20),
                _buildMonthlySummary(context, w.monthlyBreakdown),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeroCard(BuildContext context, var w) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.purple, AppTheme.electricBlue],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          const Icon(Icons.auto_awesome, size: 48, color: Colors.white),
          const SizedBox(height: 12),
          Text('Your ${w.year} in Review', style: const TextStyle(
            color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Text('\$${w.totalIncome.toStringAsFixed(0)} earned  ·  \$${w.totalExpenses.toStringAsFixed(0)} spent',
              style: const TextStyle(color: Colors.white70, fontSize: 14)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text('${w.savingsRate.toStringAsFixed(1)}% savings rate',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow(BuildContext context, var w) {
    return Row(
      children: [
        _statCard(context, 'Savings', '\$${w.savings.toStringAsFixed(0)}', AppTheme.mintGreen),
        const SizedBox(width: 12),
        _statCard(context, 'Goals', '${w.goalsCompleted}', AppTheme.purple),
        const SizedBox(width: 12),
        _statCard(context, 'Trips', '${w.trips}', AppTheme.orange),
      ],
    );
  }

  Widget _statCard(BuildContext context, String label, String value, Color color) {
    return Expanded(
      child: GlassCard(child: Column(children: [
        Text(value, style: Theme.of(context).textTheme.titleLarge?.copyWith(color: color, fontSize: 18)),
        Text(label, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 11)),
      ])),
    );
  }

  Widget _buildTopCategories(BuildContext context, var w) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Top Categories', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        ...w.topCategories.take(5).map((c) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: GlassCard(
            child: Row(
              children: [
                Expanded(child: Text(c['category'] ?? '', style: Theme.of(context).textTheme.titleMedium)),
                Text('\$${(c['amount'] ?? 0).toStringAsFixed(0)}',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppTheme.electricBlue)),
              ],
            ),
          ),
        )),
      ],
    );
  }

  Widget _buildMonthlySummary(BuildContext context, List<dynamic> monthlyData) {
    if (monthlyData.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Monthly Breakdown', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        SizedBox(
          height: 200,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: monthlyData.length,
            itemBuilder: (_, i) {
              final m = monthlyData[i];
              return Container(
                width: 80,
                margin: const EdgeInsets.only(right: 8),
                child: GlassCard(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text('\$${(m.expenses ?? 0).toStringAsFixed(0)}',
                          style: const TextStyle(color: AppTheme.red, fontSize: 10)),
                      const SizedBox(height: 4),
                      Container(
                        height: ((m.expenses ?? 0) / 1000).clamp(20, 120).toDouble(),
                        decoration: BoxDecoration(
                          color: AppTheme.red.withOpacity(0.6),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(m.month ?? '', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 10)),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
