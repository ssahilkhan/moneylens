import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../widgets/glass_card.dart';
import '../../providers/life_provider.dart';
import '../../models/life_models.dart';

class JourneyScreen extends StatefulWidget {
  const JourneyScreen({super.key});
  @override
  State<JourneyScreen> createState() => _JourneyScreenState();
}

class _JourneyScreenState extends State<JourneyScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LifeProvider>().loadJourney();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Financial Journey')),
      body: Consumer<LifeProvider>(
        builder: (_, lp, __) {
          if (lp.loading) return const Center(child: CircularProgressIndicator());
          final j = lp.journey;
          if (j == null) {
            return const Center(child: Text('No journey data yet'));
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildCurrentStage(context, j),
                const SizedBox(height: 24),
                Text('Progress', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                _buildProgressStats(context, j),
                const SizedBox(height: 24),
                Text('All Stages', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                ...j.stages.map((s) => _buildStageRow(context, s)),
                if (j.actionsNeeded.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  Text('Actions Needed', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  ...j.actionsNeeded.map((a) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: GlassCard(child: Row(
                      children: [
                        const Icon(Icons.lightbulb_outline, color: AppTheme.orange, size: 20),
                        const SizedBox(width: 12),
                        Expanded(child: Text(a, style: Theme.of(context).textTheme.bodyMedium)),
                      ],
                    )),
                  )),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildCurrentStage(BuildContext context, JourneyData j) {
    return GlassCard(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.mintGreen.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.flag, color: AppTheme.mintGreen, size: 32),
          ),
          const SizedBox(height: 12),
          Text(j.currentStage['label'] ?? 'Current Stage', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text('\$${j.totalSavings.toStringAsFixed(0)} saved',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppTheme.mintGreen)),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: j.progressToNext / 100,
              backgroundColor: AppTheme.cardLight,
              valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.mintGreen),
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 8),
          Text('${j.progressToNext.toStringAsFixed(1)}% to next milestone',
              style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
    );
  }

  Widget _buildProgressStats(BuildContext context, JourneyData j) {
    return Row(
      children: [
        Expanded(child: GlassCard(child: Column(children: [
          Text('\$${j.totalSavings.toStringAsFixed(0)}', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: AppTheme.mintGreen)),
          Text('Total Savings', style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 11)),
        ]))),
        const SizedBox(width: 12),
        Expanded(child: GlassCard(child: Column(children: [
          Text('\$${j.totalIncome.toStringAsFixed(0)}', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: AppTheme.electricBlue)),
          Text('Total Income', style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 11)),
        ]))),
      ],
    );
  }

  Widget _buildStageRow(BuildContext context, JourneyStage s) {
    final isCurrent = s.id == (context.read<LifeProvider>().journey?.currentStage['id']);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GlassCard(
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: s.reached ? AppTheme.mintGreen.withOpacity(0.15) : AppTheme.cardLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                s.reached ? Icons.check_circle : (isCurrent ? Icons.flag : Icons.lock_outline),
                color: s.reached ? AppTheme.mintGreen : (isCurrent ? AppTheme.electricBlue : AppTheme.textMuted),
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.label, style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: s.reached ? AppTheme.mintGreen : null,
                  )),
                  if (isCurrent && !s.reached)
                    Text('In progress...', style: Theme.of(context).textTheme.bodyMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
