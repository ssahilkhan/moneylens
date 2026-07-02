import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../widgets/glass_card.dart';
import '../../providers/life_provider.dart';

class TimelineScreen extends StatefulWidget {
  const TimelineScreen({super.key});
  @override
  State<TimelineScreen> createState() => _TimelineScreenState();
}

class _TimelineScreenState extends State<TimelineScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LifeProvider>().loadTimeline();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Financial Timeline')),
      body: Consumer<LifeProvider>(
        builder: (_, lp, __) {
          if (lp.loading) return const Center(child: CircularProgressIndicator());
          final tl = lp.timeline;
          if (tl == null || tl.months.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.timeline, size: 64, color: AppTheme.textMuted),
                  const SizedBox(height: 16),
                  Text('No timeline events yet', style: Theme.of(context).textTheme.bodyLarge),
                ],
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: tl.months.length,
            itemBuilder: (_, i) => _buildMonthSection(context, tl.months[i]),
          );
        },
      ),
    );
  }

  Widget _buildMonthSection(BuildContext context, var month) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.electricBlue.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(month.month, style: const TextStyle(
                  color: AppTheme.electricBlue, fontWeight: FontWeight.w600, fontSize: 14)),
              ),
              const SizedBox(width: 12),
              Expanded(child: Divider(color: AppTheme.textMuted.withOpacity(0.3))),
            ],
          ),
        ),
        ...month.items.map((event) => Padding(
          padding: const EdgeInsets.only(bottom: 8, left: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 24, height: 24,
                decoration: BoxDecoration(
                  color: _colorFromHex(event.color).withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.circle, size: 8, color: _colorFromHex(event.color)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(child: Text(event.title, style: Theme.of(context).textTheme.titleMedium)),
                          if (event.amount != 0)
                            Text('\$${event.amount.toStringAsFixed(0)}',
                                style: TextStyle(color: event.amount > 0 ? AppTheme.mintGreen : AppTheme.red, fontWeight: FontWeight.w600)),
                        ],
                      ),
                      if (event.description.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(event.description, style: Theme.of(context).textTheme.bodyMedium),
                      ],
                      const SizedBox(height: 4),
                      Text(_formatDate(event.date), style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 11)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        )),
      ],
    );
  }

  Color _colorFromHex(String hex) {
    hex = hex.replaceFirst('#', '');
    if (hex.length == 6) hex = 'FF$hex';
    return Color(int.parse(hex, radix: 16));
  }

  String _formatDate(String date) {
    try {
      final d = DateTime.parse(date);
      return '${d.day}/${d.month}/${d.year}';
    } catch (_) {
      return date;
    }
  }
}
