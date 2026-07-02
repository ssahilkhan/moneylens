import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../config/theme.dart';
import '../../config/constants.dart';
import '../../providers/income_provider.dart';
import '../../providers/family_provider.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/shimmer_loading.dart';
import 'income_history_screen.dart';
import 'pdf_preview_screen.dart';
import '../../services/pdf_service.dart';

class IncomeManagementScreen extends StatefulWidget {
  const IncomeManagementScreen({super.key});

  @override
  State<IncomeManagementScreen> createState() => _IncomeManagementScreenState();
}

class _IncomeManagementScreenState extends State<IncomeManagementScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final List<String> _tabs = [
    'Dashboard', 'Sources', 'Transactions', 'Salary',
    'Analytics', 'Forecast', 'Reports',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final p = context.read<IncomeProvider>();
      p.refreshAll();
      p.loadTransactions();
      p.loadSalaryHistory();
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
            icon: const Icon(Icons.refresh),
            onPressed: () {
              final p = context.read<IncomeProvider>();
              p.refreshAll();
              p.loadTransactions();
              p.loadSalaryHistory();
            },
          ),
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const IncomeHistoryScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.picture_as_pdf, color: AppTheme.mintGreen),
            tooltip: 'Export PDF',
            onPressed: () async {
              try {
                showDialog(
                  context: context,
                  barrierDismissible: false,
                  builder: (_) => const Center(child: CircularProgressIndicator()),
                );
                final bytes = await PdfService().fetchIncomeReportBytes();
                if (context.mounted) {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PdfPreviewScreen(
                        pdfBytes: bytes,
                        title: 'Income Report',
                        filename: 'Income_History.pdf',
                      ),
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  Navigator.pop(context);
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
          isScrollable: true,
          indicatorColor: AppTheme.electricBlue,
          labelColor: AppTheme.textPrimary,
          unselectedLabelColor: AppTheme.textMuted,
          labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          unselectedLabelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w400),
          tabs: _tabs.map((t) => Tab(text: t)).toList(),
        ),
      ),
      body: provider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _DashboardTab(),
                _SourcesTab(),
                _TransactionsTab(),
                _SalaryTab(),
                _AnalyticsTab(),
                _ForecastTab(),
                _ReportsTab(),
              ],
            ),
    );
  }
}

// ─── Shared Helpers ────────────────────────────────────────────────────────

double _n(dynamic v) => (v is num) ? v.toDouble() : double.tryParse(v?.toString() ?? '0') ?? 0;

String _fmt(double v) {
  if (v >= 10000000) return '${(v / 10000000).toStringAsFixed(1)}Cr';
  if (v >= 100000) return '${(v / 100000).toStringAsFixed(1)}L';
  if (v >= 1000) return '${(v / 1000).toStringAsFixed(1)}K';
  return v.toStringAsFixed(0);
}

String _fmtFull(double v) => '₹${NumberFormat('#,##0').format(v)}';

Widget _sectionTitle(String title) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(title, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
  );
}

// ─── TAB 1: DASHBOARD ──────────────────────────────────────────────────────

class _DashboardTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.watch<IncomeProvider>();
    final data = p.dashboardData;
    if (data == null) return const Center(child: Text('No data', style: TextStyle(color: AppTheme.textSecondary)));

    final totalIncome = _n(data['total_income']);
    final prevMonth = _n(data['previous_month_income']);
    final growth = _n(data['growth_percentage']);
    final yearIncome = _n(data['year_income']);
    final netSavings = _n(data['net_savings']);
    final sourceBreakdown = (data['source_breakdown'] as List?) ?? [];
    final qs = data['quick_stats'] as Map<String, dynamic>?;
    final ss = data['stability_score'] as Map<String, dynamic>?;
    final curSalary = data['current_salary'] as Map<String, dynamic>?;
    final l = _localYMD(context);

    return RefreshIndicator(
      onRefresh: () => context.read<IncomeProvider>().refreshAll(),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _MonthSelector(),
            const SizedBox(height: 16),
            _TotalIncomeCard(totalIncome, prevMonth, growth),
            const SizedBox(height: 12),
            _YearlyIncomeBar(yearIncome, totalIncome, prevMonth),
            const SizedBox(height: 12),
            _SourceBreakdownCard(sourceBreakdown),
            const SizedBox(height: 12),
            if (qs != null) _QuickStatsCard(qs, curSalary),
            const SizedBox(height: 12),
            if (ss != null) _StabilityScoreCard(ss),
            const SizedBox(height: 12),
            _AIInsightsPreview(context),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  static DateTime _localDate() {
    final d = DateTime.now();
    final offset = d.timeZoneOffset;
    return d.add(-offset);
  }

  static int _localYear() => _localDate().year;
  static int _localMonth() => _localDate().month;

  static _localYMD(BuildContext context) {
    final p = context.read<IncomeProvider>();
    return (year: p.selectedYear, month: p.selectedMonth);
  }
}

