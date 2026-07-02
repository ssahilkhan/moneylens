import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../config/theme.dart';
import '../../services/pdf_service.dart';
import '../../providers/goal_provider.dart';
import '../../providers/trip_provider.dart';
import '../../widgets/glass_card.dart';

class _ReportCat {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final String endpoint;
  final bool needsParams;
  _ReportCat(this.id, this.title, this.subtitle, this.icon, this.color, this.endpoint, {this.needsParams = false});
}

final _categories = [
  _ReportCat('monthly', 'Monthly Expense', 'Detailed monthly breakdown', Icons.receipt_long, AppTheme.electricBlue, '/monthly', needsParams: true),
  _ReportCat('transactions', 'Transaction History', 'Complete transaction log', Icons.history, AppTheme.mintGreen, '/transactions', needsParams: true),
  _ReportCat('income', 'Income Statement', 'Income vs expenses summary', Icons.trending_up, AppTheme.purple, '/income'),
  _ReportCat('annual', 'Annual Report', 'Full year financial overview', Icons.calendar_today, AppTheme.orange, '/annual', needsParams: true),
  _ReportCat('ai-review', 'AI Review', 'AI-powered monthly analysis', Icons.auto_awesome, const Color(0xFFFF9800), '/ai-review', needsParams: true),
  _ReportCat('goals', 'Goal Progress', 'Track goal contributions', Icons.flag, AppTheme.red, '/goal', needsParams: true),
  _ReportCat('investments', 'Portfolio', 'Investment performance', Icons.show_chart, AppTheme.purple, '/investments'),
  _ReportCat('trips', 'Trip Expenses', 'Trip settlements', Icons.flight, AppTheme.electricBlue, '/trip', needsParams: true),
  _ReportCat('family', 'Family Spending', 'Per-member breakdown', Icons.people, AppTheme.mintGreen, '/family', needsParams: true),
  _ReportCat('emergency-fund', 'Emergency Fund', 'Safety net status', Icons.savings, const Color(0xFF4CAF50), '/emergency-fund'),
  _ReportCat('custom', 'Custom Report', 'Build your own', Icons.build, AppTheme.orange, '/custom-report'),
];

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final PdfService _pdfService = PdfService();
  List<Map<String, String>> _recentReports = [];
  List<Map<String, dynamic>> _favorites = [];
  List<Map<String, dynamic>> _scheduled = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<GoalProvider>().loadGoals();
      context.read<TripProvider>().loadTrips();
      _loadData();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final recent = await _pdfService.getRecentReports();
      final favs = await _pdfService.getFavorites();
      final sched = await _pdfService.getScheduledReports();
      if (mounted) setState(() { _recentReports = recent; _favorites = favs; _scheduled = sched; });
    } catch (_) {}
    setState(() => _isLoading = false);
  }

  Future<void> _generate(Future<void> Function() generate) async {
    try {
      await generate();
      await _loadData();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppTheme.red),
        );
      }
    }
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
              onPressed: () { Navigator.pop(ctx); onPicked(year, month); },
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
                  child: Text('$y', style: TextStyle(
                    color: y == year ? AppTheme.electricBlue : AppTheme.textPrimary,
                    fontSize: y == year ? 22 : 18,
                    fontWeight: y == year ? FontWeight.bold : FontWeight.normal,
                  )),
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
              onPressed: () { Navigator.pop(ctx); onPicked(year); },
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
                onTap: () { Navigator.pop(ctx); if (goal.id != null) onPicked(goal.id!); },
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
                onTap: () { Navigator.pop(ctx); if (trip.id != null) onPicked(trip.id!); },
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

  void _generateCategory(_ReportCat cat) {
    if (cat.id == 'monthly') {
      _pickMonthYear((y, m) => _generate(() => _pdfService.monthlyReport(y, m)));
    } else if (cat.id == 'transactions') {
      _pickMonthYear((y, m) => _generate(() => _pdfService.transactionReport(year: y, month: m)));
    } else if (cat.id == 'income') {
      _generate(() => _pdfService.incomeReport());
    } else if (cat.id == 'annual') {
      _pickYear((y) => _generate(() => _pdfService.annualReport(y)));
    } else if (cat.id == 'ai-review') {
      _pickMonthYear((y, m) => _generate(() => _pdfService.aiReview(y, m)));
    } else if (cat.id == 'goals') {
      _pickGoal((g) => _generate(() => _pdfService.goalReport(g)));
    } else if (cat.id == 'investments') {
      _generate(() => _pdfService.investmentReport());
    } else if (cat.id == 'trips') {
      _pickTrip((t) => _generate(() => _pdfService.tripReport(t)));
    } else if (cat.id == 'family') {
      _pickMonthYear((y, m) => _generate(() => _pdfService.incomeReport())); // Placeholder
    } else if (cat.id == 'emergency-fund') {
      _generate(() => _pdfService.emergencyFundReport());
    } else if (cat.id == 'custom') {
      _showCustomReportBuilder();
    }
  }

  void _showCustomReportBuilder() {
    final titleCtl = TextEditingController();
    final sections = <Map<String, dynamic>>[];
    final availableSections = [
      {'key': 'overview', 'title': 'Financial Overview', 'type': 'summary'},
      {'key': 'expenses', 'title': 'Expense List', 'type': 'table'},
      {'key': 'income', 'title': 'Income List', 'type': 'table'},
      {'key': 'categoryBreakdown', 'title': 'Category Breakdown', 'type': 'chart'},
      {'key': 'analysis', 'title': 'AI Analysis', 'type': 'text'},
    ];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.cardDark,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Custom Report', style: TextStyle(color: AppTheme.textPrimary)),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: titleCtl,
                    style: const TextStyle(color: AppTheme.textPrimary),
                    decoration: const InputDecoration(
                      labelText: 'Report Title',
                      labelStyle: TextStyle(color: AppTheme.textSecondary),
                      enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppTheme.textMuted)),
                      focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppTheme.electricBlue)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text('Select Sections:', style: TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  ...availableSections.map((s) => CheckboxListTile(
                    dense: true,
                    title: Text(s['title'] as String, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13)),
                    value: sections.any((sec) => sec['key'] == s['key']),
                    activeColor: AppTheme.electricBlue,
                    onChanged: (v) {
                      setDialogState(() {
                        if (v == true) {
                          sections.add({'key': s['key'], 'title': s['title'], 'type': s['type']});
                        } else {
                          sections.removeWhere((sec) => sec['key'] == s['key']);
                        }
                      });
                    },
                  )),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel', style: TextStyle(color: AppTheme.textSecondary)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.electricBlue),
              onPressed: sections.isEmpty || titleCtl.text.isEmpty ? null : () {
                Navigator.pop(ctx);
                _generate(() => _pdfService.customReport(titleCtl.text, sections));
              },
              child: const Text('Generate'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        backgroundColor: AppTheme.background,
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
          onRefresh: _loadData,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Report Center', style: TextStyle(
                          color: AppTheme.textPrimary, fontSize: 24, fontWeight: FontWeight.bold,
                        )),
                        const SizedBox(height: 4),
                        Text('${_recentReports.length} reports generated', style: const TextStyle(
                          color: AppTheme.textSecondary, fontSize: 13,
                        )),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.refresh, color: AppTheme.textSecondary),
                      onPressed: _loadData,
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Quick Actions
                Row(
                  children: [
                    _QuickAction(
                      icon: Icons.add_circle_outline,
                      label: 'New Report',
                      onTap: () => _showCategoryGrid(context),
                    ),
                    const SizedBox(width: 12),
                    _QuickAction(
                      icon: Icons.schedule,
                      label: 'Schedule',
                      onTap: () => _showScheduleDialog(context),
                    ),
                    const SizedBox(width: 12),
                    _QuickAction(
                      icon: Icons.bookmark_outline,
                      label: 'Templates',
                      onTap: () => _showTemplates(context),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Category Grid
                _buildCategoryGrid(),
                const SizedBox(height: 24),

                // Recent Reports
                if (_recentReports.isNotEmpty) ...[
                  _sectionHeader('Recent Reports', Icons.history),
                  const SizedBox(height: 12),
                  ..._recentReports.take(5).map((r) => _RecentTile(
                    filename: r['filename'] ?? '',
                    date: r['date'] ?? '',
                    onTap: () {},
                    onDelete: () async {
                      final prefs = await SharedPreferences.getInstance();
                      final recent = prefs.getStringList('report_history') ?? [];
                      recent.removeWhere((e) => e.startsWith(r['date'] ?? ''));
                      await prefs.setStringList('report_history', recent);
                      _loadData();
                    },
                  )),
                  const SizedBox(height: 20),
                ],

                // Favorites
                if (_favorites.isNotEmpty) ...[
                  _sectionHeader('Favorites', Icons.bookmark),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 100,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _favorites.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (_, i) {
                        final f = _favorites[i];
                        return _FavoriteTile(
                          title: f['title'] as String? ?? 'Report',
                          onTap: () => _generate(() => _pdfService.downloadAndShare(
                            f['endpoint'] as String? ?? '',
                            'favorite.pdf',
                            queryParams: (f['params'] as Map<String, dynamic>?)?.map((k, v) => MapEntry(k, v.toString())),
                          )),
                          onDelete: () async {
                            await _pdfService.removeFavorite(i);
                            _loadData();
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                // Scheduled Reports
                if (_scheduled.isNotEmpty) ...[
                  _sectionHeader('Scheduled Reports', Icons.schedule),
                  const SizedBox(height: 12),
                  ..._scheduled.map((s) => _ScheduledTile(
                    report: s,
                    onDelete: () async {
                      await _pdfService.removeScheduledReport(s['id'] as String);
                      _loadData();
                    },
                  )),
                  const SizedBox(height: 20),
                ],

                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showCategoryGrid(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.cardDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(
              color: AppTheme.textMuted, borderRadius: BorderRadius.circular(2),
            )),
            const SizedBox(height: 16),
            const Text('Select Report Type', style: TextStyle(
              color: AppTheme.textPrimary, fontSize: 18, fontWeight: FontWeight.bold,
            )),
            const SizedBox(height: 20),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 0.9,
              ),
              itemCount: _categories.length,
              itemBuilder: (_, i) {
                final cat = _categories[i];
                return GestureDetector(
                  onTap: () { Navigator.pop(ctx); _generateCategory(cat); },
                  child: Container(
                    decoration: BoxDecoration(
                      color: cat.color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: cat.color.withValues(alpha: 0.2)),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(cat.icon, color: cat.color, size: 28),
                        const SizedBox(height: 8),
                        Text(cat.title, style: const TextStyle(
                          color: AppTheme.textPrimary, fontSize: 11, fontWeight: FontWeight.w500,
                        ), textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryGrid() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('Report Categories', Icons.dashboard),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 0.85,
          ),
          itemCount: _categories.length,
          itemBuilder: (_, i) {
            final cat = _categories[i];
            return GestureDetector(
              onTap: () => _generateCategory(cat),
              child: Animate(
                effects: [FadeEffect(duration: (300 + i * 50).ms), SlideEffect(begin: const Offset(0, 0.2))],
                child: Container(
                  decoration: BoxDecoration(
                    color: cat.color.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: cat.color.withValues(alpha: 0.15)),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 40, height: 40,
                        decoration: BoxDecoration(
                          color: cat.color.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(cat.icon, color: cat.color, size: 20),
                      ),
                      const SizedBox(height: 8),
                      Text(cat.title, style: const TextStyle(
                        color: AppTheme.textPrimary, fontSize: 10, fontWeight: FontWeight.w500,
                      ), textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _sectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: AppTheme.electricBlue, size: 18),
        const SizedBox(width: 8),
        Text(title, style: const TextStyle(
          color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold,
        )),
      ],
    );
  }

  void _showScheduleDialog(BuildContext context) {
    String selectedFreq = 'Monthly';
    String selectedReport = 'monthly';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.cardDark,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Schedule Report', style: TextStyle(color: AppTheme.textPrimary)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: selectedReport,
                dropdownColor: AppTheme.cardDark,
                style: const TextStyle(color: AppTheme.textPrimary),
                decoration: const InputDecoration(
                  labelText: 'Report Type',
                  labelStyle: TextStyle(color: AppTheme.textSecondary),
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppTheme.textMuted)),
                ),
                items: _categories.take(8).map((c) => DropdownMenuItem(value: c.id, child: Text(c.title))).toList(),
                onChanged: (v) { if (v != null) setDialogState(() => selectedReport = v); },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: selectedFreq,
                dropdownColor: AppTheme.cardDark,
                style: const TextStyle(color: AppTheme.textPrimary),
                decoration: const InputDecoration(
                  labelText: 'Frequency',
                  labelStyle: TextStyle(color: AppTheme.textSecondary),
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppTheme.textMuted)),
                ),
                items: ['Daily', 'Weekly', 'Monthly', 'Quarterly'].map((f) => DropdownMenuItem(value: f, child: Text(f))).toList(),
                onChanged: (v) { if (v != null) setDialogState(() => selectedFreq = v); },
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
                _pdfService.saveScheduledReport({
                  'reportType': selectedReport,
                  'frequency': selectedFreq,
                  'createdAt': DateTime.now().toIso8601String(),
                });
                _loadData();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Report scheduled!'), backgroundColor: AppTheme.mintGreen),
                );
              },
              child: const Text('Schedule'),
            ),
          ],
        ),
      ),
    );
  }

  void _showTemplates(BuildContext context) async {
    final templates = await _pdfService.getTemplates();
    if (!mounted) return;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Report Templates', style: TextStyle(color: AppTheme.textPrimary)),
        content: SizedBox(
          width: double.maxFinite,
          child: templates.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('No saved templates. Create a custom report and save it as a template.',
                    style: TextStyle(color: AppTheme.textSecondary), textAlign: TextAlign.center),
                )
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: templates.length,
                  itemBuilder: (_, i) {
                    final t = templates[i];
                    return ListTile(
                      title: Text(t.name, style: const TextStyle(color: AppTheme.textPrimary)),
                      subtitle: Text('${t.sections.length} sections', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline, color: AppTheme.red),
                        onPressed: () async {
                          await _pdfService.deleteTemplate(t.id);
                          Navigator.pop(ctx);
                          _showTemplates(context);
                        },
                      ),
                      onTap: () {
                        Navigator.pop(ctx);
                        _generate(() => _pdfService.customReport(t.name, t.sections));
                      },
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close', style: TextStyle(color: AppTheme.textSecondary)),
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _QuickAction({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: GlassCard(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          child: Column(
            children: [
              Icon(icon, color: AppTheme.electricBlue, size: 24),
              const SizedBox(height: 6),
              Text(label, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 12, fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentTile extends StatelessWidget {
  final String filename;
  final String date;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  const _RecentTile({required this.filename, required this.date, required this.onTap, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final dt = DateTime.tryParse(date);
    final dateStr = dt != null ? DateFormat('MMM d, HH:mm').format(dt) : 'recent';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            const Icon(Icons.picture_as_pdf, color: AppTheme.red, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(filename, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13, fontWeight: FontWeight.w500),
                    overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text(dateStr, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.share, color: AppTheme.textSecondary, size: 18),
              onPressed: onTap,
            ),
            IconButton(
              icon: const Icon(Icons.close, color: AppTheme.textMuted, size: 16),
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }
}

class _FavoriteTile extends StatelessWidget {
  final String title;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  const _FavoriteTile({required this.title, required this.onTap, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 140,
      child: GlassCard(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Icon(Icons.bookmark, color: AppTheme.electricBlue, size: 18),
                GestureDetector(
                  onTap: onDelete,
                  child: const Icon(Icons.close, color: AppTheme.textMuted, size: 14),
                ),
              ],
            ),
            const Spacer(),
            Text(title, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 12, fontWeight: FontWeight.w500),
              maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: onTap,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.electricBlue.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text('Generate', style: TextStyle(color: AppTheme.electricBlue, fontSize: 10)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScheduledTile extends StatelessWidget {
  final Map<String, dynamic> report;
  final VoidCallback onDelete;
  const _ScheduledTile({required this.report, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final type = report['reportType'] as String? ?? 'monthly';
    final cat = _categories.firstWhere((c) => c.id == type, orElse: () => _categories[0]);
    final freq = report['frequency'] as String? ?? 'Monthly';

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Icon(cat.icon, color: cat.color, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(cat.title, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13, fontWeight: FontWeight.w500)),
                  Text('Every $freq', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: AppTheme.red, size: 18),
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }
}
