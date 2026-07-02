import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../widgets/glass_card.dart';
import '../../providers/life_provider.dart';

class AchievementsScreen extends StatefulWidget {
  const AchievementsScreen({super.key});
  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends State<AchievementsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LifeProvider>().loadAchievements();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Achievements & Badges')),
      body: Consumer<LifeProvider>(
        builder: (_, lp, __) {
          if (lp.loading) return const Center(child: CircularProgressIndicator());
          final a = lp.achievements;
          if (a == null || a.badges.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.emoji_events, size: 64, color: AppTheme.textMuted),
                  const SizedBox(height: 16),
                  Text('No badges yet', style: Theme.of(context).textTheme.bodyLarge),
                  const SizedBox(height: 8),
                  Text('Start tracking your finances to earn badges!',
                      style: Theme.of(context).textTheme.bodyMedium),
                ],
              ),
            );
          }
          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _buildHeader(context, a)),
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.85,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (_, i) => _buildBadgeCard(context, a.badges[i]),
                    childCount: a.badges.length,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeader(BuildContext context, var a) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: GlassCard(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _headerStat(context, '${a.unlocked}', 'Unlocked', AppTheme.mintGreen, Icons.check_circle),
            _headerStat(context, '${a.total - a.unlocked}', 'Locked', AppTheme.textMuted, Icons.lock_outline),
            _headerStat(context, '${a.total}', 'Total', AppTheme.electricBlue, Icons.emoji_events),
          ],
        ),
      ),
    );
  }

  Widget _headerStat(BuildContext context, String value, String label, Color color, IconData icon) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 4),
        Text(value, style: Theme.of(context).textTheme.titleLarge?.copyWith(color: color)),
        Text(label, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 11)),
      ],
    );
  }

  Widget _buildBadgeCard(BuildContext context, var badge) {
    final unlocked = badge.unlocked;
    return GlassCard(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            children: [
              Opacity(
                opacity: unlocked ? 1.0 : 0.35,
                child: Icon(
                  _iconForBadge(badge.icon),
                  size: 40,
                  color: unlocked ? _colorForBadge(badge.icon) : AppTheme.textMuted,
                ),
              ),
              if (unlocked)
                Positioned(
                  right: -4, top: -4,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(color: AppTheme.mintGreen, shape: BoxShape.circle),
                    child: const Icon(Icons.check, size: 12, color: Colors.white),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(badge.title, style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontSize: 13, fontWeight: FontWeight.w600,
            color: unlocked ? null : AppTheme.textMuted,
          ), textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 4),
          Text(badge.description, style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontSize: 10, color: unlocked ? AppTheme.textSecondary : AppTheme.textMuted,
          ), textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
          if (!unlocked) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: badge.progress / 100,
                backgroundColor: AppTheme.cardLight,
                valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.electricBlue),
                minHeight: 4,
              ),
            ),
          ],
        ],
      ),
    );
  }

  IconData _iconForBadge(String icon) {
    switch (icon) {
      case 'savings': return Icons.savings;
      case 'trending_up': return Icons.trending_up;
      case 'flight': return Icons.flight;
      case 'emoji_events': return Icons.emoji_events;
      case 'account_balance': return Icons.account_balance;
      case 'stars': return Icons.stars;
      default: return Icons.emoji_events;
    }
  }

  Color _colorForBadge(String icon) {
    switch (icon) {
      case 'savings': return AppTheme.mintGreen;
      case 'trending_up': return AppTheme.electricBlue;
      case 'flight': return AppTheme.orange;
      case 'account_balance': return AppTheme.purple;
      case 'stars': return Colors.amber;
      default: return AppTheme.purple;
    }
  }
}
