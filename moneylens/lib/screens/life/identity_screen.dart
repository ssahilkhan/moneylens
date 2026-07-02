import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../widgets/glass_card.dart';
import '../../providers/life_provider.dart';

class IdentityScreen extends StatefulWidget {
  const IdentityScreen({super.key});
  @override
  State<IdentityScreen> createState() => _IdentityScreenState();
}

class _IdentityScreenState extends State<IdentityScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LifeProvider>().loadIdentity();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Financial Identity')),
      body: Consumer<LifeProvider>(
        builder: (_, lp, __) {
          if (lp.loading) return const Center(child: CircularProgressIndicator());
          final ident = lp.identity;
          if (ident == null) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.psychology, size: 64, color: AppTheme.textMuted),
                  const SizedBox(height: 16),
                  Text('No identity data yet', style: Theme.of(context).textTheme.bodyLarge),
                ],
              ),
            );
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _buildPersonalityCard(context, ident),
                const SizedBox(height: 24),
                Text('Financial Scores', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                ...ident.scores.map((s) => _buildScoreRow(context, s)),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildPersonalityCard(BuildContext context, var ident) {
    return GlassCard(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [AppTheme.purple, AppTheme.electricBlue]),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.psychology, color: Colors.white, size: 40),
          ),
          const SizedBox(height: 16),
          Text('Your Financial Personality', style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 4),
          Text(ident.personality, style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: AppTheme.purple, fontSize: 22)),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.emoji_events, color: AppTheme.mintGreen, size: 18),
              const SizedBox(width: 6),
              Text('${ident.totalBadges} badges earned',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppTheme.mintGreen)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildScoreRow(BuildContext context, var score) {
    Color c;
    switch (score.color) {
      case '#34D399': c = AppTheme.mintGreen; break;
      case '#4A90D9': c = AppTheme.electricBlue; break;
      case '#8B5CF6': c = AppTheme.purple; break;
      case '#F59E0B': c = AppTheme.orange; break;
      default: c = AppTheme.electricBlue;
    }
    IconData icon;
    switch (score.icon) {
      case 'savings': icon = Icons.savings; break;
      case 'trending_up': icon = Icons.trending_up; break;
      case 'star': icon = Icons.star; break;
      default: icon = Icons.star;
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: c, size: 20),
                const SizedBox(width: 8),
                Text(score.label, style: Theme.of(context).textTheme.titleMedium),
                const Spacer(),
                Text('${score.value.toStringAsFixed(0)}%', style: TextStyle(color: c, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: score.value / 100,
                backgroundColor: AppTheme.cardLight,
                valueColor: AlwaysStoppedAnimation<Color>(c),
                minHeight: 8,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