class _MonthSelector extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.watch<IncomeProvider>();
    final months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          GestureDetector(
            onTap: () => p.previousMonth(),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: AppTheme.cardLight, borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.chevron_left, color: AppTheme.textPrimary, size: 20),
            ),
          ),
          const SizedBox(width: 16),
          Text(
            '${months[p.selectedMonth - 1]} ${p.selectedYear}',
            style: const TextStyle(color: AppTheme.textPrimary, fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(width: 16),
          GestureDetector(
            onTap: () => p.nextMonth(),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: AppTheme.cardLight, borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.chevron_right, color: AppTheme.textPrimary, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}

class _TotalIncomeCard extends StatelessWidget {
  final double totalIncome, prevMonth, growth;
  const _TotalIncomeCard(this.totalIncome, this.prevMonth, this.growth);

  @override
  Widget build(BuildContext context) {
    final isPositive = growth >= 0;
    return GlassCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Total Income', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
                const SizedBox(height: 8),
                Text(_fmtFull(totalIncome), style: const TextStyle(color: AppTheme.mintGreen, fontSize: 28, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text('Last Month ${_fmtFull(prevMonth)}', style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
                    const SizedBox(width: 8),
                  ],
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: (isPositive ? AppTheme.mintGreen : AppTheme.red).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(isPositive ? Icons.trending_up : Icons.trending_down, color: isPositive ? AppTheme.mintGreen : AppTheme.red, size: 18),
                const SizedBox(width: 4),
                Text('${isPositive ? '+' : ''}${growth.toStringAsFixed(1)}%', style: TextStyle(color: isPositive ? AppTheme.mintGreen : AppTheme.red, fontSize: 16, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _YearlyIncomeBar extends StatelessWidget {
  final double yearIncome, totalIncome, prevMonth;
  const _YearlyIncomeBar(this.yearIncome, this.totalIncome, this.prevMonth);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: GlassCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Year Income', style: TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
                const SizedBox(height: 6),
                Text(_fmtFull(yearIncome), style: const TextStyle(color: AppTheme.electricBlue, fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: GlassCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Net Savings', style: TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
                const SizedBox(height: 6),
                Text(_fmtFull(_n((totalIncome - prevMonth).toDouble()) > 0 ? 0 : 0),
                  style: const TextStyle(color: AppTheme.purple, fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SourceBreakdownCard extends StatelessWidget {
  final List<dynamic> sources;
  const _SourceBreakdownCard(this.sources);

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Source Breakdown', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          if (sources.isEmpty)
            const Text('No sources yet', style: TextStyle(color: AppTheme.textSecondary))
          else
            ...sources.map((s) {
              final name = s['name']?.toString() ?? 'Other';
              final total = _n(s['total']);
              final pct = _n(s['percentage']);
              final color = _sourceColor(name);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
                    const SizedBox(width: 10),
                    Expanded(flex: 2, child: Text(name, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13))),
                    Expanded(child: Text(_fmtFull(total), style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13, fontWeight: FontWeight.w600), textAlign: TextAlign.right)),
                    SizedBox(width: 40, child: Text('${pct.toStringAsFixed(0)}%', style: const TextStyle(color: AppTheme.textMuted, fontSize: 12), textAlign: TextAlign.right)),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _QuickStatsCard extends StatelessWidget {
  final Map<String, dynamic> qs;
  final Map<String, dynamic>? curSalary;
  const _QuickStatsCard(this.qs, this.curSalary);

  @override
  Widget build(BuildContext context) {
    final highest = qs['highest_source'] as Map<String, dynamic>?;
    final mostConsistent = qs['most_consistent_source'] as Map<String, dynamic>?;
    final fastestGrowing = qs['fastest_growing_source'] as Map<String, dynamic>?;
    final lowest = qs['lowest_performing_source'] as Map<String, dynamic>?;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Quick Stats', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          _statRow(Icons.emoji_events, 'Highest Source', highest?['name'] ?? '-', _fmtFull(_n(highest?['total'])), AppTheme.orange),
          const Divider(color: AppTheme.cardLight, height: 20),
          _statRow(Icons.auto_awesome, 'Most Consistent', mostConsistent?['name'] ?? '-', '', AppTheme.mintGreen),
          const Divider(color: AppTheme.cardLight, height: 20),
          _statRow(Icons.trending_up, 'Fastest Growing', fastestGrowing?['name'] ?? '-', _fmtFull(_n(fastestGrowing?['total'])), AppTheme.electricBlue),
          const Divider(color: AppTheme.cardLight, height: 20),
          _statRow(Icons.trending_down, 'Lowest Performing', lowest?['name'] ?? '-', _fmtFull(_n(lowest?['total'])), AppTheme.red),
          if (curSalary != null) ...[
            const Divider(color: AppTheme.cardLight, height: 20),
            _statRow(Icons.business_center, 'Current Salary', curSalary!['employer'] ?? '-', _fmtFull(_n(curSalary!['amount'])), AppTheme.purple),
          ],
        ],
      ),
    );
  }

  Widget _statRow(IconData icon, String label, String value, String amount, Color color) {
    return Row(
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(color: AppTheme.textMuted, fontSize: 10)),
              Text(value, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.w500)),
            ],
          ),
        ),
        if (amount.isNotEmpty)
          Text(amount, style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.bold)),
      ],
    );
  }
}

class _StabilityScoreCard extends StatelessWidget {
  final Map<String, dynamic> ss;
  const _StabilityScoreCard(this.ss);

  @override
  Widget build(BuildContext context) {
    final score = _n(ss['score']).toInt();
    final label = ss['label']?.toString() ?? '';
    final factors = ss['factors'] as Map<String, dynamic>?;

    Color scoreColor = AppTheme.red;
    if (score >= 75) scoreColor = AppTheme.mintGreen;
    else if (score >= 50) scoreColor = AppTheme.orange;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Income Stability Score', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: scoreColor.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(20)),
                child: Text('$score/100', style: TextStyle(color: scoreColor, fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(label, style: TextStyle(color: scoreColor, fontSize: 14, fontWeight: FontWeight.w600)),
          if (factors != null) ...[
            const SizedBox(height: 16),
            _factorBar('Consistency', _n(factors['consistency']).toInt(), AppTheme.electricBlue),
            const SizedBox(height: 8),
            _factorBar('Diversity', _n(factors['source_diversity']).toInt(), AppTheme.purple),
            const SizedBox(height: 8),
            _factorBar('Growth Rate', _n(factors['growth_rate']).toInt(), AppTheme.mintGreen),
            const SizedBox(height: 8),
            _factorBar('Recurring Income', _n(factors['recurring_income_percentage']).toInt(), AppTheme.orange),
          ],
        ],
      ),
    );
  }

  Widget _factorBar(String label, int value, Color color) {
    return Row(
      children: [
        SizedBox(width: 120, child: Text(label, style: const TextStyle(color: AppTheme.textMuted, fontSize: 11))),
        const SizedBox(width: 8),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: value / 100,
              backgroundColor: AppTheme.cardLight,
              valueColor: AlwaysStoppedAnimation<Color>(color),
              minHeight: 8,
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(width: 30, child: Text('$value', style: const TextStyle(color: AppTheme.textMuted, fontSize: 11))),
      ],
    );
  }
}

Widget _AIInsightsPreview(BuildContext context) {
  return GlassCardTappable(
    onTap: () {
      context.read<IncomeProvider>().loadIncomeInsights();
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) => _AIInsightsSheet(),
      );
    },
    child: const Row(
      children: [
        Icon(Icons.auto_awesome, color: AppTheme.electricBlue, size: 20),
        SizedBox(width: 10),
        Text('View AI Income Insights', style: TextStyle(color: AppTheme.textPrimary, fontSize: 14)),
        Spacer(),
        Icon(Icons.chevron_right, color: AppTheme.textMuted, size: 20),
      ],
    ),
  );
}

class _AIInsightsSheet extends StatefulWidget {
  @override
  State<_AIInsightsSheet> createState() => _AIInsightsSheetState();
}

class _AIInsightsSheetState extends State<_AIInsightsSheet> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<IncomeProvider>().loadIncomeInsights();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<IncomeProvider>();
    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppTheme.textMuted, borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 20),
          const Text('AI Income Insights', style: TextStyle(color: AppTheme.textPrimary, fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          if (p.isLoading)
            const Expanded(child: Center(child: CircularProgressIndicator()))
          else if (p.incomeInsights.isEmpty)
            const Expanded(child: Center(child: Text('No insights yet', style: TextStyle(color: AppTheme.textSecondary))))
          else
            Expanded(
              child: ListView.separated(
                itemCount: p.incomeInsights.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final ins = p.incomeInsights[i];
                  final severity = ins['severity']?.toString() ?? 'info';
                  final message = ins['message']?.toString() ?? '';
                  Color c = AppTheme.electricBlue;
                  IconData icon = Icons.info_outline;
                  if (severity == 'positive') { c = AppTheme.mintGreen; icon = Icons.check_circle_outline; }
                  else if (severity == 'warning') { c = AppTheme.orange; icon = Icons.warning_amber_outlined; }
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: c.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(14)),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(icon, color: c, size: 20),
                        const SizedBox(width: 12),
                        Expanded(child: Text(message, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13))),
                      ],
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

// ─── TAB 2: SOURCES ────────────────────────────────────────────────────────

class _SourcesTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.watch<IncomeProvider>();
    return RefreshIndicator(
      onRefresh: () => p.loadIncomeSources(),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Income Sources', style: TextStyle(color: AppTheme.textPrimary, fontSize: 20, fontWeight: FontWeight.bold)),
                GestureDetector(
                  onTap: () => _showAddSourceDialog(context),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: AppTheme.electricBlue.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.add, color: AppTheme.electricBlue, size: 22),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (p.incomeSources.isEmpty)
              GlassCard(child: Center(child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Column(children: [
                  const Icon(Icons.account_balance_outlined, color: AppTheme.textMuted, size: 48),
                  const SizedBox(height: 12),
                  const Text('No income sources yet', style: TextStyle(color: AppTheme.textSecondary)),
                  const SizedBox(height: 4),
                  const Text('Tap + to add your first source', style: TextStyle(color: AppTheme.textMuted, fontSize: 12)),
                ]),
              )))
            else
              ...p.incomeSources.map((s) => _SourceCard(s, context)),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  Widget _SourceCard(Map<String, dynamic> s, BuildContext context) {
    final name = s['name']?.toString() ?? '';
    final type = s['type']?.toString() ?? '';
    final monthly = _n(s['monthly_earnings']);
    final yearly = _n(s['yearly_earnings']);
    final growth = _n(s['growth']);
    final isActive = s['is_active'] == true;
    final emoji = AppConstants.sourceEmojis[name] ?? AppConstants.sourceEmojis['Other'] ?? '💰';
    final color = _sourceColor(name);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)),
                  child: Center(child: Text(emoji, style: const TextStyle(fontSize: 22))),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
                      Text(type, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isActive ? AppTheme.mintGreen.withValues(alpha: 0.15) : AppTheme.textMuted.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(isActive ? 'Active' : 'Inactive', style: TextStyle(
                    color: isActive ? AppTheme.mintGreen : AppTheme.textMuted,
                    fontSize: 10, fontWeight: FontWeight.w600,
                  )),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _statItem('Monthly', _fmtFull(monthly), AppTheme.mintGreen),
                const SizedBox(width: 12),
                _statItem('Yearly', _fmtFull(yearly), AppTheme.electricBlue),
                const SizedBox(width: 12),
                _statItem('Growth', '${growth.toStringAsFixed(1)}%', growth >= 0 ? AppTheme.mintGreen : AppTheme.red),
              ],
            ),
            if (s['description'] != null && s['description'].toString().isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(s['description'].toString(), style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _statItem(String label, String value, Color color) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: AppTheme.textMuted, fontSize: 10)),
          const SizedBox(height: 2),
          Text(value, style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  void _showAddSourceDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final expectedCtrl = TextEditingController();
    String selectedType = 'Salary';
    String selectedFreq = 'monthly';
    DateTime? startDate;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          backgroundColor: AppTheme.cardDark,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Add Income Source', style: TextStyle(color: AppTheme.textPrimary)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Source Name', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  value: selectedType,
                  items: AppConstants.incomeSourceTypes.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                  onChanged: (v) => setState(() { selectedType = v ?? 'Other'; nameCtrl.text = selectedType; }),
                  dropdownColor: AppTheme.cardLight,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Custom Name (optional)'),
                  style: const TextStyle(color: AppTheme.textPrimary),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Description (optional)'),
                  style: const TextStyle(color: AppTheme.textPrimary),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: expectedCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Expected Amount', prefixText: '₹ '),
                  style: const TextStyle(color: AppTheme.textPrimary),
                ),
                const SizedBox(height: 12),
                const Text('Frequency', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  value: selectedFreq,
                  items: ['monthly', 'weekly', 'yearly', 'one_time'].map((f) => DropdownMenuItem(value: f, child: Text(f[0].toUpperCase() + f.substring(1)))).toList(),
                  onChanged: (v) => setState(() { selectedFreq = v ?? 'monthly'; }),
                  dropdownColor: AppTheme.cardLight,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            TextButton(
              onPressed: () async {
                final name = nameCtrl.text.trim().isEmpty ? selectedType : nameCtrl.text.trim();
                await context.read<IncomeProvider>().addIncomeSource({
                  'name': name,
                  'type': selectedType,
                  'description': descCtrl.text.trim(),
                  'expected_amount': double.tryParse(expectedCtrl.text) ?? 0,
                  'frequency': selectedFreq,
                  'amount': double.tryParse(expectedCtrl.text) ?? 0,
                  'is_active': true,
                });
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Add', style: TextStyle(color: AppTheme.electricBlue)),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── TAB 3: TRANSACTIONS ───────────────────────────────────────────────────

class _TransactionsTab extends StatefulWidget {
  @override
  State<_TransactionsTab> createState() => _TransactionsTabState();
}

class _TransactionsTabState extends State<_TransactionsTab> {
  final _searchCtrl = TextEditingController();
  String? _filterSource;
  String _sortBy = 'date_desc';
  bool _showFilters = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<IncomeProvider>().loadTransactions();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _applyFilters() {
    context.read<IncomeProvider>().loadTransactions(
      sourceName: _filterSource,
      sort: _sortBy,
      search: _searchCtrl.text.trim().isEmpty ? null : _searchCtrl.text.trim(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<IncomeProvider>();
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddTransactionSheet(context),
        backgroundColor: AppTheme.electricBlue,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: RefreshIndicator(
        onRefresh: () => p.loadTransactions(),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14),
                      decoration: InputDecoration(
                        hintText: 'Search transactions...',
                        prefixIcon: const Icon(Icons.search, color: AppTheme.textMuted, size: 20),
                        suffixIcon: _searchCtrl.text.isNotEmpty
                            ? IconButton(icon: const Icon(Icons.clear, size: 18), onPressed: () { _searchCtrl.clear(); _applyFilters(); })
                            : null,
                        contentPadding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                      onSubmitted: (_) => _applyFilters(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => setState(() => _showFilters = !_showFilters),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: _showFilters ? AppTheme.electricBlue.withValues(alpha: 0.15) : AppTheme.cardDark,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.filter_list, color: _showFilters ? AppTheme.electricBlue : AppTheme.textPrimary, size: 20),
                    ),
                  ),
                ],
              ),
              if (_showFilters) ...[
                const SizedBox(height: 12),
                GlassCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _filterSource,
                              items: [
                                const DropdownMenuItem(value: null, child: Text('All Sources')),
                                ...p.incomeSources.map((s) => DropdownMenuItem(
                                  value: s['name']?.toString(),
                                  child: Text(s['name']?.toString() ?? '', style: const TextStyle(fontSize: 13)),
                                )),
                              ],
                              onChanged: (v) => setState(() => _filterSource = v),
                              dropdownColor: AppTheme.cardLight,
                              style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13),
                              decoration: const InputDecoration(labelText: 'Source', contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _sortBy,
                              items: const [
                                DropdownMenuItem(value: 'date_desc', child: Text('Newest', style: TextStyle(fontSize: 13))),
                                DropdownMenuItem(value: 'date_asc', child: Text('Oldest', style: TextStyle(fontSize: 13))),
                                DropdownMenuItem(value: 'amount_desc', child: Text('Highest', style: TextStyle(fontSize: 13))),
                                DropdownMenuItem(value: 'amount_asc', child: Text('Lowest', style: TextStyle(fontSize: 13))),
                              ],
                              onChanged: (v) => setState(() => _sortBy = v ?? 'date_desc'),
                              dropdownColor: AppTheme.cardLight,
                              style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13),
                              decoration: const InputDecoration(labelText: 'Sort', contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () => _applyFilters(),
                          child: const Text('Apply Filters', style: TextStyle(fontSize: 13)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              if (p.isLoading)
                ...List.generate(3, (_) => const Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: ShimmerCard(height: 64),
                ))
              else if (p.transactions.isEmpty)
                GlassCard(child: Center(child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: Column(children: [
                    const Icon(Icons.receipt_long_outlined, color: AppTheme.textMuted, size: 48),
                    const SizedBox(height: 12),
                    const Text('No transactions yet', style: TextStyle(color: AppTheme.textSecondary)),
                    const SizedBox(height: 4),
                    const Text('Tap + to add income', style: TextStyle(color: AppTheme.textMuted, fontSize: 12)),
                  ]),
                )))
              else
                ...p.transactions.map((tx) => _TransactionTile(tx, context)),
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
    );
  }

  Widget _TransactionTile(Map<String, dynamic> tx, BuildContext context) {
    final amount = _n(tx['amount']);
    final source = tx['source_name']?.toString() ?? tx['type']?.toString() ?? 'Income';
    final dateStr = tx['date']?.toString() ?? '';
    final note = tx['note']?.toString();
    final desc = tx['description']?.toString();
    final method = tx['payment_method']?.toString() ?? 'Bank Transfer';
    final date = DateTime.tryParse(dateStr);
    final color = _sourceColor(source);
    final emoji = AppConstants.sourceEmojis[source] ?? '💰';

    return Dismissible(
      key: Key(tx['id'].toString()),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(color: AppTheme.red.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(14)),
        child: const Icon(Icons.delete, color: AppTheme.red),
      ),
      onDismissed: (_) => context.read<IncomeProvider>().deleteTransaction(tx['id']),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppTheme.cardDark, borderRadius: BorderRadius.circular(14)),
        child: Row(
          children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
              child: Center(child: Text(emoji, style: const TextStyle(fontSize: 20))),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(desc ?? note ?? source, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Text(source, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
                      const SizedBox(width: 6),
                      if (date != null) Text(DateFormat('dd MMM').format(date), style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
                      const SizedBox(width: 6),
                      Text(method, style: const TextStyle(color: AppTheme.textMuted, fontSize: 10)),
                    ],
                  ),
                ],
              ),
            ),
            Text(_fmtFull(amount), style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  void _showAddTransactionSheet(BuildContext context) {
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String selectedSource = 'Salary';
    String selectedMethod = 'Bank Transfer';
    String selectedType = 'custom';
    String selectedBeneficiary = 'Self';
    DateTime selectedDate = DateTime.now();
    final familyProvider = context.read<FamilyProvider>();
    if (familyProvider.members.isEmpty) familyProvider.loadFamilyMembers();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => Container(
          height: MediaQuery.of(context).size.height * 0.8,
          padding: const EdgeInsets.all(24),
          decoration: const BoxDecoration(
            color: AppTheme.cardDark,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppTheme.textMuted, borderRadius: BorderRadius.circular(2)))),
                const SizedBox(height: 20),
                const Text('Add Income', style: TextStyle(color: AppTheme.textPrimary, fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 20),
                const Text('Amount', style: TextStyle(color: AppTheme.textSecondary)),
                const SizedBox(height: 8),
                TextField(controller: amountCtrl, keyboardType: TextInputType.number,
                  decoration: const InputDecoration(prefixText: '₹ ', hintText: '0'),
                  style: const TextStyle(color: AppTheme.textPrimary, fontSize: 24, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                const Text('Source', style: TextStyle(color: AppTheme.textSecondary)),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: selectedSource,
                  items: AppConstants.incomeSourceTypes.map((t) => DropdownMenuItem(value: t, child: Text('${AppConstants.sourceEmojis[t] ?? ''} $t'))).toList(),
                  onChanged: (v) => setState(() { selectedSource = v ?? 'Salary'; }),
                  dropdownColor: AppTheme.cardLight, style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Date', style: TextStyle(color: AppTheme.textSecondary)),
                          const SizedBox(height: 8),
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
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Payment Method', style: TextStyle(color: AppTheme.textSecondary)),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            value: selectedMethod,
                            items: AppConstants.paymentMethods.map((m) => DropdownMenuItem(value: m, child: Text('${AppConstants.paymentMethodIcons[m] ?? ''} $m', style: const TextStyle(fontSize: 12)))).toList(),
                            onChanged: (v) => setState(() { selectedMethod = v ?? 'Bank Transfer'; }),
                            dropdownColor: AppTheme.cardLight, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 12),
                            decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 10)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(controller: descCtrl,
                  decoration: const InputDecoration(labelText: 'Description (optional)'),
                  style: const TextStyle(color: AppTheme.textPrimary)),
                const SizedBox(height: 12),
                TextField(controller: noteCtrl, maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Notes (optional)'),
                  style: const TextStyle(color: AppTheme.textPrimary)),
                const SizedBox(height: 16),
                const Text('Beneficiary', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
                const SizedBox(height: 8),
                Consumer<FamilyProvider>(
                  builder: (_, fp, __) {
                    final members = fp.members.where((m) => m.status == 'active').toList();
                    final options = ['Self', ...members.map((m) => m.name)];
                    return Wrap(
                      spacing: 8,
                      children: options.map((name) => ChoiceChip(
                        label: Text(name, style: TextStyle(color: selectedBeneficiary == name ? Colors.white : AppTheme.textSecondary, fontSize: 12)),
                        selected: selectedBeneficiary == name,
                        selectedColor: AppTheme.electricBlue,
                        backgroundColor: AppTheme.cardLight,
                        onSelected: (v) => setState(() => selectedBeneficiary = name),
                        side: BorderSide(color: selectedBeneficiary == name ? AppTheme.electricBlue : AppTheme.textMuted.withValues(alpha: 0.3)),
                      )).toList(),
                    );
                  },
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      final amount = double.tryParse(amountCtrl.text.trim());
                      if (amount == null || amount <= 0) return;
                      await context.read<IncomeProvider>().addTransaction({
                        'amount': amount,
                        'type': selectedType,
                        'source_name': selectedSource,
                        'date': DateFormat('yyyy-MM-dd').format(selectedDate),
                        'payment_method': selectedMethod,
                        'description': descCtrl.text.trim(),
                        'note': noteCtrl.text.trim(),
                        'status': 'received',
                        'beneficiary': selectedBeneficiary == 'Self' ? 'Self' : selectedBeneficiary,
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
      ),
    );
  }
}

// ─── TAB 4: SALARY TRACKER ─────────────────────────────────────────────────

class _SalaryTab extends StatefulWidget {
  @override
  State<_SalaryTab> createState() => _SalaryTabState();
}

class _SalaryTabState extends State<_SalaryTab> {
  @override
  Widget build(BuildContext context) {
    final p = context.watch<IncomeProvider>();
    final sd = p.salaryData;
    final records = (sd?['records'] as List?) ?? [];
    final promotions = (sd?['promotions'] as List?) ?? [];
    final salaryGrowth = _n(sd?['salary_growth']);
    final highestSalary = _n(sd?['highest_salary']);
    final avgSalary = _n(sd?['average_salary']);
    final salaryTrend = (sd?['salary_trend'] as List?) ?? [];

    return RefreshIndicator(
      onRefresh: () => p.loadSalaryHistory(),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Salary Tracker', style: TextStyle(color: AppTheme.textPrimary, fontSize: 20, fontWeight: FontWeight.bold)),
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => _showAddSalaryDialog(context),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(color: AppTheme.electricBlue.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(10)),
                        child: const Icon(Icons.add, color: AppTheme.electricBlue, size: 20),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () => _showAddPromotionDialog(context),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(color: AppTheme.purple.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(10)),
                        child: const Icon(Icons.work, color: AppTheme.purple, size: 20),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Salary stats
            Row(
              children: [
                Expanded(child: GlassCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Growth', style: TextStyle(color: AppTheme.textMuted, fontSize: 10)),
                    Text('${salaryGrowth.toStringAsFixed(1)}%', style: TextStyle(color: salaryGrowth >= 0 ? AppTheme.mintGreen : AppTheme.red, fontSize: 20, fontWeight: FontWeight.bold)),
                  ]),
                )),
                const SizedBox(width: 8),
                Expanded(child: GlassCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Highest', style: TextStyle(color: AppTheme.textMuted, fontSize: 10)),
                    Text(_fmtFull(highestSalary), style: const TextStyle(color: AppTheme.electricBlue, fontSize: 16, fontWeight: FontWeight.bold)),
                  ]),
                )),
                const SizedBox(width: 8),
                Expanded(child: GlassCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Average', style: TextStyle(color: AppTheme.textMuted, fontSize: 10)),
                    Text(_fmtFull(avgSalary), style: const TextStyle(color: AppTheme.purple, fontSize: 16, fontWeight: FontWeight.bold)),
                  ]),
                )),
              ],
            ),
            const SizedBox(height: 16),
            // Salary trend chart
            if (salaryTrend.isNotEmpty) ...[
              _sectionTitle('Salary Growth'),
              GlassCard(
                child: SizedBox(
                  height: 160,
                  child: _buildSalaryChart(salaryTrend),
                ),
              ),
              const SizedBox(height: 16),
            ],
            // Salary history list
            if (records.isNotEmpty) ...[
              _sectionTitle('Salary History'),
              ...records.map((r) => _SalaryRecordTile(r)),
              const SizedBox(height: 16),
            ],
            // Promotion tracker
            if (promotions.isNotEmpty) ...[
              _sectionTitle('Promotions'),
              ...promotions.map((r) => _PromotionTile(r, context)),
            ],
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  Widget _buildSalaryChart(List<dynamic> trend) {
    final values = trend.map((t) => _n(t['amount'])).toList();
    final maxVal = values.fold<double>(0, (m, v) => v > m ? v : m);
    final labels = trend.map((t) => t['year']?.toString() ?? '').toList();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(values.length, (i) {
        final height = maxVal > 0 ? (values[i] / maxVal) * 130 : 0.0;
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text('₹${(values[i] / 1000).toInt()}k', style: const TextStyle(color: AppTheme.textMuted, fontSize: 9)),
                const SizedBox(height: 4),
                Container(
                  height: height,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [AppTheme.electricBlue, AppTheme.mintGreen], begin: Alignment.bottomCenter, end: Alignment.topCenter),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                  ),
                ),
                const SizedBox(height: 4),
                Text(labels[i], style: const TextStyle(color: AppTheme.textMuted, fontSize: 9)),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _SalaryRecordTile(Map<String, dynamic> r) {
    final amount = _n(r['amount']);
    final employer = r['employer']?.toString() ?? 'Unknown';
    final effFrom = r['effective_from']?.toString() ?? '';
    final freq = r['frequency']?.toString() ?? 'monthly';
    final isCurrent = r['is_current'] == true;
    final date = DateTime.tryParse(effFrom);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppTheme.cardDark, borderRadius: BorderRadius.circular(14), border: isCurrent ? Border.all(color: AppTheme.mintGreen.withValues(alpha: 0.3)) : null),
      child: Row(
        children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(color: (isCurrent ? AppTheme.mintGreen : AppTheme.electricBlue).withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
            child: Icon(isCurrent ? Icons.check_circle : Icons.business_center, color: isCurrent ? AppTheme.mintGreen : AppTheme.electricBlue, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(employer, style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w500)),
              Text('${freq[0].toUpperCase()}${freq.substring(1)} • ${date != null ? DateFormat('MMM yyyy').format(date) : effFrom}', style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
            ],
          )),
          Text(_fmtFull(amount), style: TextStyle(color: isCurrent ? AppTheme.mintGreen : AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _PromotionTile(Map<String, dynamic> r, BuildContext context) {
    final company = r['company']?.toString() ?? '';
    final designation = r['designation']?.toString() ?? '';
    final before = _n(r['salary_before']);
    final after = _n(r['salary_after']);
    final promDate = DateTime.tryParse(r['promotion_date']?.toString() ?? '');
    final hike = before > 0 ? ((after - before) / before) * 100 : 0;

    return Dismissible(
      key: Key(r['id'].toString()),
      direction: DismissDirection.endToStart,
      background: Container(alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(color: AppTheme.red.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(14)),
        child: const Icon(Icons.delete, color: AppTheme.red)),
      onDismissed: (_) => context.read<IncomeProvider>().deletePromotion(r['id']),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppTheme.cardLight, borderRadius: BorderRadius.circular(14)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Icon(Icons.work, color: AppTheme.purple, size: 18),
              const SizedBox(width: 8),
              Text(company, style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w600)),
              const Spacer(),
              if (promDate != null) Text(DateFormat('MMM yyyy').format(promDate), style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
            ]),
            const SizedBox(height: 6),
            Text(designation, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
            const SizedBox(height: 6),
            Row(children: [
              Text('₹${before.toStringAsFixed(0)} → ', style: const TextStyle(color: AppTheme.textMuted, fontSize: 13)),
              Text('₹${after.toStringAsFixed(0)}', style: const TextStyle(color: AppTheme.mintGreen, fontSize: 14, fontWeight: FontWeight.bold)),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(color: AppTheme.mintGreen.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(6)),
                child: Text('+${hike.toStringAsFixed(0)}%', style: const TextStyle(color: AppTheme.mintGreen, fontSize: 10, fontWeight: FontWeight.bold)),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  void _showAddSalaryDialog(BuildContext context) {
    final amountCtrl = TextEditingController();
    final employerCtrl = TextEditingController();
    String selectedFreq = 'monthly';
    int creditDay = 1;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          backgroundColor: AppTheme.cardDark,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Add Salary Record', style: TextStyle(color: AppTheme.textPrimary)),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: employerCtrl, decoration: const InputDecoration(labelText: 'Employer'), style: const TextStyle(color: AppTheme.textPrimary)),
            const SizedBox(height: 12),
            TextField(controller: amountCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Amount', prefixText: '₹ '), style: const TextStyle(color: AppTheme.textPrimary)),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: selectedFreq, items: ['monthly','yearly','weekly','one_time'].map((f) => DropdownMenuItem(value: f, child: Text(f[0].toUpperCase() + f.substring(1)))).toList(),
              onChanged: (v) => setState(() { selectedFreq = v ?? 'monthly'; }),
              dropdownColor: AppTheme.cardLight, style: const TextStyle(color: AppTheme.textPrimary),
              decoration: const InputDecoration(labelText: 'Frequency'),
            ),
            const SizedBox(height: 12),
            TextField(controller: TextEditingController(text: creditDay.toString()), keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Credit Day (1-31)'),
              style: const TextStyle(color: AppTheme.textPrimary), onChanged: (v) => creditDay = int.tryParse(v) ?? 1),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(onPressed: () async {
              final amount = double.tryParse(amountCtrl.text);
              if (amount == null || amount <= 0) return;
              await context.read<IncomeProvider>().addSalaryRecord({
                'amount': amount, 'employer': employerCtrl.text.trim(),
                'frequency': selectedFreq, 'salary_credit_day': creditDay,
              });
              if (ctx.mounted) Navigator.pop(ctx);
            }, child: const Text('Save')),
          ],
        ),
      ),
    );
  }

  void _showAddPromotionDialog(BuildContext context) {
    final companyCtrl = TextEditingController();
    final designationCtrl = TextEditingController();
    final beforeCtrl = TextEditingController();
    final afterCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    DateTime promDate = DateTime.now();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          backgroundColor: AppTheme.cardDark,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Add Promotion', style: TextStyle(color: AppTheme.textPrimary)),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: companyCtrl, decoration: const InputDecoration(labelText: 'Company'), style: const TextStyle(color: AppTheme.textPrimary)),
              const SizedBox(height: 12),
              TextField(controller: designationCtrl, decoration: const InputDecoration(labelText: 'Designation'), style: const TextStyle(color: AppTheme.textPrimary)),
              const SizedBox(height: 12),
              TextField(controller: beforeCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Salary Before', prefixText: '₹ '), style: const TextStyle(color: AppTheme.textPrimary)),
              const SizedBox(height: 12),
              TextField(controller: afterCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Salary After', prefixText: '₹ '), style: const TextStyle(color: AppTheme.textPrimary)),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () async {
                  final d = await showDatePicker(context: context, initialDate: promDate, firstDate: DateTime(2020), lastDate: DateTime(2030));
                  if (d != null) setState(() => promDate = d);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  decoration: BoxDecoration(color: AppTheme.cardLight, borderRadius: BorderRadius.circular(16)),
                  child: Row(children: [
                    const Icon(Icons.calendar_today, color: AppTheme.textMuted, size: 16),
                    const SizedBox(width: 8),
                    Text(DateFormat('dd MMM yyyy').format(promDate), style: const TextStyle(color: AppTheme.textPrimary)),
                  ]),
                ),
              ),
              const SizedBox(height: 12),
              TextField(controller: notesCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Notes (optional)'), style: const TextStyle(color: AppTheme.textPrimary)),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(onPressed: () async {
              final after = double.tryParse(afterCtrl.text);
              if (after == null || after <= 0) return;
              await context.read<IncomeProvider>().addPromotion({
                'company': companyCtrl.text.trim(), 'designation': designationCtrl.text.trim(),
                'salary_before': double.tryParse(beforeCtrl.text) ?? 0, 'salary_after': after,
                'promotion_date': DateFormat('yyyy-MM-dd').format(promDate),
                'notes': notesCtrl.text.trim(),
              });
              if (ctx.mounted) Navigator.pop(ctx);
            }, child: const Text('Save')),
          ],
        ),
      ),
    );
  }
}

