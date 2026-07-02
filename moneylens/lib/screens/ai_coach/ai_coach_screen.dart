import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../config/theme.dart';
import '../../providers/ai_coach_provider.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/shimmer_loading.dart';
import '../insights/ai_chat_screen.dart';

class AiCoachScreen extends StatefulWidget {
  const AiCoachScreen({super.key});

  @override
  State<AiCoachScreen> createState() => _AiCoachScreenState();
}

class _AiCoachScreenState extends State<AiCoachScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AiCoachProvider>().refreshAll();
    });
  }

  @override
  Widget build(BuildContext context) {
    final coach = context.watch<AiCoachProvider>();

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.auto_awesome, color: AppTheme.electricBlue, size: 22),
            SizedBox(width: 8),
            Text('AI Financial Coach', style: TextStyle(color: AppTheme.textPrimary, fontSize: 18)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppTheme.textSecondary),
            onPressed: () => coach.refreshAll(),
          ),
        ],
      ),
      body: coach.isLoadingAll
          ? _buildShimmerLoading()
          : RefreshIndicator(
              color: AppTheme.electricBlue,
              backgroundColor: AppTheme.cardDark,
              onRefresh: () => coach.refreshAll(),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHealthScore(coach),
                    const SizedBox(height: 16),
                    _buildMonthlySummary(coach),
                    const SizedBox(height: 16),
                    _buildRiskAlerts(coach),
                    const SizedBox(height: 16),
                    _buildActionCenter(context),
                    const SizedBox(height: 20),
                    _buildInsightsSection(coach),
                    const SizedBox(height: 20),
                    _buildForecastSection(coach),
                    const SizedBox(height: 20),
                    _buildGoalCoach(coach),
                    const SizedBox(height: 20),
                    _buildSpendingCoach(coach),
                    const SizedBox(height: 20),
                    _buildIncomeCoach(coach),
                    const SizedBox(height: 20),
                    _buildFamilyCoach(coach),
                    const SizedBox(height: 20),
                    _buildTripCoach(coach),
                    const SizedBox(height: 20),
                    _buildInvestmentCoach(coach),
                    const SizedBox(height: 20),
                    _buildEmergencyFundCoach(coach),
                    const SizedBox(height: 20),
                    _buildAchievements(coach),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildShimmerLoading() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      children: List.generate(6, (_) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: ShimmerCard(height: 160),
      )),
    );
  }

  Widget _buildHealthScore(AiCoachProvider coach) {
    final dash = coach.dashboard;
    final score = dash?['health_score'] ?? 0;
    final label = dash?['health_label'] ?? '--';
    final breakdown = dash?['health_breakdown'] as Map<String, dynamic>? ?? {};

    Color scoreColor = AppTheme.red;
    if (score >= 85) scoreColor = AppTheme.mintGreen;
    else if (score >= 70) scoreColor = AppTheme.electricBlue;
    else if (score >= 50) scoreColor = AppTheme.orange;

    return GlassCard(
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.favorite, color: AppTheme.red, size: 20),
              const SizedBox(width: 8),
              const Text('Financial Health', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 100,
                height: 100,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 100,
                      height: 100,
                      child: CircularProgressIndicator(
                        value: score / 100,
                        strokeWidth: 8,
                        backgroundColor: AppTheme.cardLight,
                        valueColor: AlwaysStoppedAnimation<Color>(scoreColor),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('$score', style: TextStyle(color: scoreColor, fontSize: 28, fontWeight: FontWeight.bold)),
                        Text('/100', style: TextStyle(color: AppTheme.textMuted, fontSize: 12)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: TextStyle(color: scoreColor, fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    ...breakdown.entries.take(4).map((e) {
                      final data = e.value as Map<String, dynamic>? ?? {};
                      final val = (data['score'] ?? 0).toDouble();
                      final max = (data['max'] ?? 1).toDouble();
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          children: [
                            Expanded(flex: 3, child: Text(_breakdownLabel(e.key), style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11))),
                            Expanded(
                              flex: 2,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(3),
                                child: LinearProgressIndicator(
                                  value: max > 0 ? val / max : 0,
                                  backgroundColor: AppTheme.cardLight,
                                  valueColor: AlwaysStoppedAnimation<Color>(AppTheme.mintGreen),
                                  minHeight: 4,
                                ),
                              ),
                            ),
                            SizedBox(width: 16),
                            Text('${val.toInt()}/${max.toInt()}', style: const TextStyle(color: AppTheme.textMuted, fontSize: 10)),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1);
  }

  String _breakdownLabel(String key) {
    switch (key) {
      case 'savings_rate': return 'Savings Rate';
      case 'income_stability': return 'Income Stability';
      case 'expense_stability': return 'Expense Stability';
      case 'emergency_fund': return 'Emergency Fund';
      case 'goal_progress': return 'Goal Progress';
      case 'investment_activity': return 'Investments';
      case 'debt_ratio': return 'Expense Ratio';
      default: return key;
    }
  }

  Widget _buildMonthlySummary(AiCoachProvider coach) {
    final dash = coach.dashboard;
    final summary = dash?['monthly_summary'] as Map<String, dynamic>? ?? {};
    final income = (summary['income'] ?? 0).toDouble();
    final expenses = (summary['expenses'] ?? 0).toDouble();
    final savings = (summary['savings'] ?? 0).toDouble();
    final goalProgress = (summary['goal_progress'] ?? 0).toDouble();
    final savingsRate = (summary['savings_rate'] ?? 0).toDouble();

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: AppTheme.electricBlue.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
                child: const Icon(Icons.calendar_month, color: AppTheme.electricBlue, size: 16),
              ),
              const SizedBox(width: 10),
              const Text('This Month', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _statItem('Income', '₹${_fmt(income)}', AppTheme.mintGreen, Icons.trending_up),
              const SizedBox(width: 12),
              _statItem('Expenses', '₹${_fmt(expenses)}', AppTheme.orange, Icons.trending_down),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _statItem('Savings', '₹${_fmt(savings)}', AppTheme.electricBlue, Icons.savings),
              const SizedBox(width: 12),
              _statItem('Savings Rate', '${savingsRate.toStringAsFixed(1)}%', savingsRate >= 20 ? AppTheme.mintGreen : AppTheme.orange, Icons.pie_chart),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _statItem('Goal Progress', '${goalProgress.toStringAsFixed(0)}%', AppTheme.purple, Icons.flag),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: AppTheme.cardLight, borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.account_balance, color: AppTheme.mintGreen, size: 16),
                      const SizedBox(width: 6),
                      Text('Net: ₹${_fmt(savings)}', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms, delay: 100.ms).slideY(begin: 0.1);
  }

  Widget _statItem(String label, String value, Color color, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: AppTheme.cardLight, borderRadius: BorderRadius.circular(12)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 14),
                const SizedBox(width: 4),
                Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
              ],
            ),
            const SizedBox(height: 6),
            Text(value, style: TextStyle(color: AppTheme.textPrimary, fontSize: 15, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildRiskAlerts(AiCoachProvider coach) {
    final dash = coach.dashboard;
    final alerts = dash?['risk_alerts'] as List<dynamic>? ?? [];
    if (alerts.isEmpty) return const SizedBox();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: AppTheme.red.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
              child: const Icon(Icons.warning_amber_rounded, color: AppTheme.red, size: 16),
            ),
            const SizedBox(width: 10),
            const Text('Risk Alerts', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
          ],
        ),
        const SizedBox(height: 10),
        ...alerts.take(3).map((alert) {
          final a = alert as Map<String, dynamic>;
          final severity = a['severity'] ?? 'medium';
          final color = severity == 'high' ? AppTheme.red : severity == 'medium' ? AppTheme.orange : AppTheme.electricBlue;
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: color.withOpacity(0.2)),
            ),
            child: Row(
              children: [
                Icon(severity == 'high' ? Icons.error_outline : Icons.info_outline, color: color, size: 18),
                const SizedBox(width: 10),
                Expanded(child: Text(a['message'] ?? '', style: TextStyle(color: AppTheme.textPrimary, fontSize: 13))),
              ],
            ),
          );
        }),
      ],
    ).animate().fadeIn(duration: 400.ms, delay: 200.ms);
  }

  Widget _buildActionCenter(BuildContext context) {
    final actions = [
      {'icon': Icons.trending_up, 'label': 'Why did expenses increase?', 'color': AppTheme.red},
      {'icon': Icons.savings, 'label': 'Where can I save money?', 'color': AppTheme.mintGreen},
      {'icon': Icons.warning, 'label': 'What is my biggest risk?', 'color': AppTheme.orange},
      {'icon': Icons.flag, 'label': 'How to achieve goals faster?', 'color': AppTheme.purple},
      {'icon': Icons.people, 'label': 'How is my family doing?', 'color': AppTheme.electricBlue},
      {'icon': Icons.security, 'label': 'Can I invest more safely?', 'color': AppTheme.mintGreen},
      {'icon': Icons.flight, 'label': 'Can I afford a vacation?', 'color': AppTheme.orange},
      {'icon': Icons.account_balance, 'label': 'How much to save this month?', 'color': AppTheme.purple},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: AppTheme.electricBlue.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
              child: const Icon(Icons.flash_on, color: AppTheme.electricBlue, size: 16),
            ),
            const SizedBox(width: 10),
            const Text('AI Action Center', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: actions.map((a) {
            final color = a['color'] as Color;
            return ActionChip(
              avatar: Icon(a['icon'] as IconData, size: 16, color: color),
              label: Text(a['label'] as String, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 12)),
              backgroundColor: color.withOpacity(0.1),
              side: BorderSide(color: color.withOpacity(0.2)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AiChatScreen())),
            );
          }).toList(),
        ),
      ],
    ).animate().fadeIn(duration: 400.ms, delay: 300.ms);
  }

  Widget _buildInsightsSection(AiCoachProvider coach) {
    final data = coach.insights;
    final insights = data?['insights'] as List<dynamic>? ?? [];
    if (insights.isEmpty) return const SizedBox();

    Map<String, dynamic> _typeConfig(String type) {
      switch (type) {
        case 'spending': return {'icon': Icons.shopping_bag_outlined, 'color': AppTheme.orange, 'gradient': const [Color(0xFFF59E0B), Color(0xFFFB9233)], 'label': 'Spending', 'bg': AppTheme.orange.withOpacity(0.08)};
        case 'income': return {'icon': Icons.trending_up, 'color': AppTheme.mintGreen, 'gradient': const [Color(0xFF34D399), Color(0xFF10B981)], 'label': 'Income', 'bg': AppTheme.mintGreen.withOpacity(0.08)};
        case 'savings': return {'icon': Icons.savings_outlined, 'color': AppTheme.electricBlue, 'gradient': const [Color(0xFF4A90D9), Color(0xFF6366F1)], 'label': 'Savings', 'bg': AppTheme.electricBlue.withOpacity(0.08)};
        case 'emergency_fund': return {'icon': Icons.shield_outlined, 'color': AppTheme.purple, 'gradient': const [Color(0xFF8B5CF6), Color(0xFFA78BFA)], 'label': 'Emergency Fund', 'bg': AppTheme.purple.withOpacity(0.08)};
        case 'goal': return {'icon': Icons.flag_outlined, 'color': const Color(0xFFEC4899), 'gradient': const [Color(0xFFEC4899), Color(0xFFF472B6)], 'label': 'Goal', 'bg': const Color(0xFFEC4899).withOpacity(0.08)};
        case 'investment': return {'icon': Icons.pie_chart_outline, 'color': AppTheme.mintGreen, 'gradient': const [Color(0xFF34D399), Color(0xFF059669)], 'label': 'Investment', 'bg': AppTheme.mintGreen.withOpacity(0.08)};
        case 'family': return {'icon': Icons.people_outline, 'color': AppTheme.electricBlue, 'gradient': const [Color(0xFF4A90D9), Color(0xFF2563EB)], 'label': 'Family', 'bg': AppTheme.electricBlue.withOpacity(0.08)};
        default: return {'icon': Icons.lightbulb_outline, 'color': AppTheme.purple, 'gradient': const [Color(0xFF8B5CF6), Color(0xFF7C3AED)], 'label': 'Insight', 'bg': AppTheme.purple.withOpacity(0.08)};
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF8B5CF6), Color(0xFF6366F1)]),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.auto_awesome, color: Colors.white, size: 14),
            ),
            const SizedBox(width: 10),
            const Text('Smart Insights', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
            const Spacer(),
            Text('${insights.length} updates', style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 152,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: insights.length,
            padding: const EdgeInsets.only(left: 2, right: 2),
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, i) {
              final insight = insights[i] as Map<String, dynamic>;
              final type = insight['type'] ?? 'info';
              final isPositive = insight['is_positive'] == true;
              final cfg = _typeConfig(type);
              final color = cfg['color'] as Color;
              final icon = cfg['icon'] as IconData;
              final label = cfg['label'] as String;
              final gradient = cfg['gradient'] as List<Color>;
              final bg = cfg['bg'] as Color;
              final change = insight['change'];
              final message = insight['message'] as String? ?? '';

              return Container(
                width: 280,
                padding: const EdgeInsets.all(0),
                decoration: BoxDecoration(
                  color: AppTheme.cardDark,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withOpacity(0.04)),
                  boxShadow: [
                    BoxShadow(color: color.withOpacity(0.06), blurRadius: 12, offset: const Offset(0, 4)),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 4,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: gradient),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(colors: gradient),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(icon, color: Colors.white, size: 15),
                              ),
                              const SizedBox(width: 8),
                              Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.3)),
                              const Spacer(),
                              if (change != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: isPositive ? AppTheme.mintGreen.withOpacity(0.12) : AppTheme.red.withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        isPositive ? Icons.arrow_upward : Icons.arrow_downward,
                                        color: isPositive ? AppTheme.mintGreen : AppTheme.red,
                                        size: 11,
                                      ),
                                      const SizedBox(width: 2),
                                      Text(
                                        '${change is num ? (change > 0 ? '+' : '') + change.toStringAsFixed(change == change.roundToDouble() ? 0 : 1) : ''}',
                                        style: TextStyle(
                                          color: isPositive ? AppTheme.mintGreen : AppTheme.red,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            message,
                            style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13, height: 1.4, fontWeight: FontWeight.w400),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    ).animate().fadeIn(duration: 400.ms, delay: 400.ms);
  }

  Widget _buildForecastSection(AiCoachProvider coach) {
    final data = coach.forecast;
    if (data == null) return const SizedBox();

    final predIncome = (data['predicted_income'] ?? 0).toDouble();
    final predExpenses = (data['predicted_expenses'] ?? 0).toDouble();
    final predSavings = (data['predicted_savings'] ?? 0).toDouble();
    final confidence = (data['confidence'] ?? 0).toDouble();
    final netWorth = (data['net_worth'] ?? 0).toDouble();
    final projectedNW = (data['projected_net_worth_1yr'] ?? 0).toDouble();

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: AppTheme.electricBlue.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
                child: const Icon(Icons.show_chart, color: AppTheme.electricBlue, size: 16),
              ),
              const SizedBox(width: 10),
              const Text('Financial Forecast', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: AppTheme.mintGreen.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
                child: Text('${confidence.toInt()}% confidence', style: const TextStyle(color: AppTheme.mintGreen, fontSize: 10, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _forecastItem('Income', '₹${_fmt(predIncome)}', AppTheme.mintGreen),
              const SizedBox(width: 8),
              _forecastItem('Expenses', '₹${_fmt(predExpenses)}', AppTheme.orange),
              const SizedBox(width: 8),
              _forecastItem('Savings', '₹${_fmt(predSavings)}', AppTheme.electricBlue),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: AppTheme.cardLight, borderRadius: BorderRadius.circular(10)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Current Net Worth', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 10)),
                      const SizedBox(height: 4),
                      Text('₹${_fmt(netWorth)}', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: AppTheme.cardLight, borderRadius: BorderRadius.circular(10)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Projected (1Yr)', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 10)),
                      const SizedBox(height: 4),
                      Text('₹${_fmt(projectedNW)}', style: TextStyle(color: AppTheme.mintGreen, fontSize: 14, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms, delay: 500.ms);
  }

  Widget _forecastItem(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: AppTheme.cardLight, borderRadius: BorderRadius.circular(10)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(width: 6, height: 6, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                const SizedBox(width: 4),
                Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 10)),
              ],
            ),
            const SizedBox(height: 4),
            Text(value, style: TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildGoalCoach(AiCoachProvider coach) {
    final data = coach.goals;
    final goals = data?['goals'] as List<dynamic>? ?? [];
    final aiMessages = data?['ai_messages'] as List<dynamic>? ?? [];
    if (goals.isEmpty) return const SizedBox();

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: AppTheme.purple.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
                child: const Icon(Icons.flag, color: AppTheme.purple, size: 16),
              ),
              const SizedBox(width: 10),
              const Text('Goal Predictor', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 12),
          ...goals.take(2).map((g) {
            final goal = g as Map<String, dynamic>;
            final progress = (goal['progress'] ?? 0).toDouble();
            final target = (goal['target_amount'] ?? 0).toDouble();
            final current = (goal['current_amount'] ?? 0).toDouble();
            final remaining = (goal['remaining'] ?? 0).toDouble();
            final pace = goal['current_pace_months'];
            final onTrack = goal['on_track'];
            final suggestions = goal['suggestions'] as List<dynamic>? ?? [];

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppTheme.cardLight, borderRadius: BorderRadius.circular(14)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(goal['emoji'] ?? '🎯', style: const TextStyle(fontSize: 18)),
                      const SizedBox(width: 8),
                      Text(goal['title'] ?? '', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
                      const Spacer(),
                      if (onTrack != null)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: onTrack ? AppTheme.mintGreen.withOpacity(0.15) : AppTheme.red.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(onTrack ? 'On Track' : 'Behind', style: TextStyle(color: onTrack ? AppTheme.mintGreen : AppTheme.red, fontSize: 10, fontWeight: FontWeight.w600)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: progress / 100,
                            backgroundColor: AppTheme.cardDark,
                            valueColor: AlwaysStoppedAnimation<Color>(progress >= 50 ? AppTheme.mintGreen : AppTheme.electricBlue),
                            minHeight: 8,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text('${progress.toStringAsFixed(0)}%', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text('₹${_fmt(current)} / ₹${_fmt(target)}', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
                      if (pace != null) ...[
                        const Spacer(),
                        Text('~$pace months left', style: const TextStyle(color: AppTheme.electricBlue, fontSize: 11)),
                      ],
                    ],
                  ),
                  if (suggestions.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    ...suggestions.take(1).map((s) {
                      final sug = s as Map<String, dynamic>;
                      return Row(
                        children: [
                          Icon(Icons.lightbulb, color: AppTheme.orange, size: 14),
                          const SizedBox(width: 6),
                          Expanded(child: Text(sug['message'] ?? '', style: const TextStyle(color: AppTheme.orange, fontSize: 11))),
                        ],
                      );
                    }),
                  ],
                ],
              ),
            );
          }),
          if (aiMessages.isNotEmpty)
            ...aiMessages.take(1).map((m) {
              final msg = m as Map<String, dynamic>;
              return Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppTheme.purple.withOpacity(0.08), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.purple.withOpacity(0.15))),
                child: Row(
                  children: [
                    const Icon(Icons.auto_awesome, color: AppTheme.purple, size: 16),
                    const SizedBox(width: 8),
                    Expanded(child: Text(msg['ai_message'] ?? '', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 12))),
                  ],
                ),
              );
            }),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms, delay: 600.ms);
  }

  Widget _buildSpendingCoach(AiCoachProvider coach) {
    final insights = coach.insights;
    if (insights == null) return const SizedBox();

    final spendingInsights = (insights['insights'] as List<dynamic>?)
        ?.where((i) => (i as Map<String, dynamic>)['type'] == 'spending')
        .toList() ?? [];

    if (spendingInsights.isEmpty) return const SizedBox();

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: AppTheme.orange.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
                child: const Icon(Icons.shopping_cart_outlined, color: AppTheme.orange, size: 16),
              ),
              const SizedBox(width: 10),
              const Text('Spending Coach', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 12),
          ...spendingInsights.take(4).map((i) {
            final insight = i as Map<String, dynamic>;
            final change = (insight['change'] ?? 0).toDouble();
            final isPositive = change < 0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Container(
                    width: 32, height: 32,
                    decoration: BoxDecoration(
                      color: (isPositive ? AppTheme.mintGreen : AppTheme.red).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(isPositive ? Icons.arrow_downward : Icons.arrow_upward, color: isPositive ? AppTheme.mintGreen : AppTheme.red, size: 16),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(insight['message'] ?? '', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 12))),
                ],
              ),
            );
          }),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms, delay: 700.ms);
  }

  Widget _buildIncomeCoach(AiCoachProvider coach) {
    final data = coach.insights;
    if (data == null) return const SizedBox();

    final incomeInsights = (data['insights'] as List<dynamic>?)
        ?.where((i) => (i as Map<String, dynamic>)['type'] == 'income')
        .toList() ?? [];

    if (incomeInsights.isEmpty) {
      final dash = coach.dashboard;
      final summary = dash?['monthly_summary'] as Map<String, dynamic>? ?? {};
      final income = (summary['income'] ?? 0).toDouble();
      if (income <= 0) return const SizedBox();

      return GlassCard(
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: AppTheme.mintGreen.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.account_balance_wallet, color: AppTheme.mintGreen, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Income Coach', style: TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text('Monthly income ₹${_fmt(income)}. Track more to get AI insights.', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      ).animate().fadeIn(duration: 400.ms);
    }

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: AppTheme.mintGreen.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
                child: const Icon(Icons.account_balance_wallet, color: AppTheme.mintGreen, size: 16),
              ),
              const SizedBox(width: 10),
              const Text('Income Coach', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 12),
          ...incomeInsights.take(3).map((i) {
            final insight = i as Map<String, dynamic>;
            final isPositive = insight['is_positive'] == true;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Icon(isPositive ? Icons.check_circle : Icons.info, color: isPositive ? AppTheme.mintGreen : AppTheme.electricBlue, size: 18),
                  const SizedBox(width: 8),
                  Expanded(child: Text(insight['message'] ?? '', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 12))),
                ],
              ),
            );
          }),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms, delay: 800.ms);
  }

  Widget _buildFamilyCoach(AiCoachProvider coach) {
    final data = coach.family;
    if (data == null) return const SizedBox();
    final members = data['members'] as List<dynamic>? ?? [];
    if (members.isEmpty) return const SizedBox();

    final totalIncome = (data['total_income'] ?? 0).toDouble();
    final totalExpenses = (data['total_expenses'] ?? 0).toDouble();
    final totalSavings = (data['total_savings'] ?? 0).toDouble();
    final highlights = data['highlights'] as List<dynamic>? ?? [];

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: AppTheme.electricBlue.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
                child: const Icon(Icons.people, color: AppTheme.electricBlue, size: 16),
              ),
              const SizedBox(width: 10),
              const Text('Family Coach', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _familyStat('Income', '₹${_fmt(totalIncome)}', AppTheme.mintGreen),
              const SizedBox(width: 8),
              _familyStat('Expenses', '₹${_fmt(totalExpenses)}', AppTheme.orange),
              const SizedBox(width: 8),
              _familyStat('Savings', '₹${_fmt(totalSavings)}', AppTheme.electricBlue),
            ],
          ),
          if (highlights.isNotEmpty) ...[
            const SizedBox(height: 12),
            ...highlights.take(2).map((h) {
              final hl = h as Map<String, dynamic>;
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    Icon(Icons.person, color: AppTheme.electricBlue, size: 16),
                    const SizedBox(width: 8),
                    Expanded(child: Text(hl['message'] ?? '', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 12))),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    ).animate().fadeIn(duration: 400.ms, delay: 900.ms);
  }

  Widget _familyStat(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: AppTheme.cardLight, borderRadius: BorderRadius.circular(10)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(value, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildTripCoach(AiCoachProvider coach) {
    final data = coach.trips;
    if (data == null) return const SizedBox();
    final trips = data['trips'] as List<dynamic>? ?? [];
    if (trips.isEmpty) return const SizedBox();

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: AppTheme.orange.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
                child: const Icon(Icons.flight, color: AppTheme.orange, size: 16),
              ),
              const SizedBox(width: 10),
              const Text('Trip Coach', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 12),
          ...trips.take(2).map((t) {
            final trip = t as Map<String, dynamic>;
            final spent = (trip['total_spent'] ?? 0).toDouble();
            final budget = (trip['budget'] ?? 0).toDouble();
            final overBudget = (trip['over_budget'] ?? 0).toDouble();
            final cats = trip['categories'] as List<dynamic>? ?? [];

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppTheme.cardLight, borderRadius: BorderRadius.circular(12)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.flight_takeoff, color: AppTheme.orange, size: 14),
                      const SizedBox(width: 6),
                      Text(trip['name'] ?? '', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13, fontWeight: FontWeight.w600)),
                      const Spacer(),
                      if (overBudget > 0)
                        Text('Over by ₹${_fmt(overBudget)}', style: const TextStyle(color: AppTheme.red, fontSize: 11))
                      else
                        Text('Under budget', style: const TextStyle(color: AppTheme.mintGreen, fontSize: 11)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text('Spent: ₹${_fmt(spent)}', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
                      if (budget > 0) ...[
                        const SizedBox(width: 12),
                        Text('Budget: ₹${_fmt(budget)}', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
                      ],
                    ],
                  ),
                  if (cats.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: cats.take(3).map((c) {
                        final cat = c as Map<String, dynamic>;
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(color: AppTheme.cardDark, borderRadius: BorderRadius.circular(6)),
                          child: Text('${cat['name']}: ${cat['percentage']}%', style: const TextStyle(color: AppTheme.textMuted, fontSize: 9)),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            );
          }),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms, delay: 1000.ms);
  }

  Widget _buildInvestmentCoach(AiCoachProvider coach) {
    final data = coach.investments;
    if (data == null) return const SizedBox();
    final total = (data['total_invested'] ?? 0).toDouble();
    if (total <= 0) return const SizedBox();

    final returns = (data['total_returns'] ?? 0).toDouble();
    final growth = (data['growth_rate'] ?? 0).toDouble();
    final types = data['type_distribution'] as List<dynamic>? ?? [];
    final riskLevel = data['risk_level'] ?? 'moderate';
    final advice = data['advice'] as List<dynamic>? ?? [];

    Color riskColor = AppTheme.mintGreen;
    if (riskLevel == 'concentrated') riskColor = AppTheme.red;
    else if (riskLevel == 'moderate') riskColor = AppTheme.orange;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: AppTheme.mintGreen.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
                child: const Icon(Icons.trending_up, color: AppTheme.mintGreen, size: 16),
              ),
              const SizedBox(width: 10),
              const Text('Investment Coach', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _familyStat('Total', '₹${_fmt(total)}', AppTheme.mintGreen),
              const SizedBox(width: 8),
              _familyStat('Returns', '₹${_fmt(returns)}', AppTheme.electricBlue),
              const SizedBox(width: 8),
              _familyStat('Growth', '${growth.toStringAsFixed(1)}%', AppTheme.purple),
            ],
          ),
          if (types.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              children: types.take(4).map((t) {
                final type = t as Map<String, dynamic>;
                final pct = (type['percentage'] ?? 0).toDouble();
                return Expanded(
                  child: Container(
                    margin: const EdgeInsets.only(right: 4),
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(color: AppTheme.cardLight, borderRadius: BorderRadius.circular(8)),
                    child: Column(
                      children: [
                        Text('${pct.toStringAsFixed(0)}%', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 12, fontWeight: FontWeight.bold)),
                        Text(type['type'] ?? '', style: const TextStyle(color: AppTheme.textMuted, fontSize: 8), textAlign: TextAlign.center),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
          if (advice.isNotEmpty) ...[
            const SizedBox(height: 10),
            ...advice.take(2).map((a) {
              final ad = a as Map<String, dynamic>;
              return Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Icon(Icons.lightbulb, color: AppTheme.orange, size: 14),
                    const SizedBox(width: 6),
                    Expanded(child: Text(ad['message'] ?? '', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 11))),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    ).animate().fadeIn(duration: 400.ms, delay: 1100.ms);
  }

  Widget _buildEmergencyFundCoach(AiCoachProvider coach) {
    final data = coach.emergencyFund;
    if (data == null) return const SizedBox();

    final exists = data['exists'] == true;
    if (!exists) {
      return GlassCard(
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: AppTheme.red.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.shield_outlined, color: AppTheme.red, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Emergency Fund', style: TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  const Text('No emergency fund yet. Start building one!', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      ).animate().fadeIn(duration: 400.ms);
    }

    final current = (data['current_amount'] ?? 0).toDouble();
    final target = (data['target_amount'] ?? 0).toDouble();
    final monthsCovered = (data['months_covered'] ?? 0).toDouble();
    final progress = (data['progress'] ?? 0).toDouble();
    final status = data['status_label'] ?? '';
    final recommendations = data['recommendations'] as List<dynamic>? ?? [];
    final aiMessage = data['ai_message'] ?? '';

    Color statusColor = AppTheme.red;
    if (monthsCovered >= 6) statusColor = AppTheme.mintGreen;
    else if (monthsCovered >= 3) statusColor = AppTheme.electricBlue;
    else if (monthsCovered >= 1) statusColor = AppTheme.orange;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: statusColor.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
                child: const Icon(Icons.shield, color: AppTheme.mintGreen, size: 16),
              ),
              const SizedBox(width: 10),
              const Text('Emergency Fund', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: statusColor.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
                child: Text('${monthsCovered.toStringAsFixed(1)}mo', style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progress / 100,
                    backgroundColor: AppTheme.cardLight,
                    valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                    minHeight: 10,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text('${progress.toStringAsFixed(0)}%', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text('₹${_fmt(current)} / ₹${_fmt(target)}', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
              const Spacer(),
              Text(status, style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.w600)),
            ],
          ),
          if (recommendations.isNotEmpty) ...[
            const SizedBox(height: 10),
            ...recommendations.take(2).map((r) {
              final rec = r as Map<String, dynamic>;
              return Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Icon(Icons.lightbulb, color: AppTheme.orange, size: 14),
                    const SizedBox(width: 6),
                    Expanded(child: Text(rec['message'] ?? '', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 11))),
                  ],
                ),
              );
            }),
          ],
          if (aiMessage.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: AppTheme.mintGreen.withOpacity(0.06), borderRadius: BorderRadius.circular(10), border: Border.all(color: AppTheme.mintGreen.withOpacity(0.1))),
              child: Row(
                children: [
                  const Icon(Icons.auto_awesome, color: AppTheme.mintGreen, size: 14),
                  const SizedBox(width: 6),
                  Expanded(child: Text(aiMessage, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 11))),
                ],
              ),
            ),
          ],
        ],
      ),
    ).animate().fadeIn(duration: 400.ms, delay: 1200.ms);
  }

  Widget _buildAchievements(AiCoachProvider coach) {
    final dash = coach.dashboard;
    final achievements = dash?['achievements'] as List<dynamic>? ?? [];
    if (achievements.isEmpty) return const SizedBox();

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: AppTheme.orange.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
                child: const Icon(Icons.emoji_events, color: AppTheme.orange, size: 16),
              ),
              const SizedBox(width: 10),
              const Text('Achievements', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 12),
          ...achievements.map((a) {
            final ach = a as Map<String, dynamic>;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Text(ach['icon'] ?? '🏆', style: const TextStyle(fontSize: 20)),
                  const SizedBox(width: 10),
                  Expanded(child: Text(ach['message'] ?? '', style: const TextStyle(color: AppTheme.textPrimary, fontSize: 12))),
                ],
              ),
            );
          }),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms, delay: 1300.ms);
  }

  String _fmt(double n) {
    if (n >= 10000000) return '${(n / 10000000).toStringAsFixed(1)}Cr';
    if (n >= 100000) return '${(n / 100000).toStringAsFixed(1)}L';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
    return n.toStringAsFixed(0);
  }
}
