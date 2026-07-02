import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import '../../config/theme.dart';
import '../../services/api_service.dart';
import '../../providers/expense_provider.dart';
import '../../providers/goal_provider.dart';
import '../../providers/investment_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/income_provider.dart';
import '../../providers/family_provider.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/ai_insight_card.dart';
import '../../widgets/expense_tile.dart';
import '../life/life_screen.dart';
import '../expenses/add_expense_screen.dart';
import '../insights/insights_screen.dart';
import '../insights/ai_chat_screen.dart';
import '../insights/transaction_history_screen.dart';
import '../goals/goals_screen.dart';
import '../settings/profile_screen.dart';
import '../insights/income_management_screen.dart';
import '../insights/income_history_screen.dart';
import '../insights/emergency_fund_screen.dart';
import '../reports/reports_screen.dart';
import '../family/family_dashboard_screen.dart';
import '../family/family_goals_screen.dart';
import '../family/family_timeline_screen.dart';
import '../../services/notification_service.dart';
import '../../widgets/ai_orb.dart';
import '../../widgets/ai_assistant_panel.dart';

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
      const LifeScreen(),
    ];

    return Stack(
      children: [
        Scaffold(
          body: IndexedStack(index: _currentIndex, children: screens),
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
                  BottomNavigationBarItem(icon: Icon(Icons.favorite_outline), label: 'Life'),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          right: 16,
          bottom: 84,
          child: AiOrb(
            size: 56,
            onTap: () => showAiAssistantPanel(context),
            userName: context.read<AuthProvider>().user?.name ?? 'there',
          ),
        ),
      ],
    );
  }
}

class _DashboardBody extends StatefulWidget {
  final VoidCallback? onNavigateToChat;

  const _DashboardBody({this.onNavigateToChat});

  @override
  State<_DashboardBody> createState() => _DashboardBodyState();
}

