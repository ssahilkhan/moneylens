import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../config/theme.dart';
import '../../providers/family_provider.dart';
import '../../models/family_goal.dart';
import '../../widgets/glass_card.dart';

class FamilyGoalsScreen extends StatefulWidget {
  const FamilyGoalsScreen({super.key});

  @override
  State<FamilyGoalsScreen> createState() => _FamilyGoalsScreenState();
}

class _FamilyGoalsScreenState extends State<FamilyGoalsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FamilyProvider>().loadFamilyGoals();
      context.read<FamilyProvider>().loadMembers();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FamilyProvider>();
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Family Goals')),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppTheme.electricBlue,
        onPressed: () => _showAddGoalDialog(),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: RefreshIndicator(
        onRefresh: () => provider.loadFamilyGoals(),
        child: provider.isLoading && provider.familyGoals.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : provider.familyGoals.isEmpty
                ? Center(
                    child: GlassCard(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.flag_outlined, color: AppTheme.textMuted, size: 48),
                          const SizedBox(height: 16),
                          const Text('No family goals yet', style: TextStyle(color: AppTheme.textSecondary, fontSize: 16)),
                          const SizedBox(height: 8),
                          const Text('Create goals your whole family can contribute to', style: TextStyle(color: AppTheme.textMuted, fontSize: 13)),
                          const SizedBox(height: 20),
                          ElevatedButton.icon(
                            onPressed: () => _showAddGoalDialog(),
                            icon: const Icon(Icons.add),
                            label: const Text('Create Goal'),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(20),
                    itemCount: provider.familyGoals.length,
                    itemBuilder: (ctx, i) => _buildGoalCard(provider.familyGoals[i]),
                  ),
      ),
    );
  }

  Widget _buildGoalCard(FamilyGoal goal) {
    final progress = goal.progress;
    final progressPct = (progress * 100).toStringAsFixed(0);

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(goal.emoji ?? '🎯', style: const TextStyle(fontSize: 28)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(goal.title, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 18, fontWeight: FontWeight.w600)),
                      Text(goal.category, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: progress >= 1.0 ? AppTheme.mintGreen.withOpacity(0.15) : AppTheme.electricBlue.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$progressPct%',
                    style: TextStyle(
                      color: progress >= 1.0 ? AppTheme.mintGreen : AppTheme.electricBlue,
                      fontWeight: FontWeight.bold, fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress,
                backgroundColor: AppTheme.cardLight,
                valueColor: AlwaysStoppedAnimation<Color>(
                  progress >= 1.0 ? AppTheme.mintGreen : progress >= 0.5 ? AppTheme.electricBlue : AppTheme.orange,
                ),
                minHeight: 10,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('₹${_fmt(goal.currentAmount)}', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
                    Text('of ₹${_fmt(goal.targetAmount)}', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('₹${_fmt(goal.remaining)}', style: const TextStyle(color: AppTheme.orange, fontSize: 14, fontWeight: FontWeight.w600)),
                    Text(goal.remainingTime.isNotEmpty ? goal.remainingTime : 'No deadline', style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
                  ],
                ),
              ],
            ),
            if (goal.contributors != null && goal.contributors!.isNotEmpty) ...[
              const Divider(color: AppTheme.cardLight, height: 24),
              const Text('Contributors', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
              const SizedBox(height: 8),
              ...goal.contributors!.take(5).map((c) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    Container(
                      width: 28, height: 28,
                      decoration: BoxDecoration(
                        color: AppTheme.electricBlue.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Center(child: Text(c.memberName?[0] ?? '?', style: const TextStyle(color: AppTheme.electricBlue, fontWeight: FontWeight.bold, fontSize: 12))),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(c.memberName ?? 'Unknown', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13)),
                    ),
                    Text('₹${_fmt(c.amount)}', style: const TextStyle(color: AppTheme.mintGreen, fontSize: 13, fontWeight: FontWeight.w600)),
                  ],
                ),
              )),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showAddContributionDialog(goal),
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Contribute', style: TextStyle(fontSize: 12)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.electricBlue,
                      side: const BorderSide(color: AppTheme.electricBlue),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 18, color: AppTheme.textMuted),
                  onPressed: () => _showEditGoalDialog(goal),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 18, color: AppTheme.red),
                  onPressed: () => _confirmDelete(goal),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showAddGoalDialog() {
    final titleCtl = TextEditingController();
    final targetCtl = TextEditingController();
    final deadlineCtl = TextEditingController();
    String selectedCategory = 'General';
    String selectedEmoji = '🎯';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          backgroundColor: AppTheme.cardDark,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Create Family Goal', style: TextStyle(color: AppTheme.textPrimary)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtl,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Goal Title', labelStyle: TextStyle(color: AppTheme.textSecondary)),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: targetCtl,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Target Amount (₹)', labelStyle: TextStyle(color: AppTheme.textSecondary), prefixText: '₹ '),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: deadlineCtl,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Deadline (YYYY-MM-DD)', labelStyle: TextStyle(color: AppTheme.textSecondary)),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedCategory,
                  dropdownColor: AppTheme.cardDark,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Category', labelStyle: TextStyle(color: AppTheme.textSecondary)),
                  items: ['General', 'House', 'Car', 'Education', 'Vacation', 'Marriage', 'Emergency', 'Investment'].map((c) =>
                    DropdownMenuItem(value: c, child: Text(c))
                  ).toList(),
                  onChanged: (v) => setState(() => selectedCategory = v ?? 'General'),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: ['🎯', '🏠', '🚗', '🎓', '✈️', '💍', '💰', '🏥'].map((e) => GestureDetector(
                    onTap: () => setState(() => selectedEmoji = e),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: selectedEmoji == e ? AppTheme.electricBlue.withOpacity(0.2) : AppTheme.cardLight,
                        borderRadius: BorderRadius.circular(8),
                        border: selectedEmoji == e ? Border.all(color: AppTheme.electricBlue) : null,
                      ),
                      child: Text(e, style: const TextStyle(fontSize: 24)),
                    ),
                  )).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: AppTheme.textSecondary))),
            ElevatedButton(
              onPressed: () {
                final title = titleCtl.text.trim();
                final target = double.tryParse(targetCtl.text.trim());
                if (title.isEmpty || target == null || target <= 0) return;
                DateTime? deadline;
                if (deadlineCtl.text.trim().isNotEmpty) deadline = DateTime.tryParse(deadlineCtl.text.trim());
                context.read<FamilyProvider>().addFamilyGoal({
                  'title': title,
                  'emoji': selectedEmoji,
                  'target_amount': target,
                  'deadline': deadline != null ? '${deadline.year.toString().padLeft(4, '0')}-${deadline.month.toString().padLeft(2, '0')}-${deadline.day.toString().padLeft(2, '0')}' : null,
                  'category': selectedCategory,
                });
                Navigator.pop(ctx);
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddContributionDialog(FamilyGoal goal) {
    final amountCtl = TextEditingController();
    final provider = context.read<FamilyProvider>();
    String? selectedMemberId;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          backgroundColor: AppTheme.cardDark,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('Contribute to ${goal.title}', style: const TextStyle(color: AppTheme.textPrimary)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: selectedMemberId,
                dropdownColor: AppTheme.cardDark,
                style: const TextStyle(color: AppTheme.textPrimary),
                decoration: const InputDecoration(labelText: 'Member', labelStyle: TextStyle(color: AppTheme.textSecondary)),
                items: provider.members.map((m) => DropdownMenuItem(value: m.id, child: Text(m.name))).toList(),
                onChanged: (v) => setState(() => selectedMemberId = v),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: amountCtl,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: AppTheme.textPrimary),
                decoration: const InputDecoration(labelText: 'Amount (₹)', labelStyle: TextStyle(color: AppTheme.textSecondary), prefixText: '₹ '),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: AppTheme.textSecondary))),
            ElevatedButton(
              onPressed: () {
                final amount = double.tryParse(amountCtl.text.trim());
                if (selectedMemberId == null || amount == null || amount <= 0) return;
                provider.addGoalContribution({
                  'goal_id': goal.id,
                  'member_id': selectedMemberId,
                  'amount': amount,
                });
                Navigator.pop(ctx);
              },
              child: const Text('Contribute'),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditGoalDialog(FamilyGoal goal) {
    final titleCtl = TextEditingController(text: goal.title);
    final targetCtl = TextEditingController(text: goal.targetAmount.toString());
    final deadlineCtl = TextEditingController(
      text: goal.deadline != null ? DateFormat('yyyy-MM-dd').format(goal.deadline!) : '',
    );
    String selectedCategory = goal.category;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          backgroundColor: AppTheme.cardDark,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Edit Goal', style: TextStyle(color: AppTheme.textPrimary)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtl,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Goal Title', labelStyle: TextStyle(color: AppTheme.textSecondary)),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: targetCtl,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Target Amount (₹)', labelStyle: TextStyle(color: AppTheme.textSecondary)),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: deadlineCtl,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Deadline (YYYY-MM-DD)', labelStyle: TextStyle(color: AppTheme.textSecondary)),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedCategory,
                  dropdownColor: AppTheme.cardDark,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Category', labelStyle: TextStyle(color: AppTheme.textSecondary)),
                  items: ['General', 'House', 'Car', 'Education', 'Vacation', 'Marriage', 'Emergency'].map((c) =>
                    DropdownMenuItem(value: c, child: Text(c))
                  ).toList(),
                  onChanged: (v) => setState(() => selectedCategory = v ?? 'General'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: AppTheme.textSecondary))),
            ElevatedButton(
              onPressed: () {
                final title = titleCtl.text.trim();
                final target = double.tryParse(targetCtl.text.trim());
                if (title.isEmpty || target == null || target <= 0) return;
                DateTime? deadline;
                if (deadlineCtl.text.trim().isNotEmpty) deadline = DateTime.tryParse(deadlineCtl.text.trim());
                context.read<FamilyProvider>().updateFamilyGoal(goal.id!, {
                  'title': title,
                  'target_amount': target,
                  'deadline': deadline != null ? DateFormat('yyyy-MM-dd').format(deadline) : null,
                  'category': selectedCategory,
                });
                Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(FamilyGoal goal) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Goal', style: TextStyle(color: AppTheme.textPrimary)),
        content: Text('Delete "${goal.title}"?', style: const TextStyle(color: AppTheme.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: AppTheme.textSecondary))),
          TextButton(
            onPressed: () { context.read<FamilyProvider>().deleteFamilyGoal(goal.id!); Navigator.pop(ctx); },
            child: const Text('Delete', style: TextStyle(color: AppTheme.red)),
          ),
        ],
      ),
    );
  }

  String _fmt(double v) => v >= 100000 ? '${(v / 100000).toStringAsFixed(1)}L' : v.toStringAsFixed(0);
}
