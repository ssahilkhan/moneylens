import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../config/theme.dart';
import '../../config/constants.dart';
import '../../services/pdf_service.dart';
import '../../models/investment.dart';
import '../../providers/investment_provider.dart';
import '../../widgets/glass_card.dart';

class InvestmentsScreen extends StatefulWidget {
  const InvestmentsScreen({super.key});

  @override
  State<InvestmentsScreen> createState() => _InvestmentsScreenState();
}

class _InvestmentsScreenState extends State<InvestmentsScreen> {
  final _nameController = TextEditingController();
  final _amountController = TextEditingController();
  final _returnsController = TextEditingController();
  String _selectedType = 'Stocks';
  bool _showAddForm = false;

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    _returnsController.dispose();
    super.dispose();
  }

  Future<void> _addInvestment() async {
    final name = _nameController.text.trim();
    final amount = double.tryParse(_amountController.text.trim());
    if (name.isEmpty || amount == null || amount <= 0) return;

    final investment = Investment(
      userId: '',
      type: _selectedType,
      name: name,
      amount: amount,
      returns: double.tryParse(_returnsController.text.trim()),
    );

    try {
      await context.read<InvestmentProvider>().addInvestment(investment);
      _nameController.clear();
      _amountController.clear();
      _returnsController.clear();
      setState(() => _showAddForm = false);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<InvestmentProvider>();
    final allocation = provider.allocationByType;
    final total = provider.totalInvested;

    final colors = [
      AppTheme.electricBlue,
      AppTheme.mintGreen,
      AppTheme.purple,
      AppTheme.orange,
      AppTheme.red,
      AppTheme.textMuted,
    ];

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Investments',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.picture_as_pdf, color: AppTheme.mintGreen),
                  tooltip: 'Export PDF',
                  onPressed: () async {
                    try {
                      await PdfService().investmentReport();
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
            const SizedBox(height: 20),
            _buildPortfolioSummary(provider),
            const SizedBox(height: 20),
            if (allocation.isNotEmpty) _buildAllocationChart(allocation, total, colors),
            const SizedBox(height: 20),
            ...provider.investments.map((inv) => _buildInvestmentTile(inv)),
            const SizedBox(height: 16),
            if (_showAddForm) _buildAddForm(),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                onPressed: () => setState(() => _showAddForm = !_showAddForm),
                icon: Icon(_showAddForm ? Icons.close : Icons.add),
                label: Text(_showAddForm ? 'Cancel' : 'Add Investment'),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildPortfolioSummary(InvestmentProvider provider) {
    final profit = provider.totalProfit;
    final profitPercentage = provider.totalInvested > 0
        ? (profit / provider.totalInvested) * 100
        : 0.0;

    return GlassCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Total Portfolio',
                  style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                ),
                const SizedBox(height: 8),
                Text(
                  '₹${provider.totalReturns.toStringAsFixed(0)}',
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      profit >= 0 ? Icons.trending_up : Icons.trending_down,
                      color: profit >= 0 ? AppTheme.mintGreen : AppTheme.red,
                      size: 16,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${profit >= 0 ? '+' : ''}${profitPercentage.toStringAsFixed(1)}%',
                      style: TextStyle(
                        color: profit >= 0 ? AppTheme.mintGreen : AppTheme.red,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            width: 1,
            height: 60,
            color: AppTheme.cardLight,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Text(
                  'Invested',
                  style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                ),
                const SizedBox(height: 8),
                Text(
                  '₹${provider.totalInvested.toStringAsFixed(0)}',
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'P&L: ${profit >= 0 ? '+' : ''}₹${profit.toStringAsFixed(0)}',
                  style: TextStyle(
                    color: profit >= 0 ? AppTheme.mintGreen : AppTheme.red,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAllocationChart(Map<String, double> allocation, double total, List<Color> colors) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Allocation',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 150,
            child: Row(
              children: [
                Expanded(
                  child: PieChart(
                    PieChartData(
                      sections: allocation.entries.toList().asMap().entries.map((e) {
                        return PieChartSectionData(
                          value: e.value.value,
                          color: colors[e.key % colors.length],
                          radius: 50,
                          title: '',
                        );
                      }).toList(),
                      sectionsSpace: 2,
                      centerSpaceRadius: 35,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: allocation.entries.toList().asMap().entries.map((e) {
                    final percentage = total > 0 ? (e.value.value / total) * 100 : 0.0;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: colors[e.key % colors.length],
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${e.value.key} ${percentage.toStringAsFixed(0)}%',
                            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                          ),
                        ],
                      ),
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

  Widget _buildInvestmentTile(Investment investment) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppTheme.cardLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                _getTypeEmoji(investment.type),
                style: const TextStyle(fontSize: 20),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  investment.name,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  investment.type,
                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '₹${investment.amount.toStringAsFixed(0)}',
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (investment.returnsPercentage != null)
                Text(
                  '${investment.returnsPercentage! >= 0 ? '+' : ''}${investment.returnsPercentage!.toStringAsFixed(1)}%',
                  style: TextStyle(
                    color: investment.returnsPercentage! >= 0
                        ? AppTheme.mintGreen
                        : AppTheme.red,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAddForm() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          TextField(
            controller: _nameController,
            style: const TextStyle(color: AppTheme.textPrimary),
            decoration: const InputDecoration(
              labelText: 'Investment Name',
              hintText: 'e.g. HDFC Mutual Fund',
              hintStyle: TextStyle(color: AppTheme.textMuted),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _selectedType,
            dropdownColor: AppTheme.cardDark,
            style: const TextStyle(color: AppTheme.textPrimary),
            decoration: const InputDecoration(labelText: 'Type'),
            items: AppConstants.investmentTypes.map<DropdownMenuItem<String>>((t) {
              return DropdownMenuItem<String>(
                value: t['name'] as String,
                child: Text('${t['icon']} ${t['name']}'),
              );
            }).toList(),
            onChanged: (v) => setState(() => _selectedType = v ?? 'Stocks'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amountController,
            keyboardType: TextInputType.number,
            style: const TextStyle(color: AppTheme.textPrimary),
            decoration: const InputDecoration(
              labelText: 'Amount (₹)',
              prefixText: '₹ ',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _returnsController,
            keyboardType: TextInputType.number,
            style: const TextStyle(color: AppTheme.textPrimary),
            decoration: const InputDecoration(
              labelText: 'Current Value (₹) - optional',
              prefixText: '₹ ',
              hintText: 'Leave blank if unsure',
              hintStyle: TextStyle(color: AppTheme.textMuted),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _addInvestment,
              child: const Text('Save Investment'),
            ),
          ),
        ],
      ),
    );
  }

  String _getTypeEmoji(String type) {
    for (final t in AppConstants.investmentTypes) {
      if (t['name'] == type) return t['icon'] as String;
    }
    return '📦';
  }
}