class _DashboardBodyState extends State<_DashboardBody> with WidgetsBindingObserver {
  DateTime _calendarMonth = DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshData();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshData();
    }
  }

  Future<void> _refreshData() async {
    await Future.wait([
      context.read<ExpenseProvider>().loadExpenses(),
      context.read<IncomeProvider>().refreshAll(),
    ]);
    context.read<ExpenseProvider>().analyzeSpending();
    final familyProvider = context.read<FamilyProvider>();
    familyProvider.loadDashboard();
    familyProvider.loadMembers();
    familyProvider.loadAnalytics();
    familyProvider.loadAIInsights();
  }

  @override
  Widget build(BuildContext context) {
    final expenseProvider = context.watch<ExpenseProvider>();
    final incomeProvider = context.watch<IncomeProvider>();
    final auth = context.watch<AuthProvider>();

    final hours = DateTime.now().hour;
    final greeting = hours < 12 ? 'Good Morning' : hours < 17 ? 'Good Afternoon' : 'Good Evening';
    final userName = auth.user?.name ?? 'User';
    final firstName = userName.split(' ').first;

    final user = auth.user;
    final incomeType = user?.incomeType ?? 'monthly';
    final incomeDetails = user?.incomeDetails ?? {};
    final incDash = incomeProvider.dashboardData;
    double todayEarnings = 0;
    double weekEarnings = 0;
    double monthEarnings = 0;
    double todaySpent = 0;
    double weekSpent = 0;
    double monthSpent = 0;
    double totalInvested = 0;
    double totalIncome = user?.monthlyIncome ?? 0;
    if (incDash != null) {
      todayEarnings = double.tryParse((incDash['today_earnings'] ?? 0).toString()) ?? 0;
      weekEarnings = double.tryParse((incDash['week_earnings'] ?? 0).toString()) ?? 0;
      monthEarnings = double.tryParse((incDash['month_earnings'] ?? 0).toString()) ?? 0;
      todaySpent = double.tryParse((incDash['today_spent'] ?? 0).toString()) ?? 0;
      weekSpent = double.tryParse((incDash['week_spent'] ?? 0).toString()) ?? 0;
      monthSpent = double.tryParse((incDash['month_spent'] ?? 0).toString()) ?? 0;
      totalInvested = double.tryParse((incDash['total_invested'] ?? 0).toString()) ?? 0;
      if (monthEarnings > 0) totalIncome = monthEarnings;
    }
    if (totalIncome <= 0 && incomeType == 'daily') {
      final dailyEarnings = (incomeDetails['daily_earnings'] as num?)?.toDouble() ?? 0;
      totalIncome = dailyEarnings * ((incomeDetails['working_days'] as num?)?.toDouble() ?? 26);
    } else if (totalIncome <= 0 && incomeType == 'weekly') {
      totalIncome = (user?.monthlyIncome ?? 0) * 4.33;
    } else if (totalIncome <= 0 && incomeType == 'business') {
      totalIncome = (incomeDetails['revenue'] as num?)?.toDouble() ?? 0;
    }
    final totalSpent = expenseProvider.totalSpending;
    final savings = totalIncome - totalSpent;
    final savingsRate = totalIncome > 0 ? (savings / totalIncome) * 100 : 0;

    String incomeLabel = 'Monthly Income';
    if (incomeType == 'daily') incomeLabel = 'Est. Monthly Income';
    else if (incomeType == 'weekly') incomeLabel = 'Monthly Est.';
    else if (incomeType == 'freelance') incomeLabel = 'Project Income';
    else if (incomeType == 'business') incomeLabel = 'Monthly Revenue';
    else if (incomeType == 'farming') incomeLabel = 'Monthly Income';
    else if (incomeType == 'multiple') incomeLabel = 'Combined Income';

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
            _buildQuickStats(incomeLabel, todayEarnings, weekEarnings, monthEarnings, todaySpent, weekSpent, monthSpent, totalIncome, totalInvested),
            const SizedBox(height: 16),
            _buildIncomeActions(incomeType, incomeLabel),
            const SizedBox(height: 16),
            _buildFamilySummaryCard(),
            const SizedBox(height: 16),
            _buildMonthlyCalendar(),
            const SizedBox(height: 16),
            _buildManagementLinks(),
            const SizedBox(height: 16),
            _buildAiInsightSection(expenseProvider),
            const SizedBox(height: 20),
            _buildIncomeBreakdown(),
            const SizedBox(height: 20),
            _buildCategoryBreakdown(expenseProvider),
            const SizedBox(height: 20),
            _buildRecentTransactions(expenseProvider),
            const               SizedBox(height: 12),
              _buildIncomeInsightSection(),
              SizedBox(height: 80),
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
              case 'family':
                Navigator.push(context, MaterialPageRoute(builder: (_) => const FamilyDashboardScreen())).then((_) => context.read<FamilyProvider>().loadDashboard());
                break;
              case 'income':
                Navigator.push(context, MaterialPageRoute(builder: (_) => const IncomeManagementScreen())).then((_) => context.read<IncomeProvider>().refreshAll());
                break;
              case 'profile':
                Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen()));
                break;
              case 'chat':
                Navigator.push(context, MaterialPageRoute(builder: (_) => const AiChatScreen()));
                break;
              case 'reports':
                Navigator.push(context, MaterialPageRoute(builder: (_) => const ReportsScreen()));
                break;
              case 'timeline':
                Navigator.push(context, MaterialPageRoute(builder: (_) => const FamilyTimelineScreen()));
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
                  // AuthGate will handle navigation via state change
                }
                break;
            }
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'family', child: ListTile(leading: Icon(Icons.people, color: AppTheme.electricBlue, size: 20), title: Text('Family Finance', style: TextStyle(color: AppTheme.textPrimary)), dense: true, contentPadding: EdgeInsets.zero)),
            const PopupMenuItem(value: 'income', child: ListTile(leading: Icon(Icons.account_balance_wallet, color: AppTheme.mintGreen, size: 20), title: Text('Income Manager', style: TextStyle(color: AppTheme.textPrimary)), dense: true, contentPadding: EdgeInsets.zero)),
            const PopupMenuItem(value: 'profile', child: ListTile(leading: Icon(Icons.person_outline, color: AppTheme.textPrimary), title: Text('Profile', style: TextStyle(color: AppTheme.textPrimary)), dense: true, contentPadding: EdgeInsets.zero)),
            const PopupMenuItem(value: 'chat', child: ListTile(leading: Icon(Icons.chat_bubble_outline, color: AppTheme.textPrimary), title: Text('AI Chat', style: TextStyle(color: AppTheme.textPrimary)), dense: true, contentPadding: EdgeInsets.zero)),
            const PopupMenuItem(value: 'reports', child: ListTile(leading: Icon(Icons.description_outlined, color: AppTheme.electricBlue, size: 20), title: Text('Reports', style: TextStyle(color: AppTheme.textPrimary)), dense: true, contentPadding: EdgeInsets.zero)),
            const PopupMenuItem(value: 'timeline', child: ListTile(leading: Icon(Icons.timeline, color: AppTheme.orange, size: 20), title: Text('Family Timeline', style: TextStyle(color: AppTheme.textPrimary)), dense: true, contentPadding: EdgeInsets.zero)),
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
                          '${savingsRate.toStringAsFixed(1)}% saved',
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

  Widget _buildQuickStats(String incomeLabel, double todayEarnings, double weekEarnings, double monthEarnings, double todaySpent, double weekSpent, double monthSpent, double monthlyIncome, double invested) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: _StatCard(label: 'Today Income', amount: todayEarnings, color: AppTheme.mintGreen, icon: Icons.wb_sunny_outlined)),
            const SizedBox(width: 10),
            Expanded(child: _StatCard(label: 'Week Income', amount: weekEarnings, color: AppTheme.electricBlue, icon: Icons.date_range_outlined)),
            const SizedBox(width: 10),
            Expanded(child: _StatCard(label: 'Month Income', amount: monthEarnings, color: AppTheme.mintGreen, icon: Icons.trending_up)),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _StatCard(label: 'Today Spent', amount: todaySpent, color: AppTheme.orange, icon: Icons.shopping_bag_outlined)),
            const SizedBox(width: 10),
            Expanded(child: _StatCard(label: 'Week Spent', amount: weekSpent, color: AppTheme.orange, icon: Icons.date_range_outlined)),
            const SizedBox(width: 10),
            Expanded(child: _StatCard(label: 'Month Spent', amount: monthSpent, color: AppTheme.orange, icon: Icons.trending_down)),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(flex: 2, child: GlassCard(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Icon(Icons.trending_up, color: AppTheme.mintGreen, size: 20),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('₹${monthlyIncome.toStringAsFixed(0)}', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
                      Text(incomeLabel, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                    ],
                  ),
                ],
              ),
            )),
            const SizedBox(width: 10),
            Expanded(flex: 1, child: GlassCard(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Icon(Icons.pie_chart_outline, color: AppTheme.purple, size: 20),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('₹${invested.toStringAsFixed(0)}', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
                      const Text('Invested', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                    ],
                  ),
                ],
              ),
            )),
          ],
        ),
      ],
    );
  }

  Widget _buildIncomeActions(String incomeType, String incomeLabel) {
    return GlassCard(
      child: Row(
        children: [
          Icon(Icons.account_balance_wallet_outlined, color: AppTheme.mintGreen, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Income: $incomeLabel',
              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
            ),
          ),
          TextButton.icon(
            onPressed: () => _showAddIncomeDialog(),
            icon: const Icon(Icons.add, size: 16),
            label: const Text('Add', style: TextStyle(fontSize: 12)),
            style: TextButton.styleFrom(foregroundColor: AppTheme.electricBlue, padding: const EdgeInsets.symmetric(horizontal: 8)),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddIncomeDialog() async {
    final amountCtl = TextEditingController();
    final noteCtl = TextEditingController();
    DateTime selectedDate = DateTime.now();
    String selectedSource = 'Salary';
    String selectedMethod = 'Bank Transfer';
    String selectedBeneficiary = 'Self';
    final familyProvider = context.read<FamilyProvider>();
    if (familyProvider.members.isEmpty) familyProvider.loadFamilyMembers();

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          backgroundColor: AppTheme.cardDark,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Add Income', style: TextStyle(color: AppTheme.textPrimary)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: amountCtl,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Amount', prefixText: '₹ ', labelStyle: TextStyle(color: AppTheme.textSecondary)),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedSource,
                  items: ['Salary', 'Freelancing', 'Business', 'Investment', 'Rental', 'Daily Wages', 'Other']
                      .map((s) => DropdownMenuItem(value: s, child: Text(s, style: const TextStyle(fontSize: 13))))
                      .toList(),
                  onChanged: (v) => setState(() => selectedSource = v ?? 'Salary'),
                  dropdownColor: AppTheme.cardLight,
                  style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13),
                  decoration: const InputDecoration(labelText: 'Source', labelStyle: TextStyle(color: AppTheme.textSecondary), contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
                ),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: () async {
                    final d = await showDatePicker(context: context, initialDate: selectedDate,
                      firstDate: DateTime(2020), lastDate: DateTime(2030),
                      builder: (_, child) => Theme(data: ThemeData.dark().copyWith(
                        colorScheme: const ColorScheme.dark(primary: AppTheme.electricBlue, surface: AppTheme.cardDark),
                      ), child: child!));
                    if (d != null) setState(() => selectedDate = d);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                    decoration: BoxDecoration(color: AppTheme.cardLight, borderRadius: BorderRadius.circular(16)),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today, color: AppTheme.textMuted, size: 16),
                        const SizedBox(width: 8),
                        Text(DateFormat('dd MMM yyyy').format(selectedDate), style: const TextStyle(color: AppTheme.textPrimary)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedMethod,
                  items: ['Cash', 'Bank Transfer', 'UPI', 'Cheque', 'Credit Card', 'Other']
                      .map((m) => DropdownMenuItem(value: m, child: Text(m, style: const TextStyle(fontSize: 13))))
                      .toList(),
                  onChanged: (v) => setState(() => selectedMethod = v ?? 'Bank Transfer'),
                  dropdownColor: AppTheme.cardLight,
                  style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13),
                  decoration: const InputDecoration(labelText: 'Payment Method', labelStyle: TextStyle(color: AppTheme.textSecondary), contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteCtl,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(labelText: 'Note (optional)', labelStyle: TextStyle(color: AppTheme.textSecondary)),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Text('Beneficiary:', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Consumer<FamilyProvider>(
                        builder: (_, fp, __) {
                          final members = fp.members.where((m) => m.status == 'active').toList();
                          final options = ['Self', ...members.map((m) => m.name)];
                          return SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: options.map((name) => Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  label: Text(name, style: TextStyle(color: selectedBeneficiary == name ? Colors.white : AppTheme.textSecondary, fontSize: 11)),
                                  selected: selectedBeneficiary == name,
                                  selectedColor: AppTheme.electricBlue,
                                  backgroundColor: AppTheme.cardLight,
                                  onSelected: (_) => setState(() => selectedBeneficiary = name),
                                  side: BorderSide(color: selectedBeneficiary == name ? AppTheme.electricBlue : AppTheme.textMuted.withValues(alpha: 0.3)),
                                  visualDensity: VisualDensity.compact,
                                ),
                              )).toList(),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final amount = double.tryParse(amountCtl.text);
                if (amount == null || amount <= 0) return;
                try {
                  final incomeType = context.read<AuthProvider>().user?.incomeType ?? 'monthly';
                  final transType = incomeType == 'monthly' || incomeType == 'salary' ? 'salary'
                      : incomeType == 'daily' ? 'daily_wage' : incomeType;
                  final api = ApiService();
                  await api.post('/income/transactions', {
                    'amount': amount,
                    'type': transType,
                    'source_name': selectedSource,
                    'date': DateFormat('yyyy-MM-dd').format(selectedDate),
                    'payment_method': selectedMethod,
                    'note': noteCtl.text.trim().isEmpty ? null : noteCtl.text.trim(),
                    'status': 'completed',
                    'beneficiary': selectedBeneficiary == 'Self' ? 'Self' : selectedBeneficiary,
                  });
                  if (ctx.mounted) Navigator.pop(ctx);
                  context.read<IncomeProvider>().refreshAll();
                  context.read<ExpenseProvider>().loadExpenses();
                } catch (_) {}
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFamilySummaryCard() {
    final familyProvider = context.watch<FamilyProvider>();
    final dash = familyProvider.dashboardData;
    final members = familyProvider.members;

    if (members.isEmpty) {
      return GlassCardTappable(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FamilyDashboardScreen())).then((_) => context.read<FamilyProvider>().loadDashboard()),
        child: Row(
          children: [
            Icon(Icons.people, color: AppTheme.electricBlue, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text('Add family members to track shared finances', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13))),
            Icon(Icons.chevron_right, color: AppTheme.textMuted, size: 20),
          ],
        ),
      );
    }

    final savings = dash != null ? _pDouble(dash['total_savings']) : 0.0;
    final netWorth = dash != null ? _pDouble(dash['net_worth']) : 0.0;
    final healthScore = dash != null ? _pDouble(dash['health_score']).toInt() : 0;

    return GlassCardTappable(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FamilyDashboardScreen())).then((_) => context.read<FamilyProvider>().loadDashboard()),
      child: Row(
        children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [AppTheme.electricBlue, AppTheme.purple]),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.people, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Family Savings: ₹${_fmt(savings)}', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
                Text('Net Worth: ₹${_fmt(netWorth)} • ${familyProvider.activeMemberCount} members', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
              ],
            ),
          ),
          if (healthScore > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: healthScore >= 80 ? AppTheme.mintGreen.withOpacity(0.15) : healthScore >= 60 ? AppTheme.electricBlue.withOpacity(0.15) : AppTheme.orange.withOpacity(0.15),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text('$healthScore', style: TextStyle(
                color: healthScore >= 80 ? AppTheme.mintGreen : healthScore >= 60 ? AppTheme.electricBlue : AppTheme.orange,
                fontWeight: FontWeight.bold, fontSize: 14,
              )),
            ),
          const SizedBox(width: 8),
          const Icon(Icons.chevron_right, color: AppTheme.textMuted, size: 20),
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

  String _fmt(double v) => v >= 100000 ? '${(v / 100000).toStringAsFixed(1)}L' : v.toStringAsFixed(0);

  Future<void> _addIncomeEntry(double amount, String source, String date) async {
    final _api = ApiService();
    final incomeType = context.read<AuthProvider>().user?.incomeType ?? 'monthly';
    final transType = incomeType == 'monthly' || incomeType == 'salary' ? 'salary'
        : incomeType == 'daily' ? 'daily_wage'
        : incomeType == 'weekly' ? 'custom'
        : incomeType;
    await _api.post('/income/transactions', {
      'amount': amount,
      'type': transType,
      'source_name': source.isEmpty ? 'Income' : source,
      'date': date,
      'status': 'completed',
    });
  }

  Widget _buildMonthlyCalendar() {
    final now = DateTime.now();
    final daysInMonth = DateTime(_calendarMonth.year, _calendarMonth.month + 1, 0).day;
    final firstWeekday = DateTime(_calendarMonth.year, _calendarMonth.month, 1).weekday % 7;

    final profitDays = context.watch<IncomeProvider>().dailyProfitDays;
    final dayData = <int, Map<String, double>>{};
    for (final d in profitDays) {
      final dt = DateTime.tryParse(d['date']?.toString() ?? '');
      if (dt != null && dt.year == _calendarMonth.year && dt.month == _calendarMonth.month) {
        dayData[dt.day] = {
          'income': (d['total_income'] as num?)?.toDouble() ?? 0,
          'expense': (d['total_expenses'] as num?)?.toDouble() ?? 0,
          'net': ((d['total_income'] as num?)?.toDouble() ?? 0) - ((d['total_expenses'] as num?)?.toDouble() ?? 0),
        };
      }
    }

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Monthly Calendar', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
              Row(
                children: [
                    GestureDetector(
                      onTap: () {
                        final ip = context.read<IncomeProvider>();
                        setState(() {
                          _calendarMonth = DateTime(_calendarMonth.year, _calendarMonth.month - 1, 1);
                        });
                        ip.setMonth(_calendarMonth.year, _calendarMonth.month);
                        ip.refreshAll();
                        ip.loadDailyProfits();
                      },
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(color: AppTheme.cardLight, borderRadius: BorderRadius.circular(6)),
                        child: const Icon(Icons.chevron_left, color: AppTheme.textPrimary, size: 18),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(DateFormat('MMMM yyyy').format(_calendarMonth), style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () {
                        final ip = context.read<IncomeProvider>();
                        setState(() {
                          _calendarMonth = DateTime(_calendarMonth.year, _calendarMonth.month + 1, 1);
                        });
                        ip.setMonth(_calendarMonth.year, _calendarMonth.month);
                        ip.refreshAll();
                        ip.loadDailyProfits();
                      },
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(color: AppTheme.cardLight, borderRadius: BorderRadius.circular(6)),
                        child: const Icon(Icons.chevron_right, color: AppTheme.textPrimary, size: 18),
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'].map((d) => Expanded(
              child: Center(
                child: Text(d, style: const TextStyle(color: AppTheme.textMuted, fontSize: 10, fontWeight: FontWeight.w600)),
              ),
            )).toList(),
          ),
          const SizedBox(height: 6),
          ...() {
            final cells = <Widget>[];
            for (int i = 0; i < firstWeekday; i++) {
              cells.add(const SizedBox());
            }
            for (int day = 1; day <= daysInMonth; day++) {
              final data = dayData[day];
              final income = data?['income'] ?? 0;
              final expense = data?['expense'] ?? 0;
              final isToday = day == now.day;
              cells.add(_buildDayCell(day, income, expense, isToday));
            }
            final rows = <Widget>[];
            for (int i = 0; i < cells.length; i += 7) {
              final chunk = cells.sublist(i, i + 7 > cells.length ? cells.length : i + 7);
              while (chunk.length < 7) {
                chunk.add(const SizedBox());
              }
              rows.add(Row(
                children: chunk.map((c) => Expanded(child: c)).toList(),
              ));
            }
            return rows;
          }(),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _calendarLegend(Colors.green, 'Income'),
              _calendarLegend(Colors.red, 'Expense'),
              _calendarLegend(AppTheme.electricBlue, 'Today'),
            ],
          ),
        ],
      ),
    );
  }

  void _showDayDetail(int day, double income, double expense) {
    final dt = DateTime(_calendarMonth.year, _calendarMonth.month, day);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(DateFormat('MMM dd, yyyy').format(dt), style: const TextStyle(color: AppTheme.textPrimary)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Income', style: TextStyle(color: AppTheme.mintGreen, fontSize: 16, fontWeight: FontWeight.w600)),
                Text('₹${income.toStringAsFixed(0)}', style: const TextStyle(color: AppTheme.mintGreen, fontSize: 16, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Expenses', style: TextStyle(color: AppTheme.red, fontSize: 16, fontWeight: FontWeight.w600)),
                Text('₹${expense.toStringAsFixed(0)}', style: const TextStyle(color: AppTheme.red, fontSize: 16, fontWeight: FontWeight.bold)),
              ],
            ),
            const Divider(color: AppTheme.cardLight, height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Net', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
                Text(
                  '₹${(income - expense).toStringAsFixed(0)}',
                  style: TextStyle(
                    color: income >= expense ? AppTheme.mintGreen : AppTheme.red,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close', style: TextStyle(color: AppTheme.electricBlue))),
        ],
      ),
    );
  }

  Widget _buildDayCell(int day, double income, double expense, bool isToday) {
    return GestureDetector(
      onTap: () => _showDayDetail(day, income, expense),
      child: Container(
        margin: const EdgeInsets.all(1.5),
        padding: const EdgeInsets.symmetric(vertical: 3),
        decoration: BoxDecoration(
          color: isToday
              ? AppTheme.electricBlue.withOpacity(0.2)
              : income > 0 || expense > 0
                  ? income >= expense
                      ? Colors.green.withOpacity(0.1)
                      : Colors.red.withOpacity(0.1)
                  : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          border: isToday ? Border.all(color: AppTheme.electricBlue, width: 1.5) : null,
        ),
        child: Column(
          children: [
            Text('$day', style: TextStyle(color: isToday ? AppTheme.electricBlue : AppTheme.textPrimary, fontSize: 11, fontWeight: isToday ? FontWeight.bold : FontWeight.normal)),
            if (income > 0)
              Text('₹${income.toInt()}', style: const TextStyle(color: Colors.green, fontSize: 7), overflow: TextOverflow.ellipsis),
            if (expense > 0)
              Text('₹${expense.toInt()}', style: const TextStyle(color: Colors.red, fontSize: 7), overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }

  Widget _calendarLegend(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(color: AppTheme.textMuted, fontSize: 10)),
      ],
    );
  }

  Widget _buildManagementLinks() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: GlassCardTappable(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FamilyDashboardScreen())).then((_) => context.read<FamilyProvider>().loadDashboard()),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.people, color: AppTheme.electricBlue, size: 18),
                    const SizedBox(width: 8),
                    const Text('Family Finance', style: TextStyle(color: AppTheme.textPrimary, fontSize: 13)),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GlassCardTappable(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const IncomeManagementScreen())).then((_) => context.read<IncomeProvider>().refreshAll()),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.account_balance_wallet, color: AppTheme.mintGreen, size: 18),
                    const SizedBox(width: 8),
                    const Text('Income Manager', style: TextStyle(color: AppTheme.textPrimary, fontSize: 13)),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: GlassCardTappable(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EmergencyFundScreen())),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.savings_outlined, color: AppTheme.orange, size: 18),
                    const SizedBox(width: 8),
                    const Text('Emergency Fund', style: TextStyle(color: AppTheme.textPrimary, fontSize: 13)),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GlassCardTappable(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReportsScreen())),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.description_outlined, color: AppTheme.purple, size: 18),
                    const SizedBox(width: 8),
                    const Text('Reports', style: TextStyle(color: AppTheme.textPrimary, fontSize: 13)),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: GlassCardTappable(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FamilyGoalsScreen())),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.flag_outlined, color: AppTheme.purple, size: 18),
                    const SizedBox(width: 8),
                    const Text('Family Goals', style: TextStyle(color: AppTheme.textPrimary, fontSize: 13)),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GlassCardTappable(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FamilyTimelineScreen())),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.timeline, color: AppTheme.orange, size: 18),
                    const SizedBox(width: 8),
                    const Text('Timeline', style: TextStyle(color: AppTheme.textPrimary, fontSize: 13)),
                  ],
                ),
              ),
            ),
          ],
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

  Widget _buildIncomeInsightSection() {
    final incomeProvider = context.watch<IncomeProvider>();
    final insights = incomeProvider.incomeInsights;
    if (insights.isEmpty) return const SizedBox();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Income Insights',
          style: TextStyle(color: AppTheme.textPrimary, fontSize: 18, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        ...insights.take(3).map((ins) {
          final severity = ins['severity']?.toString() ?? 'info';
          final message = ins['message']?.toString() ?? '';
          Color c = AppTheme.electricBlue;
          IconData icon = Icons.info_outline;
          if (severity == 'positive') { c = AppTheme.mintGreen; icon = Icons.check_circle_outline; }
          else if (severity == 'warning') { c = AppTheme.orange; icon = Icons.warning_amber_outlined; }
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: c.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(14)),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(icon, color: c, size: 18),
              const SizedBox(width: 10),
              Expanded(child: Text(message, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 12))),
            ]),
          );
        }),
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
    final incomeProvider = context.watch<IncomeProvider>();
    final recentExpenses = provider.expenses.take(5).toList();
    final hasIncomes = incomeProvider.recentIncomeTransactions.isNotEmpty;
    final hasExpenses = recentExpenses.isNotEmpty;
    if (!hasIncomes && !hasExpenses) return const SizedBox();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (hasIncomes) ...[
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Recent Income', style: TextStyle(color: AppTheme.textPrimary, fontSize: 18, fontWeight: FontWeight.w600)),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const IncomeHistoryScreen())).then((_) => context.read<IncomeProvider>().refreshAll()),
                          child: const Text('See all', style: TextStyle(color: AppTheme.electricBlue)),
                        ),
                        TextButton(
                          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const IncomeManagementScreen())).then((_) => context.read<IncomeProvider>().refreshAll()),
                          child: const Text('Manage', style: TextStyle(color: AppTheme.electricBlue)),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                ...incomeProvider.recentIncomeTransactions.take(5).map((t) => _buildIncomeTile(t)),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],
        if (hasExpenses) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Recent Expenses', style: TextStyle(color: AppTheme.textPrimary, fontSize: 18, fontWeight: FontWeight.w600)),
              TextButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TransactionHistoryScreen())),
                child: const Text('See all', style: TextStyle(color: AppTheme.electricBlue)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...recentExpenses.map((e) => ExpenseTile(
            category: e.category,
            amount: e.amount,
            note: e.note,
            date: e.date,
          )),
        ],
      ],
    );
  }

  Widget _buildIncomeBreakdown() {
    final incDash = context.watch<IncomeProvider>().dashboardData;
    if (incDash == null) return const SizedBox();

    final todayEarnings = double.tryParse((incDash['today_earnings'] ?? 0).toString()) ?? 0;
    final weekEarnings = double.tryParse((incDash['week_earnings'] ?? 0).toString()) ?? 0;
    final monthEarnings = double.tryParse((incDash['month_earnings'] ?? 0).toString()) ?? 0;
    final todaySpent = double.tryParse((incDash['today_spent'] ?? 0).toString()) ?? 0;
    final weekSpent = double.tryParse((incDash['week_spent'] ?? 0).toString()) ?? 0;
    final monthSpent = double.tryParse((incDash['month_spent'] ?? 0).toString()) ?? 0;
    final totalInvested = double.tryParse((incDash['total_invested'] ?? 0).toString()) ?? 0;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Overview',
            style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 16),
          _incomeStatRow('Today Income', todayEarnings, AppTheme.mintGreen),
          const SizedBox(height: 8),
          _incomeStatRow('This Week Income', weekEarnings, AppTheme.electricBlue),
          const SizedBox(height: 8),
          _incomeStatRow('This Month Income', monthEarnings, AppTheme.mintGreen),
          const SizedBox(height: 12),
          const Divider(color: AppTheme.cardLight, height: 1),
          const SizedBox(height: 12),
          _incomeStatRow('Today Spent', todaySpent, AppTheme.orange),
          const SizedBox(height: 8),
          _incomeStatRow('This Week Spent', weekSpent, AppTheme.orange),
          const SizedBox(height: 8),
          _incomeStatRow('This Month Spent', monthSpent, AppTheme.orange),
          const SizedBox(height: 12),
          const Divider(color: AppTheme.cardLight, height: 1),
          const SizedBox(height: 12),
          _incomeStatRow('Invested', totalInvested, AppTheme.purple),
        ],
      ),
    );
  }

  Widget _incomeStatRow(String label, double amount, Color color) {
    return Row(
      children: [
        Container(
          width: 4, height: 28,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 10),
        Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 14)),
        const Spacer(),
        Text('₹${amount.toStringAsFixed(0)}', style: TextStyle(color: AppTheme.textPrimary, fontSize: 15, fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _buildIncomeTile(Map<String, dynamic> t) {
    final amount = double.tryParse(t['amount']?.toString() ?? '0') ?? 0;
    final type = t['type']?.toString() ?? '';
    final sourceName = t['source_name']?.toString() ?? 'Income';
    final dateStr = t['date']?.toString() ?? '';
    final date = dateStr.isNotEmpty ? DateTime.tryParse(dateStr) : DateTime.now();
    final typeColors = {
      'salary': AppTheme.electricBlue,
      'daily_wage': AppTheme.mintGreen,
      'freelance': AppTheme.purple,
      'business': AppTheme.orange,
      'farming': Colors.green,
    };
    final color = typeColors[type] ?? AppTheme.textSecondary;
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 32, height: 32,
            decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
            child: Icon(Icons.arrow_upward, color: color, size: 16),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('₹${amount.toStringAsFixed(0)}', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
                Text(sourceName, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
              ],
            ),
          ),
          Text(
            date != null ? DateFormat('MMM dd').format(date) : '',
            style: const TextStyle(color: AppTheme.textMuted, fontSize: 11),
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


