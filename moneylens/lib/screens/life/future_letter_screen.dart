import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../widgets/glass_card.dart';
import '../../providers/life_provider.dart';

class FutureLetterScreen extends StatefulWidget {
  const FutureLetterScreen({super.key});
  @override
  State<FutureLetterScreen> createState() => _FutureLetterScreenState();
}

class _FutureLetterScreenState extends State<FutureLetterScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LifeProvider>().loadFutureLetter();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Letter to Future Me'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => context.read<LifeProvider>().generateFutureLetter(),
          ),
        ],
      ),
      body: Consumer<LifeProvider>(
        builder: (_, lp, __) {
          if (lp.loading) return const Center(child: CircularProgressIndicator());
          final letter = lp.futureLetter;
          if (letter == null) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.mail_outline, size: 64, color: AppTheme.textMuted),
                  const SizedBox(height: 16),
                  Text('No letter yet', style: Theme.of(context).textTheme.bodyLarge),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    onPressed: () => lp.generateFutureLetter(),
                    icon: const Icon(Icons.auto_awesome),
                    label: const Text('Generate Letter'),
                  ),
                ],
              ),
            );
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildLetterHeader(context),
                const SizedBox(height: 16),
                GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Dear Future Me,', style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 12),
                      Text(letter.content, style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.6)),
                      const SizedBox(height: 16),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Text('— Past You', style: Theme.of(context).textTheme.bodyMedium),
                      ),
                    ],
                  ),
                ),
                if (letter.projection != null) ...[
                  const SizedBox(height: 24),
                  Text('5-Year Projection', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  _buildProjectionRow(context, 'Projected Savings', letter.projection!['projectedSavings'], AppTheme.mintGreen),
                  _buildProjectionRow(context, 'Monthly Income', letter.projection!['projectedMonthlyIncome'], AppTheme.electricBlue),
                  _buildProjectionRow(context, 'Net Worth', letter.projection!['projectedNetWorth'], AppTheme.purple),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildLetterHeader(BuildContext context) {
    return GlassCard(
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.pinkAccent.withOpacity(0.15),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.mail_outline, color: Colors.pinkAccent, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('A letter from your past self', style: Theme.of(context).textTheme.bodyMedium),
                Text('Generated just now', style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProjectionRow(BuildContext context, String label, dynamic value, Color color) {
    final formatted = value != null ? '\$${(value as num).toStringAsFixed(0)}' : 'N/A';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GlassCard(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: Theme.of(context).textTheme.titleMedium),
            Text(formatted, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 16)),
          ],
        ),
      ),
    );
  }
}