// ─── TAB 5: ANALYTICS ──────────────────────────────────────────────────────

class _AnalyticsTab extends StatefulWidget {
  @override
  State<_AnalyticsTab> createState() => _AnalyticsTabState();
}

class _AnalyticsTabState extends State<_AnalyticsTab> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<IncomeProvider>().loadIncomeAnalytics();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<IncomeProvider>();
    final ad = p.analyticsData;

    return RefreshIndicator(
      onRefresh: () => p.loadIncomeAnalytics(),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Growth analysis
            if (ad?['growth_analysis'] != null) ...[
              _GrowthCard(ad!['growth_analysis'] as Map<String, dynamic>),
              const SizedBox(height: 12),
            ],
            // Source pie chart
            if ((ad?['source_breakdown'] as List?)?.isNotEmpty ?? false) ...[
              _SourcePieChart(ad!['source_breakdown'] as List),
              const SizedBox(height: 12),
            ],
            // Monthly trend
            if ((ad?['monthly_trend'] as List?)?.isNotEmpty ?? false) ...[
              _MonthlyTrendChart(ad!['monthly_trend'] as List),
              const SizedBox(height: 12),
            ],
            // Yearly trend
            if ((ad?['yearly_trend'] as List?)?.isNotEmpty ?? false) ...[
              _YearlyTrendChart(ad!['yearly_trend'] as List),
              const SizedBox(height: 12),
            ],
            // Source performance
            if ((ad?['source_performance'] as List?)?.isNotEmpty ?? false) ...[
              _sectionTitle('Source Performance'),
              ...(ad!['source_performance'] as List).map((s) => _SourcePerformanceCard(s)),
              const SizedBox(height: 80),
            ],
          ],
        ),
      ),
    );
  }
}

