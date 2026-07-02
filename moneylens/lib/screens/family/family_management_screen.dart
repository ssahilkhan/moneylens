import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../providers/family_provider.dart';
import '../../services/pdf_service.dart';
import '../../models/family_member.dart';
import '../../models/family_group.dart';
import '../../widgets/glass_card.dart';
import 'family_member_detail_screen.dart';
import 'family_group_detail_screen.dart';

class FamilyManagementScreen extends StatefulWidget {
  const FamilyManagementScreen({super.key});

  @override
  State<FamilyManagementScreen> createState() => _FamilyManagementScreenState();
}

class _FamilyManagementScreenState extends State<FamilyManagementScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<FamilyProvider>();
      provider.loadMembers();
      provider.loadGroups();
      provider.loadDashboard();
      provider.loadAnalytics();
      provider.loadAIInsights();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FamilyProvider>();

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Family Finance'),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf, color: AppTheme.mintGreen),
            tooltip: 'Export PDF',
            onPressed: () async {
              try {
                await PdfService().incomeReport();
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error: $e'), backgroundColor: AppTheme.red),
                  );
                }
              }
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.electricBlue,
          labelColor: AppTheme.electricBlue,
          unselectedLabelColor: AppTheme.textMuted,
          tabs: const [
            Tab(icon: Icon(Icons.people_outline), text: 'Members'),
            Tab(icon: Icon(Icons.group_outlined), text: 'Groups'),
            Tab(icon: Icon(Icons.analytics_outlined), text: 'Analytics'),
            Tab(icon: Icon(Icons.auto_awesome), text: 'AI Insights'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildMembersTab(provider),
          _buildGroupsTab(provider),
          _buildAnalyticsTab(provider),
          _buildInsightsTab(provider),
        ],
      ),
      floatingActionButton: _buildFab(provider),
    );
  }

  Widget _buildInsightsTab(FamilyProvider provider) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildAiInsightsSection(provider),
        ],
      ),
    );
  }

  Widget _buildAiInsightsSection(FamilyProvider provider) {
    if (provider.aiInsights.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (provider.members.isNotEmpty && provider.aiInsights.isEmpty) {
          provider.loadAIInsights();
        }
      });
      return GlassCard(
        child: Column(
          children: [
            const Icon(Icons.auto_awesome, color: AppTheme.textMuted, size: 32),
            const SizedBox(height: 12),
            const Text('No insights yet', style: TextStyle(color: AppTheme.textSecondary)),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: () => provider.loadAIInsights(),
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('Generate Insights'),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('AI Family Insights', style: TextStyle(color: AppTheme.textPrimary, fontSize: 18, fontWeight: FontWeight.w600)),
            IconButton(
              icon: const Icon(Icons.refresh, color: AppTheme.textMuted, size: 20),
              onPressed: () => provider.loadAIInsights(),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...provider.aiInsights.map((insight) {
          Color bgColor;
          IconData icon;
          switch (insight['type']?.toString() ?? '') {
            case 'income_share': case 'top_earner':
              bgColor = AppTheme.mintGreen; icon = Icons.trending_up; break;
            case 'top_expense_category': case 'member_expense_change':
              bgColor = AppTheme.orange; icon = Icons.shopping_bag; break;
            case 'goal_progress':
              bgColor = AppTheme.electricBlue; icon = Icons.flag; break;
            case 'emergency_fund':
              bgColor = AppTheme.purple; icon = Icons.savings; break;
            case 'savings_rate':
              bgColor = AppTheme.mintGreen; icon = Icons.account_balance; break;
            default:
              bgColor = AppTheme.textSecondary; icon = Icons.lightbulb; break;
          }
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GlassCard(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 32, height: 32,
                    decoration: BoxDecoration(color: bgColor.withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
                    child: Icon(icon, color: bgColor, size: 16),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      insight['message']?.toString() ?? '',
                      style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 16),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('AI Actions', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              _aiActionButton('How can our family save more?', Icons.savings, AppTheme.mintGreen),
              _aiActionButton('Who contributes most?', Icons.people, AppTheme.electricBlue),
              _aiActionButton('Which category is wasting money?', Icons.shopping_bag, AppTheme.orange),
              _aiActionButton('How soon can we buy a house?', Icons.home, AppTheme.purple),
              _aiActionButton('Which goal should we prioritize?', Icons.flag, AppTheme.red),
            ],
          ),
        ),
      ],
    );
  }

  Widget _aiActionButton(String label, IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('AI: $label'), duration: const Duration(seconds: 2)),
          );
        },
        child: Row(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 8),
            Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
            const Spacer(),
            const Icon(Icons.chevron_right, color: AppTheme.textMuted, size: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildFab(FamilyProvider provider) {
    final tab = _tabController.index;
    if (tab == 2) return const SizedBox();

    return FloatingActionButton(
      backgroundColor: AppTheme.electricBlue,
      onPressed: () {
        if (tab == 0) {
          _showAddMemberDialog(context);
        } else if (tab == 1) {
          _showCreateGroupDialog(context);
        }
      },
      child: Icon(
        tab == 0 ? Icons.person_add : Icons.group_add,
        color: Colors.white,
      ),
    );
  }

  Widget _buildMembersTab(FamilyProvider provider) {
    if (provider.isLoading && provider.members.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.members.isEmpty) {
      return Center(
        child: GlassCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.people_outline, color: AppTheme.textMuted, size: 48),
              const SizedBox(height: 16),
              const Text('No family members yet', style: TextStyle(color: AppTheme.textSecondary, fontSize: 16)),
              const SizedBox(height: 8),
              const Text('Add members to track their spending', style: TextStyle(color: AppTheme.textMuted, fontSize: 13)),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () => _showAddMemberDialog(context),
                icon: const Icon(Icons.add),
                label: const Text('Add Member'),
              ),
            ],
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: provider.members.map((member) => _buildMemberCard(context, member)).toList(),
      ),
    );
  }

  Widget _buildMemberCard(BuildContext context, FamilyMember member) {
    final provider = context.read<FamilyProvider>();
    final spending = provider.analytics != null
        ? (((provider.analytics!['individualSpending'] as Map?) ?? {})[member.name] ?? 0).toDouble()
        : 0.0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCardTappable(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => FamilyMemberDetailScreen(memberId: member.id!),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.electricBlue, AppTheme.purple],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Text(
                  member.name[0].toUpperCase(),
                  style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    member.name,
                    style: const TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    member.relationship,
                    style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                  ),
                  if (spending > 0)
                    Text(
                      '₹${spending.toStringAsFixed(0)} spent',
                      style: const TextStyle(color: AppTheme.orange, fontSize: 12),
                    ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.edit_outlined, color: AppTheme.textMuted, size: 20),
              onPressed: () => _showEditMemberDialog(context, member),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: AppTheme.red, size: 20),
              onPressed: () => _confirmDeleteMember(context, member),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGroupsTab(FamilyProvider provider) {
    if (provider.isLoading && provider.groups.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.groups.isEmpty) {
      return Center(
        child: GlassCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.group_outlined, color: AppTheme.textMuted, size: 48),
              const SizedBox(height: 16),
              const Text('No groups yet', style: TextStyle(color: AppTheme.textSecondary, fontSize: 16)),
              const SizedBox(height: 8),
              const Text('Create groups to track shared spending', style: TextStyle(color: AppTheme.textMuted, fontSize: 13)),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () => _showCreateGroupDialog(context),
                icon: const Icon(Icons.add),
                label: const Text('Create Group'),
              ),
            ],
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: provider.groups.map((group) => _buildGroupCard(context, group)).toList(),
      ),
    );
  }

  Widget _buildGroupCard(BuildContext context, FamilyGroup group) {
    final provider = context.read<FamilyProvider>();
    final spending = provider.spendingForGroup(group.memberIds);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCardTappable(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => FamilyGroupDetailScreen(groupId: group.id!),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppTheme.mintGreen.withOpacity(0.15),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Center(
                child: Icon(Icons.group, color: AppTheme.mintGreen, size: 24),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    group.name,
                    style: const TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${group.memberIds.length} members',
                    style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                  ),
                  if (spending > 0)
                    Text(
                      '₹${spending.toStringAsFixed(0)} total spending',
                      style: const TextStyle(color: AppTheme.orange, fontSize: 12),
                    ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: AppTheme.red, size: 20),
              onPressed: () => _confirmDeleteGroup(context, group),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnalyticsTab(FamilyProvider provider) {
    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final analytics = provider.analytics;
    if (analytics == null || provider.members.isEmpty) {
      return Center(
        child: GlassCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.analytics_outlined, color: AppTheme.textMuted, size: 48),
              const SizedBox(height: 16),
              const Text('No analytics available', style: TextStyle(color: AppTheme.textSecondary, fontSize: 16)),
              const SizedBox(height: 8),
              const Text('Add members and expenses to see analytics', style: TextStyle(color: AppTheme.textMuted, fontSize: 13)),
            ],
          ),
        ),
      );
    }

    final individualSpending = analytics['individualSpending'] as Map<String, dynamic>? ?? {};
    final totalSpending = analytics['totalFamilySpending'] ?? 0.0;
    final topCategories = analytics['topCategories'] as Map<String, dynamic>? ?? {};
    final recentTransactions = analytics['recentTransactions'] as List? ?? [];
    final orphanExpenses = analytics['orphanExpenses'] as List? ?? [];
    final topSpendingMember = analytics['topSpendingMember'] as String?;

    final sortedMembers = individualSpending.entries.toList()
      ..sort((a, b) => (b.value as num).compareTo(a.value as num));

    final sortedCategories = topCategories.entries.toList()
      ..sort((a, b) => (b.value as num).compareTo(a.value as num));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Spending Summary', style: TextStyle(color: AppTheme.textPrimary, fontSize: 18, fontWeight: FontWeight.w600)),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _analyticsStat('Total Spending', '₹${(totalSpending as num).toStringAsFixed(0)}', AppTheme.orange),
                    _analyticsStat('Members', '${provider.members.length}', AppTheme.electricBlue),
                    if (topSpendingMember != null)
                      _analyticsStat('Top Spender', topSpendingMember, AppTheme.purple),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (sortedMembers.isNotEmpty)
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Individual Spending', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 16),
                  ...sortedMembers.map((entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(entry.key, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14)),
                        ),
                        Text(
                          '₹${(entry.value as num).toStringAsFixed(0)}',
                          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 14),
                        ),
                      ],
                    ),
                  )),
                ],
              ),
            ),
          const SizedBox(height: 16),
          if (sortedCategories.isNotEmpty)
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Top Categories', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 16),
                  ...sortedCategories.take(5).map((entry) {
                    final percentage = totalSpending > 0
                        ? (entry.value / totalSpending * 100)
                        : 0;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(entry.key, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14)),
                              Text(
                                '₹${(entry.value as num).toStringAsFixed(0)}',
                                style: const TextStyle(color: AppTheme.textSecondary, fontSize: 14),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: (percentage / 100).clamp(0.0, 1.0),
                              backgroundColor: AppTheme.cardLight,
                              valueColor: AlwaysStoppedAnimation<Color>(_getCategoryColor(entry.key)),
                              minHeight: 6,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          const SizedBox(height: 16),
          if (recentTransactions.isNotEmpty)
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Recent Transactions', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 16),
                  ...recentTransactions.take(5).map((t) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Container(
                          width: 36, height: 36,
                          decoration: BoxDecoration(
                            color: AppTheme.cardLight,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Center(
                            child: Text(
                              _getCategoryEmoji(t['category']?.toString() ?? ''),
                              style: const TextStyle(fontSize: 16),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${t['beneficiary_name'] ?? 'Unknown'} • ${t['category'] ?? ''}',
                                style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13),
                              ),
                              if (t['note'] != null && t['note'].toString().isNotEmpty)
                                Text(
                                  t['note'].toString(),
                                  style: const TextStyle(color: AppTheme.textMuted, fontSize: 11),
                                ),
                            ],
                          ),
                        ),
                        Text(
                          '₹${(t['amount'] ?? 0).toStringAsFixed(0)}',
                          style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  )),
                ],
              ),
            ),
          if (orphanExpenses.isNotEmpty) ...[
            const SizedBox(height: 16),
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Uncategorized Expenses', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Text(
                    '${orphanExpenses.length} expense(s) with beneficiaries not in your family list',
                    style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _analyticsStat(String label, String value, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(value, style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
        ],
      ),
    );
  }

  void _showAddMemberDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final birthdayCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    final occupationCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final incomeCtrl = TextEditingController();
    String selectedRelationship = 'Other';
    String selectedStatus = 'active';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.cardDark,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Add Family Member', style: TextStyle(color: AppTheme.textPrimary)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Full Name *', labelStyle: TextStyle(color: AppTheme.textSecondary)),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedRelationship,
                  dropdownColor: AppTheme.cardDark,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Relationship *', labelStyle: TextStyle(color: AppTheme.textSecondary)),
                  items: const [
                    DropdownMenuItem(value: 'Father', child: Text('Father')),
                    DropdownMenuItem(value: 'Mother', child: Text('Mother')),
                    DropdownMenuItem(value: 'Brother', child: Text('Brother')),
                    DropdownMenuItem(value: 'Sister', child: Text('Sister')),
                    DropdownMenuItem(value: 'Son', child: Text('Son')),
                    DropdownMenuItem(value: 'Daughter', child: Text('Daughter')),
                    DropdownMenuItem(value: 'Spouse', child: Text('Spouse')),
                    DropdownMenuItem(value: 'Grandfather', child: Text('Grandfather')),
                    DropdownMenuItem(value: 'Grandmother', child: Text('Grandmother')),
                    DropdownMenuItem(value: 'Other', child: Text('Other')),
                  ],
                  onChanged: (v) => setDialogState(() => selectedRelationship = v ?? 'Other'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: occupationCtrl,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Occupation', labelStyle: TextStyle(color: AppTheme.textSecondary)),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Phone Number', labelStyle: TextStyle(color: AppTheme.textSecondary)),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Email', labelStyle: TextStyle(color: AppTheme.textSecondary)),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: incomeCtrl,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Monthly Income (₹)', labelStyle: TextStyle(color: AppTheme.textSecondary)),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: birthdayCtrl,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Date of Birth (YYYY-MM-DD)', labelStyle: TextStyle(color: AppTheme.textSecondary)),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedStatus,
                  dropdownColor: AppTheme.cardDark,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Status', labelStyle: TextStyle(color: AppTheme.textSecondary)),
                  items: const [
                    DropdownMenuItem(value: 'active', child: Text('Active')),
                    DropdownMenuItem(value: 'inactive', child: Text('Inactive')),
                  ],
                  onChanged: (v) => setDialogState(() => selectedStatus = v ?? 'active'),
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
              onPressed: () async {
                final name = nameCtrl.text.trim();
                if (name.isEmpty) return;
                DateTime? birthday;
                if (birthdayCtrl.text.trim().isNotEmpty) birthday = DateTime.tryParse(birthdayCtrl.text.trim());
                final provider = context.read<FamilyProvider>();
                final ok = await provider.addMember(FamilyMember(
                  userId: '',
                  name: name,
                  relationship: selectedRelationship,
                  occupation: occupationCtrl.text.trim().isNotEmpty ? occupationCtrl.text.trim() : null,
                  phone: phoneCtrl.text.trim().isNotEmpty ? phoneCtrl.text.trim() : null,
                  email: emailCtrl.text.trim().isNotEmpty ? emailCtrl.text.trim() : null,
                  monthlyIncome: double.tryParse(incomeCtrl.text.trim()) ?? 0,
                  birthday: birthday,
                  status: selectedStatus,
                  notes: notesCtrl.text.trim().isNotEmpty ? notesCtrl.text.trim() : null,
                ));
                if (!ctx.mounted) return;
                if (!ok) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(content: Text(provider.error ?? 'Failed to add member'), backgroundColor: Colors.red),
                  );
                  return;
                }
                Navigator.pop(ctx);
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditMemberDialog(BuildContext context, FamilyMember member) {
    final nameCtrl = TextEditingController(text: member.name);
    final birthdayCtrl = TextEditingController(
      text: member.birthday != null
          ? '${member.birthday!.year.toString().padLeft(4, '0')}-${member.birthday!.month.toString().padLeft(2, '0')}-${member.birthday!.day.toString().padLeft(2, '0')}'
          : '',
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
                TextField(
                  controller: nameCtrl,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Full Name', labelStyle: TextStyle(color: AppTheme.textSecondary)),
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
                    DropdownMenuItem(value: 'Son', child: Text('Son')),
                    DropdownMenuItem(value: 'Daughter', child: Text('Daughter')),
                    DropdownMenuItem(value: 'Spouse', child: Text('Spouse')),
                    DropdownMenuItem(value: 'Grandfather', child: Text('Grandfather')),
                    DropdownMenuItem(value: 'Grandmother', child: Text('Grandmother')),
                    DropdownMenuItem(value: 'Other', child: Text('Other')),
                  ],
                  onChanged: (v) => setDialogState(() => selectedRelationship = v ?? 'Other'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: occupationCtrl,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Occupation', labelStyle: TextStyle(color: AppTheme.textSecondary)),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Phone', labelStyle: TextStyle(color: AppTheme.textSecondary)),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Email', labelStyle: TextStyle(color: AppTheme.textSecondary)),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: incomeCtrl,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Monthly Income (₹)', labelStyle: TextStyle(color: AppTheme.textSecondary)),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: birthdayCtrl,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Date of Birth (YYYY-MM-DD)', labelStyle: TextStyle(color: AppTheme.textSecondary)),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedStatus,
                  dropdownColor: AppTheme.cardDark,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Status', labelStyle: TextStyle(color: AppTheme.textSecondary)),
                  items: const [
                    DropdownMenuItem(value: 'active', child: Text('Active')),
                    DropdownMenuItem(value: 'inactive', child: Text('Inactive')),
                  ],
                  onChanged: (v) => setDialogState(() => selectedStatus = v ?? 'active'),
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
                if (birthdayCtrl.text.trim().isNotEmpty) birthday = DateTime.tryParse(birthdayCtrl.text.trim());
                final provider = context.read<FamilyProvider>();
                provider.updateMember(FamilyMember(
                  id: member.id,
                  userId: member.userId,
                  name: name,
                  relationship: selectedRelationship,
                  occupation: occupationCtrl.text.trim().isNotEmpty ? occupationCtrl.text.trim() : null,
                  phone: phoneCtrl.text.trim().isNotEmpty ? phoneCtrl.text.trim() : null,
                  email: emailCtrl.text.trim().isNotEmpty ? emailCtrl.text.trim() : null,
                  monthlyIncome: double.tryParse(incomeCtrl.text.trim()) ?? 0,
                  birthday: birthday,
                  status: selectedStatus,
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

  void _confirmDeleteMember(BuildContext context, FamilyMember member) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Member', style: TextStyle(color: AppTheme.textPrimary)),
        content: Text(
          'Remove ${member.name} from your family?',
          style: const TextStyle(color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: AppTheme.textSecondary))),
          TextButton(
            onPressed: () {
              context.read<FamilyProvider>().deleteMember(member.id!);
              Navigator.pop(ctx);
            },
            child: const Text('Delete', style: TextStyle(color: AppTheme.red)),
          ),
        ],
      ),
    );
  }

  void _showCreateGroupDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final provider = context.read<FamilyProvider>();
    final availableMembers = provider.members;
    List<String> selectedIds = [];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.cardDark,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Create Group', style: TextStyle(color: AppTheme.textPrimary)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(
                    labelText: 'Group Name',
                    labelStyle: TextStyle(color: AppTheme.textSecondary),
                  ),
                ),
                const SizedBox(height: 16),
                const Text('Select Members', style: TextStyle(color: AppTheme.textPrimary, fontSize: 14)),
                if (availableMembers.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No members available. Add members first.', style: TextStyle(color: AppTheme.textMuted)),
                  )
                else
                  ...availableMembers.map((m) => CheckboxListTile(
                    value: selectedIds.contains(m.id),
                    onChanged: (checked) {
                      setDialogState(() {
                        if (checked == true) {
                          selectedIds.add(m.id!);
                        } else {
                          selectedIds.remove(m.id);
                        }
                      });
                    },
                    title: Text(m.name, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14)),
                    subtitle: Text(m.relationship, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                    dense: true,
                    checkboxShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                    activeColor: AppTheme.electricBlue,
                    contentPadding: EdgeInsets.zero,
                  )),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: AppTheme.textSecondary))),
            ElevatedButton(
              onPressed: () {
                final name = nameCtrl.text.trim();
                if (name.isEmpty || selectedIds.isEmpty) return;
                provider.createGroup(name, selectedIds);
                Navigator.pop(ctx);
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteGroup(BuildContext context, FamilyGroup group) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Group', style: TextStyle(color: AppTheme.textPrimary)),
        content: Text(
          'Delete "${group.name}"?',
          style: const TextStyle(color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: AppTheme.textSecondary))),
          TextButton(
            onPressed: () {
              context.read<FamilyProvider>().deleteGroup(group.id!);
              Navigator.pop(ctx);
            },
            child: const Text('Delete', style: TextStyle(color: AppTheme.red)),
          ),
        ],
      ),
    );
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'Food': return AppTheme.orange;
      case 'Travel': return AppTheme.electricBlue;
      case 'Shopping': return AppTheme.purple;
      case 'Bills': return AppTheme.red;
      case 'Entertainment': return AppTheme.mintGreen;
      default: return AppTheme.textSecondary;
    }
  }

  String _getCategoryEmoji(String category) {
    switch (category) {
      case 'Food': return '🍔';
      case 'Travel': return '🚗';
      case 'Shopping': return '🛍️';
      case 'Bills': return '📄';
      case 'Entertainment': return '🎬';
      case 'Healthcare': return '🏥';
      case 'Education': return '📚';
      case 'Rent': return '🏠';
      case 'Salary': return '💰';
      case 'Investment': return '📈';
      case 'Transfer': return '🔄';
      default: return '📦';
    }
  }
}
