import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../config/theme.dart';
import '../../providers/expense_provider.dart';
import '../../providers/goal_provider.dart';
import '../../providers/investment_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/ai_insight_card.dart';
import '../../widgets/circular_progress.dart';
import '../../widgets/expense_tile.dart';
import '../../widgets/money_flow.dart';
import '../expenses/add_expense_screen.dart';
import '../insights/insights_screen.dart';
import '../insights/ai_chat_screen.dart';
import '../goals/goals_screen.dart';
import '../trips/trips_list_screen.dart';
import '../settings/profile_screen.dart';
import '../auth/login_screen.dart';
import '../../services/notification_service.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ExpenseProvider>().loadExpenses();
      context.read<GoalProvider>().loadGoals();
      context.read<InvestmentProvider>().loadInvestments();
      NotificationService().requestPermission();
    });
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      _DashboardBody(
        onNavigateToChat: () => setState(() => _currentIndex = 1),
      ),
      const InsightsScreen(),
      const AddExpenseScreen(),
      const GoalsScreen(),
      const TripsListScreen(),
    ];

    return Scaffold(
      body: screens[_currentIndex],
      bottomNavigationBar: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: AppTheme.cardDark,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withOpacity(0.05)),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: BottomNavigationBar(
            currentIndex: _currentIndex,
            onTap: (i) => setState(() => _currentIndex = i),
            items: const [
              BottomNavigationBarItem(icon: Icon(Icons.home_outlined), label: 'Home'),
              BottomNavigationBarItem(icon: Icon(Icons.auto_awesome_outlined), label: 'Insights'),
              BottomNavigationBarItem(icon: Icon(Icons.add_circle_outline), label: 'Add'),
              BottomNavigationBarItem(icon: Icon(Icons.flag_outlined), label: 'Goals'),
              BottomNavigationBarItem(icon: Icon(Icons.flight), label: 'Trips'),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardBody extends StatefulWidget {
  final VoidCallback? onNavigateToChat;

  const _DashboardBody({this.onNavigateToChat});

  @override
  State<_DashboardBody> createState() => _DashboardBodyState();
}

class _DashboardBodyState extends State<_DashboardBody> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ExpenseProvider>().analyzeSpending();
    });
  }

  @override
  Widget build(BuildContext context) {
    final expenseProvider = context.watch<ExpenseProvider>();
    final goalProvider = context.watch<GoalProvider>();
    final investmentProvider = context.watch<InvestmentProvider>();
    final auth = context.watch<AuthProvider>();

    final hours = DateTime.now().hour;
    final greeting = hours < 12 ? 'Good Morning' : hours < 17 ? 'Good Afternoon' : 'Good Evening';
    final userName = auth.user?.name ?? 'User';
    final firstName = userName.split(' ').first;

    final totalIncome = auth.user?.monthlyIncome ?? 0;
    final totalSpent = expenseProvider.totalSpending;
    final savings = totalIncome - totalSpent;
    final savingsRate = totalIncome > 0 ? (savings / totalIncome) * 100 : 0;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(greeting, firstName),
            const SizedBox(height: 20),
            _buildNetWorthCard(savings.toDouble(), savingsRate.toDouble()),
            const SizedBox(height: 16),
            _buildQuickStats(totalIncome, totalSpent, investmentProvider.totalInvested),
            const SizedBox(height: 16),
            _buildAiInsightSection(expenseProvider),
            const SizedBox(height: 20),
            _buildCategoryBreakdown(expenseProvider),
            const SizedBox(height: 20),
            _buildRecentTransactions(expenseProvider),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(String greeting, String name) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$greeting, $name 👋',
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Here\'s your financial summary',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
            ),
          ],
        ),
        PopupMenuButton<String>(
          offset: const Offset(0, 48),
          color: AppTheme.cardDark,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          onSelected: (value) async {
            switch (value) {
              case 'profile':
                Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen()));
                break;
              case 'chat':
                Navigator.push(context, MaterialPageRoute(builder: (_) => const AiChatScreen()));
                break;
              case 'notifications':
                context.read<GoalProvider>().loadGoals();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Checking goal deadlines...'), duration: Duration(seconds: 2)),
                );
                break;
              case 'logout':
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    backgroundColor: AppTheme.cardDark,
                    title: const Text('Logout', style: TextStyle(color: AppTheme.textPrimary)),
                    content: const Text('Are you sure you want to logout?', style: TextStyle(color: AppTheme.textSecondary)),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Logout', style: TextStyle(color: AppTheme.red)),
                      ),
                    ],
                  ),
                );
                if (confirmed == true && context.mounted) {
                  await context.read<AuthProvider>().logout();
                  if (context.mounted) {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (route) => false,
                    );
                  }
                }
                break;
            }
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'profile', child: ListTile(leading: Icon(Icons.person_outline, color: AppTheme.textPrimary), title: Text('Profile', style: TextStyle(color: AppTheme.textPrimary)), dense: true, contentPadding: EdgeInsets.zero)),
            const PopupMenuItem(value: 'chat', child: ListTile(leading: Icon(Icons.chat_bubble_outline, color: AppTheme.textPrimary), title: Text('AI Chat', style: TextStyle(color: AppTheme.textPrimary)), dense: true, contentPadding: EdgeInsets.zero)),
            const PopupMenuItem(value: 'notifications', child: ListTile(leading: Icon(Icons.notifications_outlined, color: AppTheme.textPrimary), title: Text('Check Notifications', style: TextStyle(color: AppTheme.textPrimary)), dense: true, contentPadding: EdgeInsets.zero)),
            const PopupMenuDivider(),
            const PopupMenuItem(value: 'logout', child: ListTile(leading: Icon(Icons.logout, color: AppTheme.red), title: Text('Logout', style: TextStyle(color: AppTheme.red)), dense: true, contentPadding: EdgeInsets.zero)),
          ],
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppTheme.cardDark,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withOpacity(0.05)),
            ),
            child: const Icon(Icons.menu, color: AppTheme.textPrimary, size: 22),
          ),
        ),
      ],
    );
  }

  Widget _buildNetWorthCard(double savings, double savingsRate) {
    return GlassCard(
      height: 180,
      child: Stack(
        children: [
          Positioned(
            right: -30,
            top: -30,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppTheme.electricBlue.withOpacity(0.2),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Net Savings',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
              ),
              const SizedBox(height: 8),
              Text(
                '₹${savings.toStringAsFixed(0)}',
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                ),
              ).animate().slideY(begin: 0.2).fadeIn(),
              const SizedBox(height: 8),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: savingsRate >= 0
                          ? AppTheme.mintGreen.withOpacity(0.15)
                          : AppTheme.red.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          savingsRate >= 0 ? Icons.trending_up : Icons.trending_down,
                          color: savingsRate >= 0 ? AppTheme.mintGreen : AppTheme.red,
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${savingsRate.toStringAsFixed(1)}% this month',
                          style: TextStyle(
                            color: savingsRate >= 0 ? AppTheme.mintGreen : AppTheme.red,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'of income saved',
                    style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(duration: 500.ms);
  }

  Widget _buildQuickStats(double income, double spent, double invested) {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            label: 'Income',
            amount: income,
            color: AppTheme.mintGreen,
            icon: Icons.trending_up,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatCard(
            label: 'Spent',
            amount: spent,
            color: AppTheme.orange,
            icon: Icons.shopping_bag_outlined,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatCard(
            label: 'Invested',
            amount: invested,
            color: AppTheme.electricBlue,
            icon: Icons.pie_chart_outline,
          ),
        ),
      ],
    );
  }

  Widget _buildAiInsightSection(ExpenseProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'AI Insights',
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        if (provider.isAnalyzing)
          const GlassCard(
            child: Row(
              children: [
                SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 12),
                Text('Analyzing your spending...', style: TextStyle(color: AppTheme.textSecondary)),
              ],
            ),
          )
        else if (provider.aiInsight != null)
          AiInsightCard(
            insight: provider.aiInsight!,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AiChatScreen()),
            ),
          )
        else
          GlassCardTappable(
            onTap: () => provider.analyzeSpending(),
            child: const Row(
              children: [
                Icon(Icons.auto_awesome, color: AppTheme.electricBlue),
                SizedBox(width: 12),
                Text(
                  'Tap to analyze your spending',
                  style: TextStyle(color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildCategoryBreakdown(ExpenseProvider provider) {
    final byCategory = provider.spendingByCategory;
    final total = provider.totalSpending;
    final sorted = byCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    if (sorted.isEmpty) return const SizedBox();

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Spending Breakdown',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          ...sorted.take(5).map((entry) {
            final percentage = total > 0 ? (entry.value / total) * 100 : 0.0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        entry.key,
                        style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14),
                      ),
                      Text(
                        '₹${entry.value.toStringAsFixed(0)}',
                        style: const TextStyle(color: AppTheme.textSecondary, fontSize: 14),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: percentage / 100,
                      backgroundColor: AppTheme.cardLight,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        _getCategoryColor(entry.key),
                      ),
                      minHeight: 6,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildRecentTransactions(ExpenseProvider provider) {
    final recent = provider.expenses.take(5).toList();
    if (recent.isEmpty) {
      return GlassCard(
        child: Center(
          child: Column(
            children: [
              const Text('📝', style: TextStyle(fontSize: 40)),
              const SizedBox(height: 12),
              const Text(
                'No expenses yet',
                style: TextStyle(color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: () {},
                child: const Text('Add your first expense'),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Recent Transactions',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            TextButton(
              onPressed: () {},
              child: const Text('See all', style: TextStyle(color: AppTheme.electricBlue)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...recent.map((e) => ExpenseTile(
          category: e.category,
          amount: e.amount,
          note: e.note,
          date: e.date,
        )),
      ],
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
}

class _StatCard extends StatelessWidget {
  final String label;
  final double amount;
  final Color color;
  final IconData icon;

  const _StatCard({
    required this.label,
    required this.amount,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 10),
          Text(
            '₹${amount.toStringAsFixed(0)}',
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}


