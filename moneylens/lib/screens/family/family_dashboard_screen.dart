import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../config/theme.dart';
import '../../providers/family_provider.dart';
import '../../widgets/glass_card.dart';
import 'family_management_screen.dart';
import 'family_goals_screen.dart';
import 'shared_expenses_screen.dart';
import 'shared_income_screen.dart';
import 'family_timeline_screen.dart';
import '../insights/tabs/family_tab.dart';

class FamilyDashboardScreen extends StatefulWidget {
  const FamilyDashboardScreen({super.key});

  @override
  State<FamilyDashboardScreen> createState() => _FamilyDashboardScreenState();
}

class _FamilyDashboardScreenState extends State<FamilyDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final p = context.read<FamilyProvider>();
      p.loadDashboard();
      p.loadMembers();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FamilyProvider>();
    final dash = provider.dashboardData;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Family Finance'),
        actions: [
          IconButton(
            icon: const Icon(Icons.people_outline),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FamilyManagementScreen())),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await provider.loadDashboard();
          await provider.loadMembers();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSummaryCards(dash),
              const SizedBox(height: 16),
              _buildHealthScore(dash),
              const SizedBox(height: 16),
              _buildQuickActions(),
              const SizedBox(height: 16),
              _buildMemberList(provider),
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCards(Map<String, dynamic>? dash) {
    final income = dash != null ? _pDouble(dash['total_income']) : 0.0;
    final expenses = dash != null ? _pDouble(dash['total_expenses']) : 0.0;
    final savings = dash != null ? _pDouble(dash['total_savings']) : 0.0;
    final netWorth = dash != null ? _pDouble(dash['net_worth']) : 0.0;

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: _SummaryCard(
              label: 'Family Income',
              amount: income,
              icon: Icons.trending_up,
              color: AppTheme.mintGreen,
            )),
            const SizedBox(width: 10),
            Expanded(child: _SummaryCard(
              label: 'Family Expenses',
              amount: expenses,
              icon: Icons.shopping_bag_outlined,
              color: AppTheme.orange,
            )),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _SummaryCard(
              label: 'Family Savings',
              amount: savings,
              icon: Icons.savings_outlined,
              color: AppTheme.electricBlue,
            )),
            const SizedBox(width: 10),
            Expanded(child: _SummaryCard(
              label: 'Net Worth',
              amount: netWorth,
              icon: Icons.account_balance,
              color: AppTheme.purple,
            )),
          ],
        ),
      ],
    ).animate().fadeIn(duration: 400.ms);
  }

  Widget _buildHealthScore(Map<String, dynamic>? dash) {
    if (dash == null) return const SizedBox();
    final score = (_pDouble(dash['health_score'])).toInt();
    final label = dash['health_label']?.toString() ?? '';
    final savingsRate = _pDouble(dash['savings_rate']);
    final goalRate = _pDouble(dash['goal_completion_rate']);
    final efRatio = _pDouble(dash['emergency_fund_ratio']);
    final debtRatio = _pDouble(dash['debt_ratio']);

    Color scoreColor;
    if (score >= 80) scoreColor = AppTheme.mintGreen;
    else if (score >= 60) scoreColor = AppTheme.electricBlue;
    else if (score >= 40) scoreColor = AppTheme.orange;
    else scoreColor = AppTheme.red;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Family Health Score', style: TextStyle(color: AppTheme.textPrimary, fontSize: 18, fontWeight: FontWeight.w600)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: scoreColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(label, style: TextStyle(color: scoreColor, fontSize: 13, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              SizedBox(
                width: 80, height: 80,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 80, height: 80,
                      child: CircularProgressIndicator(
                        value: score / 100,
                        strokeWidth: 8,
                        backgroundColor: AppTheme.cardLight,
                        valueColor: AlwaysStoppedAnimation<Color>(scoreColor),
                      ),
                    ),
                    Text('$score', style: TextStyle(color: scoreColor, fontSize: 24, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  children: [
                    _healthRow('Savings Rate', '${savingsRate.toStringAsFixed(1)}%', AppTheme.mintGreen),
                    const SizedBox(height: 6),
                    _healthRow('Goal Completion', '${goalRate.toStringAsFixed(1)}%', AppTheme.electricBlue),
                    const SizedBox(height: 6),
                    _healthRow('Emergency Fund', '${efRatio.toStringAsFixed(1)}%', AppTheme.purple),
                    const SizedBox(height: 6),
                    _healthRow('Debt Ratio', '${debtRatio.toStringAsFixed(1)}%', debtRatio <= 30 ? AppTheme.mintGreen : AppTheme.orange),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms);
  }

  Widget _healthRow(String label, String value, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
        Text(value, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _buildQuickActions() {
    return Row(
      children: [
        Expanded(child: _ActionButton(
          icon: Icons.people,
          label: 'Members',
          color: AppTheme.electricBlue,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FamilyManagementScreen())),
        )),
        const SizedBox(width: 10),
        Expanded(child: _ActionButton(
          icon: Icons.flag_outlined,
          label: 'Goals',
          color: AppTheme.mintGreen,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FamilyGoalsScreen())),
        )),
        const SizedBox(width: 10),
        Expanded(child: _ActionButton(
          icon: Icons.receipt_long,
          label: 'Expenses',
          color: AppTheme.orange,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SharedExpensesScreen())),
        )),
      ],
    );
  }

  Widget _buildMemberList(FamilyProvider provider) {
    final members = provider.members;
    if (members.isEmpty) {
      return GlassCard(
        child: Column(
          children: [
            const Icon(Icons.people_outline, color: AppTheme.textMuted, size: 48),
            const SizedBox(height: 12),
            const Text('No family members yet', style: TextStyle(color: AppTheme.textSecondary)),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FamilyManagementScreen())),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Member'),
            ),
          ],
        ),
      );
    }

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Family Members', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
              Text('${members.length} members', style: const TextStyle(color: AppTheme.textMuted, fontSize: 13)),
            ],
          ),
          const SizedBox(height: 12),
          ...members.take(5).map((m) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [AppTheme.electricBlue, AppTheme.purple]),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(child: Text(m.name[0].toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(m.name, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.w500)),
                      Text(m.relationship, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: m.status == 'active' ? AppTheme.mintGreen.withOpacity(0.12) : AppTheme.textMuted.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    m.status == 'active' ? 'Active' : 'Inactive',
                    style: TextStyle(
                      color: m.status == 'active' ? AppTheme.mintGreen : AppTheme.textMuted,
                      fontSize: 11, fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }

  double _pDouble(dynamic v) {
    if (v == null) return 0;
    if (v is double) return v;
    if (v is int) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0;
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final double amount;
  final IconData icon;
  final Color color;

  const _SummaryCard({required this.label, required this.amount, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 6),
              Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '₹${_formatAmount(amount)}',
            style: TextStyle(color: AppTheme.textPrimary, fontSize: 22, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  String _formatAmount(double amt) {
    if (amt >= 10000000) return '${(amt / 10000000).toStringAsFixed(1)}Cr';
    if (amt >= 100000) return '${(amt / 100000).toStringAsFixed(1)}L';
    return amt.toStringAsFixed(0);
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: AppTheme.cardDark,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 12, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}
