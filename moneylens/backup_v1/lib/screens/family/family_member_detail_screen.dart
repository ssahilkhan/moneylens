import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../config/theme.dart';
import '../../providers/family_provider.dart';
import '../../models/family_member.dart';
import '../../widgets/glass_card.dart';

class FamilyMemberDetailScreen extends StatefulWidget {
  final String memberId;
  const FamilyMemberDetailScreen({super.key, required this.memberId});

  @override
  State<FamilyMemberDetailScreen> createState() => _FamilyMemberDetailScreenState();
}

class _FamilyMemberDetailScreenState extends State<FamilyMemberDetailScreen> {
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FamilyProvider>();
    final member = provider.memberById(widget.memberId);

    if (member == null) {
      return Scaffold(
        backgroundColor: AppTheme.background,
        appBar: AppBar(title: const Text('Member Detail')),
        body: const Center(
          child: Text('Member not found', style: TextStyle(color: AppTheme.textSecondary)),
        ),
      );
    }

    final spending = provider.spendingForMember(member.name);
    final analytics = provider.analytics;
    final monthlyBreakdown = analytics?['monthlyBreakdown'] as Map<String, dynamic>? ?? {};

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text(member.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined, color: AppTheme.electricBlue),
            onPressed: () => _showEditDialog(member),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GlassCard(
              child: Column(
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppTheme.electricBlue, AppTheme.purple],
                      ),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Center(
                      child: Text(
                        member.name[0].toUpperCase(),
                        style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    member.name,
                    style: const TextStyle(color: AppTheme.textPrimary, fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.electricBlue.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      member.relationship,
                      style: const TextStyle(color: AppTheme.electricBlue, fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ),
                  if (member.birthday != null) ...[
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.cake_outlined, color: AppTheme.textMuted, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          DateFormat('MMM dd, yyyy').format(member.birthday!),
                          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 14),
                        ),
                      ],
                    ),
                  ],
                  if (member.notes != null && member.notes!.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      member.notes!,
                      style: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Spending Overview', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _statCard('Total Spent', '₹${spending.toStringAsFixed(0)}', AppTheme.orange),
                      _statCard('Transactions', '${_countTransactions(monthlyBreakdown, member.name)}', AppTheme.electricBlue),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (monthlyBreakdown.isNotEmpty)
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Monthly Breakdown', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 16),
                    ...monthlyBreakdown.entries.map((monthEntry) {
                      final memberData = monthEntry.value[member.name] as Map<String, dynamic>?;
                      if (memberData == null) return const SizedBox();
                      final total = (memberData['total'] ?? 0).toDouble();
                      final percentage = (memberData['percentage'] ?? 0).toDouble();
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                _formatMonthKey(monthEntry.key),
                                style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14),
                              ),
                            ),
                            Text(
                              '$percentage%',
                              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '₹${total.toStringAsFixed(0)}',
                              style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _statCard(String label, String value, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(value, style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
        ],
      ),
    );
  }

  String _formatMonthKey(String key) {
    final parts = key.split('-');
    if (parts.length == 2) {
      final month = int.tryParse(parts[1]) ?? 1;
      final year = int.tryParse(parts[0]) ?? 0;
      final months = [
        '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
      ];
      return '${months[month]} $year';
    }
    return key;
  }

  int _countTransactions(Map<String, dynamic> breakdown, String name) {
    int count = 0;
    for (final monthEntry in breakdown.entries) {
      if (monthEntry.value[name] != null) count++;
    }
    return count;
  }

  void _showEditDialog(dynamic member) {
    final nameCtrl = TextEditingController(text: member.name);
    final birthdayCtrl = TextEditingController(
      text: member.birthday != null
          ? '${member.birthday!.year.toString().padLeft(4, '0')}-${member.birthday!.month.toString().padLeft(2, '0')}-${member.birthday!.day.toString().padLeft(2, '0')}'
          : '',
    );
    final notesCtrl = TextEditingController(text: member.notes ?? '');
    String selectedRelationship = member.relationship;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.cardDark,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Edit Member', style: TextStyle(color: AppTheme.textPrimary)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Name', labelStyle: TextStyle(color: AppTheme.textSecondary)),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedRelationship,
                  dropdownColor: AppTheme.cardDark,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Relationship', labelStyle: TextStyle(color: AppTheme.textSecondary)),
                  items: const [
                    DropdownMenuItem(value: 'Father', child: Text('Father')),
                    DropdownMenuItem(value: 'Mother', child: Text('Mother')),
                    DropdownMenuItem(value: 'Brother', child: Text('Brother')),
                    DropdownMenuItem(value: 'Sister', child: Text('Sister')),
                    DropdownMenuItem(value: 'Spouse', child: Text('Spouse')),
                    DropdownMenuItem(value: 'Child', child: Text('Child')),
                    DropdownMenuItem(value: 'Grandmother', child: Text('Grandmother')),
                    DropdownMenuItem(value: 'Grandfather', child: Text('Grandfather')),
                    DropdownMenuItem(value: 'Friend', child: Text('Friend')),
                    DropdownMenuItem(value: 'Other', child: Text('Other')),
                  ],
                  onChanged: (v) => setDialogState(() => selectedRelationship = v ?? 'Other'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: birthdayCtrl,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Birthday (YYYY-MM-DD)', labelStyle: TextStyle(color: AppTheme.textSecondary)),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notesCtrl,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Notes', labelStyle: TextStyle(color: AppTheme.textSecondary)),
                  maxLines: 2,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: AppTheme.textSecondary))),
            ElevatedButton(
              onPressed: () {
                final name = nameCtrl.text.trim();
                if (name.isEmpty) return;
                DateTime? birthday;
                if (birthdayCtrl.text.trim().isNotEmpty) {
                  birthday = DateTime.tryParse(birthdayCtrl.text.trim());
                }
                context.read<FamilyProvider>().updateMember(FamilyMember(
                  id: member.id,
                  userId: member.userId,
                  name: name,
                  relationship: selectedRelationship,
                  birthday: birthday,
                  notes: notesCtrl.text.trim().isNotEmpty ? notesCtrl.text.trim() : null,
                  profilePicture: member.profilePicture,
                  createdAt: member.createdAt,
                ));
                Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}
