import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../config/theme.dart';
import '../../providers/family_provider.dart';
import '../../models/family_member.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/shimmer_loading.dart';

class FamilyMemberDetailScreen extends StatefulWidget {
  final String memberId;
  const FamilyMemberDetailScreen({super.key, required this.memberId});

  @override
  State<FamilyMemberDetailScreen> createState() => _FamilyMemberDetailScreenState();
}

class _FamilyMemberDetailScreenState extends State<FamilyMemberDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FamilyProvider>().loadMemberDetail(widget.memberId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FamilyProvider>();
    final member = provider.memberById(widget.memberId);
    final profile = provider.memberProfile;

    if (member == null) {
      return Scaffold(
        backgroundColor: AppTheme.background,
        appBar: AppBar(title: const Text('Member Detail')),
        body: const Center(child: Text('Member not found', style: TextStyle(color: AppTheme.textSecondary))),
      );
    }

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
      body: provider.isLoading
          ? const ShimmerCard()
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildProfileHeader(member),
                  const SizedBox(height: 16),
                  if (profile != null) _buildFinancialSummary(profile),
                  const SizedBox(height: 16),
                  if (profile != null) _buildDetailedProfile(profile, member),
                  const SizedBox(height: 40),
                ],
              ),
            ),
    );
  }

  Widget _buildProfileHeader(FamilyMember member) {
    return GlassCard(
      child: Column(
        children: [
          Container(
            width: 72, height: 72,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [AppTheme.electricBlue, AppTheme.purple]),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Center(
              child: Text(member.name[0].toUpperCase(),
                style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 16),
          Text(member.name, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.electricBlue.withOpacity(0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(member.relationship, style: const TextStyle(color: AppTheme.electricBlue, fontSize: 13, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (member.occupation != null) ...[
                const Icon(Icons.work_outline, color: AppTheme.textMuted, size: 14),
                const SizedBox(width: 4),
                Text(member.occupation!, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
                const SizedBox(width: 16),
              ],
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: member.status == 'active' ? AppTheme.mintGreen.withOpacity(0.12) : AppTheme.textMuted.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  member.status == 'active' ? 'Active' : 'Inactive',
                  style: TextStyle(
                    color: member.status == 'active' ? AppTheme.mintGreen : AppTheme.textMuted,
                    fontSize: 12, fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          if (member.birthday != null) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.cake_outlined, color: AppTheme.textMuted, size: 14),
                const SizedBox(width: 4),
                Text(DateFormat('MMM dd, yyyy').format(member.birthday!), style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
              ],
            ),
          ],
          if (member.phone != null || member.email != null) ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (member.phone != null) ...[
                  const Icon(Icons.phone_outlined, color: AppTheme.textMuted, size: 14),
                  const SizedBox(width: 4),
                  Text(member.phone!, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                  const SizedBox(width: 16),
                ],
                if (member.email != null) ...[
                  const Icon(Icons.email_outlined, color: AppTheme.textMuted, size: 14),
                  const SizedBox(width: 4),
                  Text(member.email!, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                ],
              ],
            ),
          ],
          if (member.notes != null && member.notes!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(member.notes!, style: const TextStyle(color: AppTheme.textMuted, fontSize: 13), textAlign: TextAlign.center),
          ],
        ],
      ),
    );
  }

  Widget _buildFinancialSummary(Map<String, dynamic> profile) {
    final income = _pDouble(profile['income_summary']);
    final expense = _pDouble(profile['expense_summary']);
    final savings = _pDouble(profile['savings']);
    final investments = _pDouble(profile['investments']);
    final netWorth = _pDouble(profile['net_worth']);

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Financial Summary', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 16),
          Row(
            children: [
              _statCard('Income', '₹${_fmt(income)}', AppTheme.mintGreen),
              _statCard('Expenses', '₹${_fmt(expense)}', AppTheme.orange),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _statCard('Savings', '₹${_fmt(savings)}', AppTheme.electricBlue),
              _statCard('Investments', '₹${_fmt(investments)}', AppTheme.purple),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(color: AppTheme.cardLight, height: 1),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.account_balance, color: AppTheme.textSecondary, size: 16),
              const SizedBox(width: 6),
              const Text('Net Worth: ', style: TextStyle(color: AppTheme.textSecondary, fontSize: 14)),
              Text('₹${_fmt(netWorth)}', style: const TextStyle(color: AppTheme.mintGreen, fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailedProfile(Map<String, dynamic> profile, FamilyMember member) {
    final goals = profile['goals'] as List? ?? [];
    final sharedExpenses = _pDouble(profile['shared_expenses']);
    final tripsCount = profile['trips_count'] as int? ?? 0;
    final efContributions = _pDouble(profile['emergency_fund_contributions']);

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Details', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 16),
          _detailRow(Icons.shopping_bag_outlined, 'Shared Expenses', '₹${_fmt(sharedExpenses)}', AppTheme.orange),
          const Divider(color: AppTheme.cardLight, height: 16),
          _detailRow(Icons.flight, 'Trips', '$tripsCount trips', AppTheme.electricBlue),
          const Divider(color: AppTheme.cardLight, height: 16),
          _detailRow(Icons.savings_outlined, 'Emergency Fund', '₹${_fmt(efContributions)}', AppTheme.purple),
          if (goals.isNotEmpty) ...[
            const Divider(color: AppTheme.cardLight, height: 16),
            const SizedBox(height: 8),
            const Text('Goals', style: TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            ...goals.take(5).map((g) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Text(g['emoji'] ?? '🎯', style: const TextStyle(fontSize: 16)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(g['title'] ?? '', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13)),
                        Text('₹${_fmt(_pDouble(g['target_amount']))}', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
                      ],
                    ),
                  ),
                  Text('₹${_fmt(_pDouble(g['contributed']))}', style: const TextStyle(color: AppTheme.mintGreen, fontSize: 13, fontWeight: FontWeight.w600)),
                ],
              ),
            )),
          ],
        ],
      ),
    );
  }

  Widget _statCard(String label, String value, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(value, style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String value, Color color) {
    return Row(
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 10),
        Expanded(child: Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13))),
        Text(value, style: TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
      ],
    );
  }

  void _showEditDialog(FamilyMember member) {
    final nameCtrl = TextEditingController(text: member.name);
    final birthdayCtrl = TextEditingController(
      text: member.birthday != null ? DateFormat('yyyy-MM-dd').format(member.birthday!) : '',
    );
    final notesCtrl = TextEditingController(text: member.notes ?? '');
    final occupationCtrl = TextEditingController(text: member.occupation ?? '');
    final phoneCtrl = TextEditingController(text: member.phone ?? '');
    final emailCtrl = TextEditingController(text: member.email ?? '');
    final incomeCtrl = TextEditingController(text: member.monthlyIncome > 0 ? member.monthlyIncome.toString() : '');
    String selectedRelationship = member.relationship;
    String selectedStatus = member.status;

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
                TextField(controller: nameCtrl, style: const TextStyle(color: AppTheme.textPrimary), decoration: const InputDecoration(labelText: 'Full Name')),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: selectedRelationship, dropdownColor: AppTheme.cardDark,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Relationship'),
                  items: ['Father','Mother','Brother','Sister','Son','Daughter','Spouse','Grandfather','Grandmother','Other'].map((r) =>
                    DropdownMenuItem(value: r, child: Text(r))
                  ).toList(),
                  onChanged: (v) => setDialogState(() => selectedRelationship = v ?? 'Other'),
                ),
                const SizedBox(height: 8),
                TextField(controller: occupationCtrl, style: const TextStyle(color: AppTheme.textPrimary), decoration: const InputDecoration(labelText: 'Occupation')),
                const SizedBox(height: 8),
                TextField(controller: phoneCtrl, style: const TextStyle(color: AppTheme.textPrimary), decoration: const InputDecoration(labelText: 'Phone')),
                const SizedBox(height: 8),
                TextField(controller: emailCtrl, style: const TextStyle(color: AppTheme.textPrimary), decoration: const InputDecoration(labelText: 'Email')),
                const SizedBox(height: 8),
                TextField(controller: incomeCtrl, keyboardType: TextInputType.number, style: const TextStyle(color: AppTheme.textPrimary), decoration: const InputDecoration(labelText: 'Monthly Income (₹)')),
                const SizedBox(height: 8),
                TextField(controller: birthdayCtrl, style: const TextStyle(color: AppTheme.textPrimary), decoration: const InputDecoration(labelText: 'Birthday (YYYY-MM-DD)')),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: selectedStatus, dropdownColor: AppTheme.cardDark,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: ['active','inactive'].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                  onChanged: (v) => setDialogState(() => selectedStatus = v ?? 'active'),
                ),
                const SizedBox(height: 8),
                TextField(controller: notesCtrl, style: const TextStyle(color: AppTheme.textPrimary), decoration: const InputDecoration(labelText: 'Notes'), maxLines: 2),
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
                if (birthdayCtrl.text.trim().isNotEmpty) birthday = DateTime.tryParse(birthdayCtrl.text.trim());
                context.read<FamilyProvider>().updateMember(FamilyMember(
                  id: member.id, userId: member.userId,
                  name: name, relationship: selectedRelationship,
                  occupation: occupationCtrl.text.trim().isNotEmpty ? occupationCtrl.text.trim() : null,
                  phone: phoneCtrl.text.trim().isNotEmpty ? phoneCtrl.text.trim() : null,
                  email: emailCtrl.text.trim().isNotEmpty ? emailCtrl.text.trim() : null,
                  monthlyIncome: double.tryParse(incomeCtrl.text.trim()) ?? 0,
                  birthday: birthday, status: selectedStatus,
                  notes: notesCtrl.text.trim().isNotEmpty ? notesCtrl.text.trim() : null,
                  profilePicture: member.profilePicture, createdAt: member.createdAt,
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

  double _pDouble(dynamic v) {
    if (v == null) return 0;
    if (v is double) return v;
    if (v is int) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0;
  }

  String _fmt(double v) => v >= 100000 ? '${(v / 100000).toStringAsFixed(1)}L' : v.toStringAsFixed(0);
}