class _GrowthCard extends StatelessWidget {
  final Map<String, dynamic> g;
  const _GrowthCard(this.g);

  @override
  Widget build(BuildContext context) {
    final current = _n(g['current_month']);
    final previous = _n(g['previous_month']);
    final diff = _n(g['difference']);
    final pct = _n(g['growth_percentage']);
    final isPositive = g['is_positive'] == true;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Growth Analysis', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Row(
            children: [
              _gStat('Current Month', _fmtFull(current), AppTheme.mintGreen),
              const SizedBox(width: 8),
              _gStat('Previous Month', _fmtFull(previous), AppTheme.textSecondary),
              const SizedBox(width: 8),
              _gStat('Difference', '${isPositive ? '+' : ''}${_fmtFull(diff.abs())}', isPositive ? AppTheme.mintGreen : AppTheme.red),
              const SizedBox(width: 8),
              _gStat('Growth', '${isPositive ? '+' : ''}${pct.toStringAsFixed(1)}%', isPositive ? AppTheme.mintGreen : AppTheme.red),
            ],
          ),
        ],
      ),
    );
  }

  Widget _gStat(String label, String value, Color color) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: AppTheme.textMuted, fontSize: 9)),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

class _SourcePieChart extends StatelessWidget {
  final List<dynamic> sources;
  const _SourcePieChart(this.sources);

