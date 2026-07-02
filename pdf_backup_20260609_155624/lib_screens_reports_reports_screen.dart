import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../config/theme.dart';
import '../../services/pdf_service.dart';
import '../../providers/auth_provider.dart';
import '../../providers/goal_provider.dart';
import '../../providers/trip_provider.dart';
import '../../widgets/glass_card.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<GoalProvider>().loadGoals();
      context.read<TripProvider>().loadTrips();
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        backgroundColor: AppTheme.background,
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Reports',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Generate and share PDF reports',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
              ),
              const SizedBox(height: 24),
              ..._reportItems().map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _ReportCard(
                  icon: item.icon,
                  iconColor: item.color,
                  title: item.title,
                  subtitle: item.subtitle,
                  onTap: item.onTap,
                ),
              )),
            ],
          ),
        ),
      ),
    );
  }

  List<_ReportItem> _reportItems() {
    return [
      _ReportItem(
        icon: Icons.receipt_long,
        color: AppTheme.electricBlue,
        title: 'Monthly Expense Report',
        subtitle: 'Detailed breakdown of expenses for a month',
        onTap: () => _pickMonthYear((y, m) => _generateMonthlyExpense(y, m)),
      ),
      _ReportItem(
        icon: Icons.assessment,
        color: AppTheme.mintGreen,
        title: 'Income Statement',
        subtitle: 'Income vs expenses for a specific month',
        onTap: () => _pickMonthYear((y, m) => _generateIncomeStatement(y, m)),
      ),
      _ReportItem(
        icon: Icons.trending_up,
        color: AppTheme.purple,
        title: 'Investment Portfolio',
        subtitle: 'Summary of all investments and returns',
        onTap: () => _generateInvestmentPortfolio(),
      ),
      _ReportItem(
        icon: Icons.flag,
        color: AppTheme.orange,
        title: 'Goal Progress Report',
        subtitle: 'Track progress towards a financial goal',
        onTap: () => _pickGoal((g) => _generateGoalProgress(g)),
      ),
      _ReportItem(
        icon: Icons.flight,
        color: AppTheme.electricBlue,
        title: 'Trip Expense Summary',
        subtitle: 'Expenses and settlements for a trip',
        onTap: () => _pickTrip((t) => _generateTripExpense(t)),
      ),
      _ReportItem(
        icon: Icons.people,
        color: AppTheme.mintGreen,
        title: 'Family Spending Report',
        subtitle: 'Spending breakdown across family members',
        onTap: () => _generateFamilySpending(),
      ),
      _ReportItem(
        icon: Icons.calendar_today,
        color: AppTheme.purple,
        title: 'Annual Financial Report',
        subtitle: 'Yearly income vs expenses overview',
        onTap: () => _pickYear((y) => _generateAnnualFinancial(y)),
      ),
      _ReportItem(
        icon: Icons.savings,
        color: AppTheme.orange,
        title: 'Emergency Fund Report',
        subtitle: 'Status of your emergency fund savings',
        onTap: () => _generateEmergencyFund(),
      ),
    ];
  }

  String get _userId => context.read<AuthProvider>().user?.id ?? '';

  Future<void> _generate(Future<void> Function() generate) async {
    try {
      await generate();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppTheme.red),
        );
      }
    }
  }

  Future<void> _generateMonthlyExpense(int year, int month) {
    return _generate(() => PdfService().monthlyExpense(_userId, year, month));
  }

  Future<void> _generateIncomeStatement(int year, int month) {
    return _generate(() => PdfService().incomeStatement(_userId, year, month));
  }

  Future<void> _generateInvestmentPortfolio() {
    return _generate(() => PdfService().investmentPortfolio(_userId));
  }

  Future<void> _generateGoalProgress(String goalId) {
    return _generate(() => PdfService().goalProgress(_userId, goalId));
  }

  Future<void> _generateTripExpense(String tripId) {
    return _generate(() => PdfService().tripExpense(_userId, tripId));
  }

  Future<void> _generateFamilySpending() {
    return _generate(() => PdfService().familySpending(_userId));
  }

  Future<void> _generateAnnualFinancial(int year) {
    return _generate(() => PdfService().annualFinancial(_userId, year));
  }

  Future<void> _generateEmergencyFund() {
    return _generate(() => PdfService().emergencyFund(_userId));
  }

  Future<void> _pickMonthYear(Function(int year, int month) onPicked) async {
    final now = DateTime.now();
    int year = now.year;
    int month = now.month;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.cardDark,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Select Month', style: TextStyle(color: AppTheme.textPrimary)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left, color: AppTheme.textPrimary),
                    onPressed: () => setDialogState(() {
                      if (month == 1) { month = 12; year--; } else { month--; }
                    }),
                  ),
                  Text(
                    '${DateFormat('MMMM').format(DateTime(year, month))} $year',
                    style: const TextStyle(color: AppTheme.textPrimary, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right, color: AppTheme.textPrimary),
                    onPressed: () => setDialogState(() {
                      if (month == 12) { month = 1; year++; } else { month++; }
                    }),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel', style: TextStyle(color: AppTheme.textSecondary)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.electricBlue),
              onPressed: () {
                Navigator.pop(ctx);
                onPicked(year, month);
              },
              child: const Text('Generate'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickYear(Function(int year) onPicked) async {
    final now = DateTime.now();
    int year = now.year;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.cardDark,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Select Year', style: TextStyle(color: AppTheme.textPrimary)),
          content: SizedBox(
            height: 200,
            child: ListWheelScrollView(
              itemExtent: 40,
              children: List.generate(10, (i) {
                final y = now.year - 5 + i;
                return Center(
                  child: Text(
                    '$y',
                    style: TextStyle(
                      color: y == year ? AppTheme.electricBlue : AppTheme.textPrimary,
                      fontSize: y == year ? 22 : 18,
                      fontWeight: y == year ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                );
              }),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel', style: TextStyle(color: AppTheme.textSecondary)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.electricBlue),
              onPressed: () {
                Navigator.pop(ctx);
                onPicked(year);
              },
              child: const Text('Generate'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickGoal(Function(String goalId) onPicked) async {
    final goals = context.read<GoalProvider>().goals;
    if (goals.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No goals found. Create a goal first.')),
      );
      return;
    }

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Select Goal', style: TextStyle(color: AppTheme.textPrimary)),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: goals.length,
            itemBuilder: (_, i) {
              final goal = goals[i];
              return ListTile(
                leading: Text(goal.emoji ?? '🎯', style: const TextStyle(fontSize: 24)),
                title: Text(goal.title, style: const TextStyle(color: AppTheme.textPrimary)),
                subtitle: Text(
                  '₹${goal.currentAmount.toStringAsFixed(0)} / ₹${goal.targetAmount.toStringAsFixed(0)}',
                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  if (goal.id != null) onPicked(goal.id!);
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: AppTheme.textSecondary)),
          ),
        ],
      ),
    );
  }

  Future<void> _pickTrip(Function(String tripId) onPicked) async {
    final trips = context.read<TripProvider>().trips;
    if (trips.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No trips found. Create a trip first.')),
      );
      return;
    }

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Select Trip', style: TextStyle(color: AppTheme.textPrimary)),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: trips.length,
            itemBuilder: (_, i) {
              final trip = trips[i];
              return ListTile(
                leading: const Icon(Icons.flight, color: AppTheme.electricBlue),
                title: Text(trip.name, style: const TextStyle(color: AppTheme.textPrimary)),
                subtitle: Text(
                  trip.destination ?? 'No destination',
                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  if (trip.id != null) onPicked(trip.id!);
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: AppTheme.textSecondary)),
          ),
        ],
      ),
    );
  }
}

class _ReportItem {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  _ReportItem({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
}

class _ReportCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ReportCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppTheme.textMuted, size: 20),
          ],
        ),
      ),
    );
  }
}
