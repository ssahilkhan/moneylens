import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../widgets/glass_card.dart';
import '../../providers/life_provider.dart';
import 'timeline_screen.dart';
import 'journey_screen.dart';
import 'achievements_screen.dart';
import 'wrapped_screen.dart';
import 'identity_screen.dart';
import 'dream_planner_screen.dart';
import 'future_letter_screen.dart';

class LifeScreen extends StatefulWidget {
  const LifeScreen({super.key});
  @override
  State<LifeScreen> createState() => _LifeScreenState();
}

class _LifeScreenState extends State<LifeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LifeProvider>().loadAll();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Financial Life'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: () => context.read<LifeProvider>().loadAll()),
        ],
      ),
      body: Consumer<LifeProvider>(
        builder: (_, lp, __) {
          if (lp.loading && lp.timeline == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(context, lp),
                const SizedBox(height: 20),
                _buildSummaryRow(context, lp),
                const SizedBox(height: 24),
                Text('Your Life Modules', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                _buildModuleGrid(context, lp),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader(BuildContext context, LifeProvider lp) {
    final j = lp.journey;
    final stageLabel = (j?.currentStage['label'] ?? 'Getting Started') as String;
    final progress = j?.progressToNext ?? 0.0;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.purple.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.emoji_events, color: AppTheme.purple, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Current Stage', style: Theme.of(context).textTheme.bodyMedium),
                    const SizedBox(height: 4),
                    Text(stageLabel, style: Theme.of(context).textTheme.titleMedium),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress / 100,
              backgroundColor: AppTheme.cardLight,
              valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.electricBlue),
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 6),
          Text('${progress.toStringAsFixed(0)}% to next milestone',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(BuildContext context, LifeProvider lp) {
    return Row(
      children: [
        _summaryCard(context, 'Badges', '${lp.achievements?.unlocked ?? 0}/${lp.achievements?.total ?? 0}', Icons.emoji_events, AppTheme.purple),
        const SizedBox(width: 12),
        _summaryCard(context, 'Active', '${lp.challenges.where((c) => c.isActive).length}', Icons.flash_on, AppTheme.mintGreen),
        const SizedBox(width: 12),
        _summaryCard(context, 'Dreams', '${lp.dreams.length}', Icons.rocket_launch, AppTheme.orange),
      ],
    );
  }

  Widget _summaryCard(BuildContext context, String label, String value, IconData icon, Color color) {
    return Expanded(
      child: GlassCard(
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 8),
            Text(value, style: Theme.of(context).textTheme.titleLarge?.copyWith(color: color)),
            Text(label, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 11)),
          ],
        ),
      ),
    );
  }

  Widget _buildModuleGrid(BuildContext context, LifeProvider lp) {
    final modules = [
      _ModuleItem('Timeline', Icons.timeline, AppTheme.electricBlue, () => _push(context, const TimelineScreen())),
      _ModuleItem('Journey', Icons.route, AppTheme.mintGreen, () => _push(context, const JourneyScreen())),
      _ModuleItem('Badges', Icons.emoji_events, AppTheme.purple, () => _push(context, const AchievementsScreen())),
      _ModuleItem('Wrapped', Icons.auto_awesome, AppTheme.orange, () => _push(context, const WrappedScreen())),
      _ModuleItem('Identity', Icons.psychology, AppTheme.red, () => _push(context, const IdentityScreen())),
      _ModuleItem('Dreams', Icons.rocket_launch, Colors.cyan, () => _push(context, const DreamPlannerScreen())),
      _ModuleItem('Future Me', Icons.mail_outline, Colors.pinkAccent, () => _push(context, const FutureLetterScreen())),
    ];
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 1.3,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: modules.length,
      itemBuilder: (_, i) => _moduleCard(context, modules[i]),
    );
  }

  void _push(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  Widget _moduleCard(BuildContext context, _ModuleItem m) {
    return GlassCardTappable(
      onTap: m.onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(m.icon, color: m.color, size: 32),
          const SizedBox(height: 8),
          Text(m.label, style: Theme.of(context).textTheme.titleMedium, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _ModuleItem {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  _ModuleItem(this.label, this.icon, this.color, this.onTap);
}