  @override
  Widget build(BuildContext context) {
    final colors = [AppTheme.mintGreen, AppTheme.electricBlue, AppTheme.purple, AppTheme.orange, AppTheme.red, AppTheme.textMuted];
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Source Breakdown', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          SizedBox(
            height: 200,
            child: Row(
              children: [
                Expanded(
                  child: PieChart(PieChartData(
                    sections: sources.asMap().entries.map((e) {
                      final s = e.value as Map<String, dynamic>;
                      return PieChartSectionData(
                        value: _n(s['total']), color: colors[e.key % colors.length],
                        radius: _n(s['total']) > (sources.map((s) => _n((s as Map)['total'])).fold(0.0, (a, b) => a + b) / 3) ? 60 : 45,
                        title: '${(_n(s['total']) / (sources.map((s) => _n((s as Map)['total'])).fold(1.0, (a, b) => a + b)) * 100).toStringAsFixed(0)}%',
                        titleStyle: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                      );
                    }).toList(),
                    sectionsSpace: 2, centerSpaceRadius: 40,
                  )),
                ),
                const SizedBox(width: 12),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: sources.take(6).toList().asMap().entries.map((e) {
                    final s = e.value as Map<String, dynamic>;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Container(width: 10, height: 10, decoration: BoxDecoration(color: colors[e.key % colors.length], borderRadius: BorderRadius.circular(3))),
                        const SizedBox(width: 6),
                        Text(s['name']?.toString() ?? '', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
                      ]),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthlyTrendChart extends StatelessWidget {
  final List<dynamic> trend;
  const _MonthlyTrendChart(this.trend);

  @override
  Widget build(BuildContext context) {
    final values = trend.map((t) => _n(t['total'])).toList();
    final labels = trend.map((t) => t['label']?.toString() ?? '').toList();
    final maxVal = values.fold<double>(0, (m, v) => v > m ? v : m);

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Monthly Trend (12 months)', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          SizedBox(
            height: 180,
            child: BarChart(BarChartData(
              alignment: BarChartAlignment.spaceAround,
              maxY: maxVal * 1.2,
              titlesData: FlTitlesData(
                bottomTitles: AxisTitles(sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (v, _) {
                    final i = v.toInt();
                    if (i < 0 || i >= labels.length) return const SizedBox();
                    final parts = labels[i].split(' ');
                    return Padding(padding: const EdgeInsets.only(top: 4),
                      child: Text(parts.length >= 2 ? '${parts[0]}' : labels[i], style: const TextStyle(color: AppTheme.textMuted, fontSize: 8)));
                  },
                  reservedSize: 24,
                )),
                leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              borderData: FlBorderData(show: false),
              barGroups: values.asMap().entries.map((e) => BarChartGroupData(x: e.key, barRods: [
                BarChartRodData(toY: e.value, color: AppTheme.mintGreen, width: 12, borderRadius: const BorderRadius.vertical(top: Radius.circular(4))),
              ])).toList(),
            )),
          ),
        ],
      ),
    );
  }
}

class _YearlyTrendChart extends StatelessWidget {
  final List<dynamic> trend;
  const _YearlyTrendChart(this.trend);

