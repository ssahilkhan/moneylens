import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../widgets/glass_card.dart';
import '../../providers/life_provider.dart';
import '../../models/life_models.dart';

class DreamPlannerScreen extends StatefulWidget {
  const DreamPlannerScreen({super.key});
  @override
  State<DreamPlannerScreen> createState() => _DreamPlannerScreenState();
}

class _DreamPlannerScreenState extends State<DreamPlannerScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LifeProvider>().loadDreams();
    });
  }

  void _showAddDialog() {
    final tc = TextEditingController();
    final amc = TextEditingController();
    String type = 'travel';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardDark,
        title: const Text('New Dream'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: tc, style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(labelText: 'Dream title', labelStyle: TextStyle(color: AppTheme.textSecondary)),
            ),
            const SizedBox(height: 12),
            TextField(controller: amc, style: const TextStyle(color: Colors.white), keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Target amount', labelStyle: TextStyle(color: AppTheme.textSecondary)),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: type,
              dropdownColor: AppTheme.cardDark,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(labelText: 'Type', labelStyle: TextStyle(color: AppTheme.textSecondary)),
              items: ['travel', 'home', 'car', 'education', 'business', 'other'].map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
              onChanged: (v) => type = v ?? 'travel',
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(onPressed: () async {
            if (tc.text.isEmpty) return;
            Navigator.pop(ctx);
            await context.read<LifeProvider>().createDream({
              'title': tc.text,
              'target_amount': double.tryParse(amc.text) ?? 0,
              'type': type,
            });
          }, child: const Text('Create')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dream Planner')),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddDialog,
        backgroundColor: AppTheme.purple,
        child: const Icon(Icons.add),
      ),
      body: Consumer<LifeProvider>(
        builder: (_, lp, __) {
          if (lp.loading) return const Center(child: CircularProgressIndicator());
          if (lp.dreams.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.rocket_launch, size: 64, color: AppTheme.textMuted),
                  const SizedBox(height: 16),
                  Text('No dreams yet', style: Theme.of(context).textTheme.bodyLarge),
                  const SizedBox(height: 8),
                  Text('Add your first dream!', style: Theme.of(context).textTheme.bodyMedium),
                ],
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: lp.dreams.length,
            itemBuilder: (_, i) => _buildDreamCard(context, lp.dreams[i]),
          );
        },
      ),
    );
  }

  Widget _buildDreamCard(BuildContext context, Dream d) {
    final pct = d.progress;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.purple.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.rocket_launch, color: AppTheme.purple, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(d.title, style: Theme.of(context).textTheme.titleMedium),
                      Text(d.type, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 11)),
                    ],
                  ),
                ),
                Text('\$${d.targetAmount.toStringAsFixed(0)}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(color: AppTheme.mintGreen)),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: pct / 100,
                backgroundColor: AppTheme.cardLight,
                valueColor: AlwaysStoppedAnimation<Color>(pct >= 100 ? AppTheme.mintGreen : AppTheme.purple),
                minHeight: 8,
              ),
            ),
            const SizedBox(height: 4),
            Text('${pct.toStringAsFixed(0)}% saved · \$${d.currentAmount.toStringAsFixed(0)}',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 11)),
          ],
        ),
      ),
    );
  }
}
