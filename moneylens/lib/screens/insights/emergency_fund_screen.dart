import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../models/emergency_fund.dart';
import '../../services/api_service.dart';
import '../../services/pdf_service.dart';
import '../../providers/family_provider.dart';
import '../../widgets/glass_card.dart';
import '../family/family_management_screen.dart';

class EmergencyFundScreen extends StatefulWidget {
  const EmergencyFundScreen({super.key});

  @override
  State<EmergencyFundScreen> createState() => _EmergencyFundScreenState();
}

class _EmergencyFundScreenState extends State<EmergencyFundScreen> {
  EmergencyFund? _fund;
  bool _isLoading = false;
  final _targetCtl = TextEditingController();
  final _monthlyCtl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadFund();
  }

  Future<void> _loadFund() async {
    setState(() => _isLoading = true);
    try {
      final api = ApiService();
      final res = await api.get('/emergency-fund');
      if (res['fund'] != null) {
        _fund = EmergencyFund.fromJson(res['fund']);
      }
    } catch (_) {}
    setState(() => _isLoading = false);
  }

  Future<void> _saveFund() async {
    final target = double.tryParse(_targetCtl.text) ?? _fund?.targetAmount ?? 0;
    final monthly = double.tryParse(_monthlyCtl.text) ?? _fund?.monthlyContribution ?? 0;
    try {
      final api = ApiService();
      final res = await api.post('/emergency-fund', {
        'target_amount': target,
        'monthly_contribution': monthly,
      });
      _fund = EmergencyFund.fromJson(res['fund']);
      setState(() {});
    } catch (_) {}
  }

  Future<void> _addContribution() async {
    final amountCtl = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardDark,
        title: const Text('Add to Fund', style: TextStyle(color: AppTheme.textPrimary)),
        content: TextField(
          controller: amountCtl,
          keyboardType: TextInputType.number,
          style: const TextStyle(color: AppTheme.textPrimary),
          decoration: const InputDecoration(labelText: 'Amount', prefixText: '₹ ', labelStyle: TextStyle(color: AppTheme.textSecondary)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final amount = double.tryParse(amountCtl.text);
              if (amount == null || amount <= 0) return;
              try {
                final api = ApiService();
                final res = await api.post('/emergency-fund/contribute', {'amount': amount});
                _fund = EmergencyFund.fromJson(res['fund']);
                if (ctx.mounted) Navigator.pop(ctx);
                setState(() {});
              } catch (_) {}
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Emergency Fund'),
        actions: [
          if (_fund != null)
            IconButton(
              icon: const Icon(Icons.add_circle_outline, color: AppTheme.electricBlue),
              onPressed: _addContribution,
            ),
          IconButton(
            icon: const Icon(Icons.picture_as_pdf, color: AppTheme.mintGreen),
            tooltip: 'Export PDF',
            onPressed: () async {
              try {
                await PdfService().emergencyFundReport();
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
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _fund == null
              ? _buildSetup()
              : _buildDetail(),
    );
  }

  Widget _buildSetup() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Set Your Emergency Fund Goal',
            style: TextStyle(color: AppTheme.textPrimary, fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'An emergency fund covers 3-6 months of living expenses.',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
          ),
          const SizedBox(height: 32),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Target Amount', style: TextStyle(color: AppTheme.textSecondary, fontSize: 14)),
                const SizedBox(height: 8),
                TextField(
                  controller: _targetCtl,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: AppTheme.textPrimary, fontSize: 18, fontWeight: FontWeight.bold),
                  decoration: const InputDecoration(prefixText: '₹ ', hintText: 'e.g. 50000'),
                ),
                const SizedBox(height: 20),
                const Text('Monthly Contribution', style: TextStyle(color: AppTheme.textSecondary, fontSize: 14)),
                const SizedBox(height: 8),
                TextField(
                  controller: _monthlyCtl,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: AppTheme.textPrimary, fontSize: 18, fontWeight: FontWeight.bold),
                  decoration: const InputDecoration(prefixText: '₹ ', hintText: 'e.g. 5000'),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _saveFund,
                    child: const Text('Create Fund'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetail() {
    final progress = _fund!.progress;
    final remaining = _fund!.targetAmount - _fund!.currentAmount;
    final monthsToGoal = _fund!.monthlyContribution > 0
        ? (remaining / _fund!.monthlyContribution).ceil()
        : 0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GlassCard(
            height: 200,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 120,
                  height: 120,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 10,
                        backgroundColor: AppTheme.cardLight,
                        valueColor: const AlwaysStoppedAnimation(AppTheme.mintGreen),
                      ),
                      Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${(progress * 100).toStringAsFixed(0)}%',
                              style: const TextStyle(color: AppTheme.textPrimary, fontSize: 24, fontWeight: FontWeight.bold),
                            ),
                            const Text('of goal', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _row('Target Amount', '₹${_fund!.targetAmount.toStringAsFixed(0)}', AppTheme.textPrimary),
                const SizedBox(height: 12),
                _row('Current Savings', '₹${_fund!.currentAmount.toStringAsFixed(0)}', AppTheme.mintGreen),
                const SizedBox(height: 12),
                _row('Monthly Contribution', '₹${_fund!.monthlyContribution.toStringAsFixed(0)}', AppTheme.electricBlue),
                const SizedBox(height: 12),
                _row('Remaining', '₹${remaining.toStringAsFixed(0)}', AppTheme.orange),
                if (monthsToGoal > 0) ...[
                  const SizedBox(height: 12),
                  _row('Months to Goal', '$monthsToGoal months', AppTheme.purple),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          Consumer<FamilyProvider>(
            builder: (ctx, fp, _) {
              if (fp.members.isEmpty) return const SizedBox();
              return GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Member Contributions', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 12),
                    ...fp.members.where((m) => m.status == 'active').take(5).map((m) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Container(
                            width: 32, height: 32,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(colors: [AppTheme.electricBlue, AppTheme.purple]),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Center(child: Text(m.name[0].toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold))),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(m.name, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14)),
                          ),
                          Text('₹${m.monthlyIncome.toStringAsFixed(0)}/mo', style: const TextStyle(color: AppTheme.mintGreen, fontSize: 13, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    )),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const FamilyManagementScreen()),
                        ),
                        icon: const Icon(Icons.add, size: 16),
                        label: const Text('Manage Members', style: TextStyle(fontSize: 12)),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.electricBlue,
                          side: const BorderSide(color: AppTheme.electricBlue),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _addContribution,
              icon: const Icon(Icons.add),
              label: const Text('Add Contribution'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 14)),
        Text(value, style: TextStyle(color: color, fontSize: 16, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
