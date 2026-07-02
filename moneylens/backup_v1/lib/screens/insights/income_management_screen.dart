import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../config/theme.dart';
import '../../providers/income_provider.dart';
import '../../widgets/glass_card.dart';
import 'income_history_screen.dart';

class IncomeManagementScreen extends StatefulWidget {
  const IncomeManagementScreen({super.key});

  @override
  State<IncomeManagementScreen> createState() => _IncomeManagementScreenState();
}

class _IncomeManagementScreenState extends State<IncomeManagementScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final List<String> _tabs = [
    'Dashboard',
    'Salary',
    'Daily Wage',
    'Freelance',
    'Business',
    'Sources',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<IncomeProvider>().refreshAll();
      context.read<IncomeProvider>().loadIncomeSources();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<IncomeProvider>();

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Income Manager'),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const IncomeHistoryScreen()),
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: AppTheme.electricBlue,
          labelColor: AppTheme.textPrimary,
          unselectedLabelColor: AppTheme.textMuted,
          labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          unselectedLabelStyle:
              const TextStyle(fontSize: 13, fontWeight: FontWeight.w400),
          tabs: _tabs.map((t) => Tab(text: t)).toList(),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddIncomeSheet(context),
        backgroundColor: AppTheme.electricBlue,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: provider.isLoading && _tabController.index == 0
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildDashboardTab(provider),
                _buildSourceTypeTab(provider, 'Salary'),
                _buildSourceTypeTab(provider, 'Daily Wage'),
                _buildSourceTypeTab(provider, 'Freelance'),
                _buildSourceTypeTab(provider, 'Business'),
                _buildSourcesTab(provider),
              ],
            ),
    );
  }

  Widget _buildDashboardTab(IncomeProvider provider) {
    final data = provider.dashboardData;
    final totalIncome = _parseDouble(data?['total_income']);
    final monthlyTarget = _parseDouble(data?['monthly_target']);
    final dailyProfit = _parseDouble(data?['daily_profit']);
    final profitData = provider.dailyProfitDays;

    return RefreshIndicator(
      onRefresh: () => provider.refreshAll(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  'Income Overview',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Text(
                  DateFormat('MMM yyyy').format(DateTime.now()),
                  style: const TextStyle(
                    color: AppTheme.electricBlue,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Total Income',
                          style: TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '₹${NumberFormat('#,##0').format(totalIncome)}',
                          style: const TextStyle(
                            color: AppTheme.mintGreen,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Today',
                          style: TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '₹${NumberFormat('#,##0').format(dailyProfit)}',
                          style: const TextStyle(
                            color: AppTheme.electricBlue,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            if (monthlyTarget > 0) ...[
              const SizedBox(height: 12),
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Monthly Target',
                          style: TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          '₹${NumberFormat('#,##0').format(totalIncome)} / ₹${NumberFormat('#,##0').format(monthlyTarget)}',
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: monthlyTarget > 0
                            ? (totalIncome / monthlyTarget).clamp(0.0, 1.0)
                            : 0.0,
                        backgroundColor: AppTheme.cardLight,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                            AppTheme.mintGreen),
                        minHeight: 8,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
            if (profitData.isNotEmpty) ...[
              const Text(
                'Daily Profits',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 160,
                child: GlassCard(
                  child: _buildDailyProfitChart(profitData),
                ),
              ),
              const SizedBox(height: 20),
            ],
            const Text(
              'Recent Income',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            if (provider.recentIncomeTransactions.isEmpty)
              const GlassCard(
                child: Center(
                  child: Text(
                    'No income recorded yet',
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                ),
              )
            else
              ...provider.recentIncomeTransactions.map(
                (tx) => _buildTransactionTile(tx),
              ),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  Widget _buildDailyProfitChart(List<Map<String, dynamic>> profitData) {
    if (profitData.isEmpty) return const SizedBox();
    final maxVal = profitData.fold<double>(
      0,
      (m, p) => _parseDouble(p['profit']) > m ? _parseDouble(p['profit']) : m,
    );
    final effectiveMax = maxVal > 0 ? maxVal * 1.2 : 1.0;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: profitData.map((p) {
        final val = _parseDouble(p['profit']);
        final height = effectiveMax > 0 ? (val / effectiveMax) : 0.0;
        final day = p['day']?.toString() ?? '';
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  '₹${val.toInt()}',
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 8,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  height: 120 * height.clamp(0.0, 1.0),
                  decoration: BoxDecoration(
                    color: AppTheme.mintGreen.withOpacity(0.7),
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(4)),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  day,
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 9,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSourceTypeTab(IncomeProvider provider, String sourceType) {
    final transactions = provider.recentIncomeTransactions
        .where((tx) => (tx['source']?.toString() ?? '') == sourceType)
        .toList();

    return RefreshIndicator(
      onRefresh: () => provider.refreshAll(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  sourceType,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Text(
                  '${transactions.length} entries',
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (transactions.isEmpty)
              GlassCard(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Text(
                      'No $sourceType income recorded',
                      style: const TextStyle(color: AppTheme.textSecondary),
                    ),
                  ),
                ),
              )
            else
              ...transactions.map((tx) => _buildTransactionTile(tx)),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  Widget _buildSourcesTab(IncomeProvider provider) {
    return RefreshIndicator(
      onRefresh: () => provider.loadIncomeSources(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Income Sources',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                GestureDetector(
                  onTap: () => _showAddSourceDialog(context),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.electricBlue.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.add,
                      color: AppTheme.electricBlue,
                      size: 22,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (provider.incomeSources.isEmpty)
              const GlassCard(
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Column(
                      children: [
                        Icon(Icons.account_balance_outlined,
                            color: AppTheme.textMuted, size: 48),
                        SizedBox(height: 12),
                        Text(
                          'No income sources yet',
                          style: TextStyle(color: AppTheme.textSecondary),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Tap + to add your first source',
                          style: TextStyle(
                              color: AppTheme.textMuted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              ...provider.incomeSources.asMap().entries.map((entry) {
                final source = entry.value;
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: GlassCard(
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppTheme.mintGreen.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.account_balance_outlined,
                            color: AppTheme.mintGreen,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                source['name']?.toString() ?? 'Unknown',
                                style: const TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              if (source['type'] != null)
                                Text(
                                  source['type'].toString(),
                                  style: const TextStyle(
                                    color: AppTheme.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (source['amount'] != null)
                          Text(
                            '₹${NumberFormat('#,##0').format(_parseDouble(source['amount']))}',
                            style: const TextStyle(
                              color: AppTheme.mintGreen,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              }),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  Widget _buildTransactionTile(Map<String, dynamic> tx) {
    final amount = _parseDouble(tx['amount']);
    final source = tx['source']?.toString() ?? 'Income';
    final dateStr = tx['date']?.toString() ?? '';
    final note = tx['note']?.toString();
    final date = DateTime.tryParse(dateStr);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(
            _getSourceIcon(source),
            color: _getSourceColor(source),
            size: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  note ?? source,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  date != null
                      ? '${source} • ${date.day}/${date.month}/${date.year}'
                      : source,
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '₹${NumberFormat('#,##0').format(amount)}',
            style: const TextStyle(
              color: AppTheme.mintGreen,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  void _showAddIncomeSheet(BuildContext context) {
    final sourceCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    final typeCtrl = TextEditingController();
    String selectedSource = 'Salary';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: AppTheme.cardDark,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.textMuted,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Add Income',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              const Text('Source Type',
                  style: TextStyle(color: AppTheme.textSecondary)),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: selectedSource,
                items: const [
                  DropdownMenuItem(value: 'Salary', child: Text('Salary')),
                  DropdownMenuItem(
                      value: 'Daily Wage', child: Text('Daily Wage')),
                  DropdownMenuItem(
                      value: 'Freelance', child: Text('Freelance')),
                  DropdownMenuItem(
                      value: 'Business', child: Text('Business')),
                  DropdownMenuItem(value: 'Other', child: Text('Other')),
                ],
                onChanged: (v) => selectedSource = v ?? 'Salary',
                dropdownColor: AppTheme.cardLight,
                style: const TextStyle(color: AppTheme.textPrimary),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: sourceCtrl,
                decoration: const InputDecoration(labelText: 'Source Name'),
                style: const TextStyle(color: AppTheme.textPrimary),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Amount',
                  prefixText: '₹ ',
                ),
                style: const TextStyle(color: AppTheme.textPrimary),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(labelText: 'Note (optional)'),
                style: const TextStyle(color: AppTheme.textPrimary),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    final amount = double.tryParse(amountCtrl.text.trim());
                    if (amount == null || amount <= 0) return;
                    await context.read<IncomeProvider>().addTransaction({
                      'source': selectedSource,
                      'source_name': sourceCtrl.text.trim(),
                      'amount': amount,
                      'note': noteCtrl.text.trim(),
                    });
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('Add Income'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddSourceDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final typeCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardDark,
        title: const Text('Add Income Source',
            style: TextStyle(color: AppTheme.textPrimary)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Source Name'),
              style: const TextStyle(color: AppTheme.textPrimary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: typeCtrl,
              decoration: const InputDecoration(labelText: 'Type'),
              style: const TextStyle(color: AppTheme.textPrimary),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              if (name.isEmpty) return;
              await context.read<IncomeProvider>().addIncomeSource({
                'name': name,
                'type': typeCtrl.text.trim(),
              });
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Add',
                style: TextStyle(color: AppTheme.electricBlue)),
          ),
        ],
      ),
    );
  }

  IconData _getSourceIcon(String source) {
    switch (source) {
      case 'Salary':
        return Icons.business_center_outlined;
      case 'Daily Wage':
        return Icons.construction_outlined;
      case 'Freelance':
        return Icons.laptop_outlined;
      case 'Business':
        return Icons.store_outlined;
      default:
        return Icons.attach_money_outlined;
    }
  }

  Color _getSourceColor(String source) {
    switch (source) {
      case 'Salary':
        return AppTheme.electricBlue;
      case 'Daily Wage':
        return AppTheme.orange;
      case 'Freelance':
        return AppTheme.purple;
      case 'Business':
        return AppTheme.mintGreen;
      default:
        return AppTheme.textSecondary;
    }
  }

  double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0.0;
  }
}