  @override
  Widget build(BuildContext context) {
    final values = trend.map((t) => _n(t['total'])).toList();
    final labels = trend.map((t) => t['year']?.toString() ?? '').toList();
    final maxVal = values.fold<double>(0, (m, v) => v > m ? v : m);

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Yearly Trend', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          SizedBox(
            height: 160,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(values.length, (i) {
                final h = maxVal > 0 ? (values[i] / maxVal) * 120 : 0.0;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text('₹${(values[i] / 100000).toStringAsFixed(1)}L', style: const TextStyle(color: AppTheme.textMuted, fontSize: 9)),
                        const SizedBox(height: 4),
                        Container(height: h, decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [AppTheme.purple, AppTheme.electricBlue], begin: Alignment.bottomCenter, end: Alignment.topCenter),
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                        )),
                        const SizedBox(height: 4),
                        Text(labels[i], style: const TextStyle(color: AppTheme.textMuted, fontSize: 10)),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _SourcePerformanceCard extends StatelessWidget {
  final Map<String, dynamic> s;
  const _SourcePerformanceCard(this.s);

  @override
  Widget build(BuildContext context) {
    final name = s['name']?.toString() ?? '';
    final total = _n(s['total']);
    final growth = _n(s['growth']);
    final consistency = _n(s['consistency']);
    final contribution = _n(s['contribution']);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: GlassCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Text(name, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 15, fontWeight: FontWeight.w600)),
              const Spacer(),
              Text(_fmtFull(total), style: const TextStyle(color: AppTheme.mintGreen, fontSize: 16, fontWeight: FontWeight.bold)),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              _perfBar('Growth', growth, growth >= 0 ? AppTheme.mintGreen : AppTheme.red),
              const SizedBox(width: 8),
              _perfBar('Consistency', consistency, AppTheme.electricBlue),
              const SizedBox(width: 8),
              _perfBar('Contribution', contribution, AppTheme.purple),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _perfBar(String label, double value, Color color) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: const TextStyle(color: AppTheme.textMuted, fontSize: 9)),
              Text('${value.toStringAsFixed(0)}%', style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: (value.clamp(0, 100)) / 100,
              backgroundColor: AppTheme.cardLight,
              valueColor: AlwaysStoppedAnimation<Color>(color),
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── TAB 6: FORECASTING ────────────────────────────────────────────────────

class _ForecastTab extends StatefulWidget {
  @override
  State<_ForecastTab> createState() => _ForecastTabState();
}

class _ForecastTabState extends State<_ForecastTab> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<IncomeProvider>().loadIncomeForecast();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<IncomeProvider>();
    final fd = p.forecastData;

    return RefreshIndicator(
      onRefresh: () => p.loadIncomeForecast(),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: AppTheme.purple.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.auto_awesome, color: AppTheme.purple, size: 24),
              ),
              const SizedBox(width: 12),
              const Text('AI Income Forecast', style: TextStyle(color: AppTheme.textPrimary, fontSize: 20, fontWeight: FontWeight.bold)),
            ]),
            const SizedBox(height: 20),
            if (fd == null && p.isLoading)
              const Center(child: CircularProgressIndicator())
            else if (fd == null)
              const GlassCard(child: Center(child: Padding(
                padding: EdgeInsets.all(40),
                child: Text('Not enough data to forecast. Add more income transactions.', style: TextStyle(color: AppTheme.textSecondary)),
              )))
            else ...[
              Row(
                children: [
                  _forecastCard('Next Month', fd['next_month'], AppTheme.mintGreen),
                  const SizedBox(width: 8),
                  _forecastCard('3 Months', fd['three_month'], AppTheme.electricBlue),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _forecastCard('6 Months', fd['six_month'], AppTheme.purple),
                  const SizedBox(width: 8),
                  _forecastCard('1 Year', fd['one_year'], AppTheme.orange),
                ],
              ),
              const SizedBox(height: 16),
              // Trend data chart
              if ((fd['trend_data'] as List?)?.isNotEmpty ?? false) ...[
                _sectionTitle('Income Trend (12 months)'),
                GlassCard(
                  child: SizedBox(
                    height: 180,
                    child: _buildForecastChart(fd!['trend_data'] as List, fd),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              // Insights
              if ((fd['insights'] as List?)?.isNotEmpty ?? false) ...[
                _sectionTitle('Insights'),
                ...(fd!['insights'] as List).map((ins) {
                  final msg = (ins is Map) ? (ins['message']?.toString() ?? ins.toString()) : ins.toString();
                  final type = (ins is Map) ? ins['type']?.toString() : '';
                  Color c = AppTheme.electricBlue;
                  IconData icon = Icons.lightbulb_outline;
                  if (type == 'growth' || type == 'forecast') { c = AppTheme.mintGreen; icon = Icons.trending_up; }
                  else if (type == 'decline') { c = AppTheme.orange; icon = Icons.warning_amber; }
                  else if (type == 'diversity') { c = AppTheme.purple; icon = Icons.account_balance; }
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: c.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(14)),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Icon(icon, color: c, size: 18),
                      const SizedBox(width: 10),
                      Expanded(child: Text(msg, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13))),
                    ]),
                  );
                }),
              ],
            ],
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  Widget _forecastCard(String label, dynamic data, Color color) {
    if (data == null) return Expanded(child: GlassCard(child: Center(child: Text('No data', style: TextStyle(color: AppTheme.textMuted)))));
    final expected = _n((data is Map) ? data['expected'] : 0);
    final confidence = _n((data is Map) ? data['confidence'] : 0);

    return Expanded(
      child: GlassCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: AppTheme.textMuted, fontSize: 10)),
            const SizedBox(height: 6),
            Text(_fmtFull(expected), style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Row(children: [
              Icon(Icons.trending_up, color: color, size: 14),
              const SizedBox(width: 4),
              Text('${confidence.toStringAsFixed(0)}% confidence', style: const TextStyle(color: AppTheme.textMuted, fontSize: 10)),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _buildForecastChart(List<dynamic> trendData, Map<String, dynamic> fd) {
    final historical = trendData.map((t) => _n(t['total'])).toList();
    final nextMonthData = fd['next_month'];
    final nextMonth = (nextMonthData is Map) ? _n(nextMonthData['expected']) : 0;
    final allValues = [...historical, nextMonth];
    final maxVal = allValues.fold<double>(0, (m, v) {
      final val = (v is num) ? v.toDouble() : 0.0;
      return val > m ? val : m;
    });
    final labels = [...trendData.map((t) {
      final m = (t['month'] as num?)?.toInt() ?? 0;
      return ['','Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'][m];
    }), 'Forecast'];

    return BarChart(BarChartData(
      alignment: BarChartAlignment.spaceAround,
      maxY: maxVal * 1.2,
      titlesData: FlTitlesData(
        bottomTitles: AxisTitles(sideTitles: SideTitles(
          showTitles: true,
          getTitlesWidget: (v, _) {
            final i = v.toInt();
            if (i < 0 || i >= labels.length) return const SizedBox();
            return Padding(padding: const EdgeInsets.only(top: 4),
              child: Text(labels[i], style: TextStyle(color: i == labels.length - 1 ? AppTheme.purple : AppTheme.textMuted, fontSize: 8)));
          }, reservedSize: 24,
        )),
        leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
      ),
      borderData: FlBorderData(show: false),
      barGroups: allValues.asMap().entries.map((e) {
        final isForecast = e.key == allValues.length - 1;
        return BarChartGroupData(x: e.key, barRods: [
          BarChartRodData(
            toY: e.value is num ? (e.value as num).toDouble() : 0.0,
            color: isForecast ? AppTheme.purple : AppTheme.mintGreen,
            width: isForecast ? 18 : 12,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          ),
        ]);
      }).toList(),
    ));
  }
}

// ─── TAB 7: REPORTS ────────────────────────────────────────────────────────

class _ReportsTab extends StatefulWidget {
  @override
  State<_ReportsTab> createState() => _ReportsTabState();
}

class _ReportsTabState extends State<_ReportsTab> {
  String _reportType = 'monthly';

  @override
  Widget build(BuildContext context) {
    final p = context.watch<IncomeProvider>();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Income Reports', style: TextStyle(color: AppTheme.textPrimary, fontSize: 20, fontWeight: FontWeight.bold)),
              if (p.reportData != null)
                GestureDetector(
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('PDF generation from app - share the data below'), backgroundColor: AppTheme.electricBlue),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: AppTheme.electricBlue.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.download, color: AppTheme.electricBlue, size: 22),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: _reportTypeBtn('Monthly', 'monthly')),
            const SizedBox(width: 8),
            Expanded(child: _reportTypeBtn('Yearly', 'yearly')),
            const SizedBox(width: 8),
            Expanded(child: _reportTypeBtn('Sources', 'sources')),
            const SizedBox(width: 8),
            Expanded(child: _reportTypeBtn('Salary', 'salary')),
          ]),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => _generateReport(context),
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Generate Report'),
          ),
          const SizedBox(height: 20),
          // Report result
          if (p.isLoading)
            const Center(child: CircularProgressIndicator())
          else if (p.reportData != null) ...[
            _ReportSummary(p.reportData!),
            const SizedBox(height: 12),
            _ReportSources(p.reportData!),
            const SizedBox(height: 12),
            if ((p.reportData!['monthly_trend'] as List?)?.isNotEmpty ?? false)
              _ReportChart(p.reportData!['monthly_trend'] as List),
            const SizedBox(height: 12),
            _ReportObservations(p.reportData!),
          ] else
            GlassCard(
              child: Center(child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Column(children: [
                  const Icon(Icons.description_outlined, color: AppTheme.textMuted, size: 48),
                  const SizedBox(height: 12),
                  const Text('Generate a report to see data', style: TextStyle(color: AppTheme.textSecondary)),
                ]),
              )),
            ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _reportTypeBtn(String label, String value) {
    final isSelected = _reportType == value;
    return GestureDetector(
      onTap: () => setState(() => _reportType = value),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.electricBlue.withValues(alpha: 0.15) : AppTheme.cardDark,
          borderRadius: BorderRadius.circular(12),
          border: isSelected ? Border.all(color: AppTheme.electricBlue.withValues(alpha: 0.3)) : null,
        ),
        child: Text(label, textAlign: TextAlign.center,
          style: TextStyle(color: isSelected ? AppTheme.electricBlue : AppTheme.textSecondary, fontSize: 12, fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal)),
      ),
    );
  }

  Future<void> _generateReport(BuildContext context) async {
    final p = context.read<IncomeProvider>();
    final now = DateTime.now();
    if (_reportType == 'monthly') {
      await p.loadIncomeReports(year: now.year, month: now.month, type: 'monthly');
    } else if (_reportType == 'yearly') {
      await p.loadIncomeReports(year: now.year, type: 'yearly');
    } else if (_reportType == 'sources') {
      await p.loadIncomeReports(year: now.year, type: 'monthly');
    } else if (_reportType == 'salary') {
      await p.loadSalaryHistory();
    }
  }

  Widget _ReportSummary(Map<String, dynamic> rd) {
    final summary = rd['summary'] as Map<String, dynamic>?;
    if (summary == null) return const SizedBox();
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Summary - ${summary['period']?.toString() ?? ''}', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          _infoRow('Total Income', _fmtFull(_n(summary['total_income']))),
          _infoRow('Transactions', summary['transaction_count'].toString()),
          _infoRow('Sources', summary['source_count'].toString()),
          _infoRow('Growth', '${summary['growth_percentage']?.toString() ?? '0'}%'),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
        Text(value, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13, fontWeight: FontWeight.w600)),
      ]),
    );
  }

  Widget _ReportSources(Map<String, dynamic> rd) {
    final sources = (rd['sources'] as List?) ?? [];
    if (sources.isEmpty) return const SizedBox();
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Income Sources', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          ...sources.map((s) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              Container(width: 8, height: 8, decoration: BoxDecoration(color: _sourceColor(s['name']?.toString() ?? ''), borderRadius: BorderRadius.circular(2))),
              const SizedBox(width: 8),
              Expanded(child: Text(s['name']?.toString() ?? '', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13))),
              Text('${_n(s['percentage']).toStringAsFixed(0)}%', style: const TextStyle(color: AppTheme.textMuted, fontSize: 12)),
              const SizedBox(width: 8),
              Text(_fmtFull(_n(s['total'])), style: const TextStyle(color: AppTheme.mintGreen, fontSize: 13, fontWeight: FontWeight.w600)),
            ]),
          )),
        ],
      ),
    );
  }

  Widget _ReportChart(List<dynamic> trend) {
    final values = trend.map((t) => _n(t['total'])).toList();
    final labels = trend.map((t) => t['label']?.toString() ?? '').toList();
    final maxVal = values.fold<double>(0, (m, v) => v > m ? v : m);

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Monthly Trend', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          SizedBox(
            height: 150,
            child: BarChart(BarChartData(
              alignment: BarChartAlignment.spaceAround,
              maxY: maxVal * 1.2,
              titlesData: FlTitlesData(
                bottomTitles: AxisTitles(sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (v, _) {
                    final i = v.toInt();
                    if (i < 0 || i >= labels.length) return const SizedBox();
                    return Padding(padding: const EdgeInsets.only(top: 4), child: Text(labels[i], style: const TextStyle(color: AppTheme.textMuted, fontSize: 8)));
                  }, reservedSize: 20,
                )),
                leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              borderData: FlBorderData(show: false),
              barGroups: values.asMap().entries.map((e) => BarChartGroupData(x: e.key, barRods: [
                BarChartRodData(toY: e.value, color: AppTheme.mintGreen, width: 12, borderRadius: const BorderRadius.vertical(top: Radius.circular(4))),
              ])).toList(),
            )),
          ),
        ],
      ),
    );
  }

  Widget _ReportObservations(Map<String, dynamic> rd) {
    final obs = (rd['ai_observations'] as List?) ?? [];
    if (obs.isEmpty) return const SizedBox();
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('AI Observations', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          ...obs.map((o) => Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.auto_awesome, color: AppTheme.electricBlue, size: 14),
              const SizedBox(width: 8),
              Expanded(child: Text(o.toString(), style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12))),
            ]),
          )),
        ],
      ),
    );
  }
}

// ─── Color Helpers ─────────────────────────────────────────────────────────

Color _sourceColor(String source) {
  switch (source) {
    case 'Salary': return AppTheme.electricBlue;
    case 'Business': return AppTheme.orange;
    case 'Freelancing': return AppTheme.purple;
    case 'Daily Wages': return AppTheme.mintGreen;
    case 'Rental Income': return Colors.teal;
    case 'Investment Returns': return Colors.pink;
    case 'Commission': return Colors.amber;
    case 'Pension': return Colors.indigo;
    case 'Scholarship': return AppTheme.mintGreen;
    case 'Side Hustle': return Colors.lime;
    default: return AppTheme.textSecondary;
  }
}

