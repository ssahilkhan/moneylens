import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../config/theme.dart';
import '../../providers/family_provider.dart';
import '../../models/family_timeline.dart';
import '../../widgets/glass_card.dart';

class FamilyTimelineScreen extends StatefulWidget {
  const FamilyTimelineScreen({super.key});

  @override
  State<FamilyTimelineScreen> createState() => _FamilyTimelineScreenState();
}

class _FamilyTimelineScreenState extends State<FamilyTimelineScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FamilyProvider>().loadTimeline();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FamilyProvider>();
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Family Timeline')),
      body: RefreshIndicator(
        onRefresh: () => provider.loadTimeline(),
        child: provider.isLoading && provider.timelineEvents.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : provider.timelineEvents.isEmpty
                ? Center(
                    child: GlassCard(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.timeline, color: AppTheme.textMuted, size: 48),
                          const SizedBox(height: 16),
                          const Text('No timeline events yet', style: TextStyle(color: AppTheme.textSecondary, fontSize: 16)),
                          const SizedBox(height: 8),
                          const Text('Your family financial history will appear here', style: TextStyle(color: AppTheme.textMuted, fontSize: 13)),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(20),
                    itemCount: provider.timelineEvents.length,
                    itemBuilder: (ctx, i) => _buildEvent(provider.timelineEvents[i]),
                  ),
      ),
    );
  }

  Widget _buildEvent(FamilyTimelineEvent event) {
    final eventDate = event.eventDate;
    final monthStr = DateFormat('MMMM').format(eventDate);
    final yearStr = eventDate.year.toString();

    IconData icon;
    Color color;
    switch (event.type) {
      case 'member_added':
        icon = Icons.person_add;
        color = AppTheme.mintGreen;
        break;
      case 'member_removed':
        icon = Icons.person_remove;
        color = AppTheme.red;
        break;
      case 'shared_expense':
        icon = Icons.receipt_long;
        color = AppTheme.orange;
        break;
      case 'shared_income':
        icon = Icons.account_balance_wallet;
        color = AppTheme.mintGreen;
        break;
      case 'goal_created':
        icon = Icons.flag_outlined;
        color = AppTheme.electricBlue;
        break;
      case 'goal_contribution':
        icon = Icons.monetization_on;
        color = AppTheme.purple;
        break;
      default:
        icon = Icons.circle;
        color = AppTheme.textMuted;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                Container(
                  width: 12, height: 12,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                Expanded(
                  child: Container(
                    width: 2,
                    color: AppTheme.cardLight,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GlassCard(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(icon, color: color, size: 18),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(event.title, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13)),
                          if (event.amount > 0)
                            Text('₹${_fmt(event.amount)}', style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                    Text('$monthStr $yearStr', style: const TextStyle(color: AppTheme.textMuted, fontSize: 10)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _fmt(double v) => v >= 100000 ? '${(v / 100000).toStringAsFixed(1)}L' : v.toStringAsFixed(0);
}
