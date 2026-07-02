import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../models/trip.dart';
import '../../providers/trip_provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/trip_service.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/circular_progress.dart';

class TripDetailScreen extends StatefulWidget {
  final String tripId;
  const TripDetailScreen({super.key, required this.tripId});

  @override
  State<TripDetailScreen> createState() => _TripDetailScreenState();
}

class _TripDetailScreenState extends State<TripDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  Trip? _trip;
  final _memberNameCtrl = TextEditingController();
  final _memberEmailCtrl = TextEditingController();
  final _memberPhoneCtrl = TextEditingController();
  final _memberContribCtrl = TextEditingController();
  final _expTitleCtrl = TextEditingController();
  final _expPlaceCtrl = TextEditingController();
  final _expAmountCtrl = TextEditingController();
  final _expNotesCtrl = TextEditingController();
  String? _selectedMemberId;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadData();
  }

  void _loadData() {
    final provider = context.read<TripProvider>();
    provider.loadMembers(widget.tripId);
    provider.loadExpenses(widget.tripId);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _memberNameCtrl.dispose();
    _memberEmailCtrl.dispose();
    _memberPhoneCtrl.dispose();
    _memberContribCtrl.dispose();
    _expTitleCtrl.dispose();
    _expPlaceCtrl.dispose();
    _expAmountCtrl.dispose();
    _expNotesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TripProvider>();
    if (provider.trips.isEmpty) {
      return const Scaffold(
        backgroundColor: AppTheme.background,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final allTrips = provider.trips;
    _trip = allTrips.where((t) => t.id == widget.tripId).firstOrNull;

    if (_trip == null) {
      return Scaffold(
        backgroundColor: AppTheme.background,
        appBar: AppBar(title: const Text('Trip')),
        body: const Center(child: Text('Trip not found', style: TextStyle(color: AppTheme.textSecondary))),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text(_trip!.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline, color: AppTheme.red),
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  backgroundColor: AppTheme.cardDark,
                  title: const Text('Delete Trip', style: TextStyle(color: AppTheme.textPrimary)),
                  content: const Text('All trip data will be deleted.', style: TextStyle(color: AppTheme.textSecondary)),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Delete', style: TextStyle(color: AppTheme.red)),
                    ),
                  ],
                ),
              );
              if (confirm == true && mounted) {
                await provider.deleteTrip(widget.tripId);
                if (mounted) Navigator.pop(context);
              }
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.electricBlue,
          labelColor: AppTheme.electricBlue,
          unselectedLabelColor: AppTheme.textMuted,
          tabs: const [
            Tab(icon: Icon(Icons.dashboard), text: 'Dashboard'),
            Tab(icon: Icon(Icons.people), text: 'Members'),
            Tab(icon: Icon(Icons.receipt), text: 'Expenses'),
            Tab(icon: Icon(Icons.balance), text: 'Settle'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildDashboard(provider),
          _buildMembers(provider),
          _buildExpenses(provider),
          _buildSettlements(provider),
        ],
      ),
    );
  }

  Widget _buildDashboard(TripProvider provider) {
    final budget = _trip!.budget;
    final totalExpenses = provider.totalExpenses;
    final totalContributions = provider.totalContributions;
    final remaining = budget - totalExpenses;
    final spentPercent = budget > 0 ? (totalExpenses / budget) * 100 : 0.0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GlassCard(
            child: Column(
              children: [
                CircularProgress(
                  progress: (spentPercent / 100).clamp(0.0, 1.0),
                  size: 120,
                  strokeWidth: 10,
                  centerText: '${spentPercent.toStringAsFixed(0)}%',
                  color: spentPercent > 80 ? AppTheme.red : spentPercent > 50 ? AppTheme.orange : AppTheme.mintGreen,
                ),
                const SizedBox(height: 16),
                Text(
                  _trip!.destination ?? 'No destination set',
                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 14),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    _buildStat('Budget', '₹${budget.toStringAsFixed(0)}', AppTheme.electricBlue),
                    _buildStat('Spent', '₹${totalExpenses.toStringAsFixed(0)}', AppTheme.orange),
                    _buildStat('Left', '₹${remaining.toStringAsFixed(0)}', remaining >= 0 ? AppTheme.mintGreen : AppTheme.red),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Contributions', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _buildStat('Members', '${provider.members.length}', AppTheme.purple),
                    _buildStat('Collected', '₹${totalContributions.toStringAsFixed(0)}', AppTheme.mintGreen),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStat(String label, String value, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(value, style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildMembers(TripProvider provider) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          GlassCard(
            child: Column(
              children: [
                TextField(
                  controller: _memberNameCtrl,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(
                    labelText: 'Member Name',
                    hintText: 'e.g. Sahil, Arfa, Ahmed',
                    hintStyle: TextStyle(color: AppTheme.textMuted),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _memberEmailCtrl,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(
                    labelText: 'Email (optional)',
                    hintStyle: TextStyle(color: AppTheme.textMuted),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _memberPhoneCtrl,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(
                    labelText: 'Phone (optional)',
                    hintStyle: TextStyle(color: AppTheme.textMuted),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _memberContribCtrl,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(
                    labelText: 'Contribution (₹)',
                    prefixText: '₹ ',
                    hintText: '0',
                    hintStyle: TextStyle(color: AppTheme.textMuted),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      final name = _memberNameCtrl.text.trim();
                      if (name.isEmpty) return;
                      await provider.addMember(widget.tripId, TripMember(
                        tripId: widget.tripId,
                        name: name,
                        email: _memberEmailCtrl.text.trim(),
                        phone: _memberPhoneCtrl.text.trim(),
                        contribution: double.tryParse(_memberContribCtrl.text.trim()) ?? 0,
                      ));
                      _memberNameCtrl.clear();
                      _memberEmailCtrl.clear();
                      _memberPhoneCtrl.clear();
                      _memberContribCtrl.clear();
                    },
                    child: const Text('Add Member'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (provider.members.isEmpty)
            const Text('No members added yet', style: TextStyle(color: AppTheme.textMuted))
          else
            ...provider.members.map((m) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.cardDark,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(
                      color: AppTheme.electricBlue.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(child: Text(m.name[0].toUpperCase(), style: const TextStyle(color: AppTheme.electricBlue, fontWeight: FontWeight.bold))),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(m.name, style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w500)),
                        if (m.contribution > 0)
                          Text('₹${m.contribution.toStringAsFixed(0)}', style: const TextStyle(color: AppTheme.mintGreen, fontSize: 13)),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: AppTheme.textMuted, size: 18),
                    onPressed: () => provider.deleteMember(m.id!),
                  ),
                ],
              ),
            )),
        ],
      ),
    );
  }

  Widget _buildExpenses(TripProvider provider) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          GlassCard(
            child: Column(
              children: [
                TextField(
                  controller: _expTitleCtrl,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(
                    labelText: 'Expense Title',
                    hintText: 'e.g. Dinner, Hotel, Taxi',
                    hintStyle: TextStyle(color: AppTheme.textMuted),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _expPlaceCtrl,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(
                    labelText: 'Place / Location',
                    hintText: 'e.g. Restaurant, Hotel Name',
                    hintStyle: TextStyle(color: AppTheme.textMuted),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _expAmountCtrl,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(
                    labelText: 'Amount (₹)',
                    prefixText: '₹ ',
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: _selectedMemberId,
                  dropdownColor: AppTheme.cardDark,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(
                    labelText: 'Paid By',
                  ),
                  items: provider.members.map((m) => DropdownMenuItem(
                    value: m.id,
                    child: Text(m.name),
                  )).toList(),
                  onChanged: (v) => setState(() => _selectedMemberId = v),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _expNotesCtrl,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional)',
                    hintStyle: TextStyle(color: AppTheme.textMuted),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      final title = _expTitleCtrl.text.trim();
                      final amount = double.tryParse(_expAmountCtrl.text.trim());
                      if (title.isEmpty || amount == null || _selectedMemberId == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Title, amount, and payer required')),
                        );
                        return;
                      }
                      try {
                        await provider.addExpense(widget.tripId, TripExpense(
                          tripId: widget.tripId,
                          paidByMemberId: _selectedMemberId,
                          title: title,
                          place: _expPlaceCtrl.text.trim(),
                          amount: amount,
                          notes: _expNotesCtrl.text.trim(),
                          userEmail: context.read<AuthProvider>().user?.email,
                        ));
                        _expTitleCtrl.clear();
                        _expPlaceCtrl.clear();
                        _expAmountCtrl.clear();
                        _expNotesCtrl.clear();
                        setState(() => _selectedMemberId = null);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Expense added')),
                          );
                        }
                      } catch (e) {
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Failed to save expense: $e')),
                          );
                        }
                      }
                    },
                    child: const Text('Add Expense'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (provider.expenses.isEmpty)
            const Text('No expenses recorded', style: TextStyle(color: AppTheme.textMuted))
          else
            ...provider.expenses.map((e) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.cardDark,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(
                      color: AppTheme.orange.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Center(child: Text('💳', style: TextStyle(fontSize: 18))),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(e.title, style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w500)),
                        Text(
                          '${e.paidByName ?? 'Unknown'} • ${e.place ?? ''}',
                          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                        ),
                        if (e.createdAt != null)
                          Text(
                            '${e.createdAt!.hour}:${e.createdAt!.minute.toString().padLeft(2, '0')} ${e.createdAt!.day}/${e.createdAt!.month}',
                            style: const TextStyle(color: AppTheme.textMuted, fontSize: 11),
                          ),
                      ],
                    ),
                  ),
                  Text(
                    '₹${e.amount.toStringAsFixed(0)}',
                    style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            )),
        ],
      ),
    );
  }

  Widget _buildSettlements(TripProvider provider) {
    final tripService = TripService();
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: FutureBuilder<Map<String, dynamic>>(
        future: provider.trips.isNotEmpty
            ? tripService.getSettlements(widget.tripId)
            : null,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final data = snapshot.data;
          if (data == null) {
            return const Center(child: Text('No data', style: TextStyle(color: AppTheme.textSecondary)));
          }

          final settlements = data['settlements'] as List? ?? [];
          final summary = data['summary'] as Map<String, dynamic>? ?? {};
          final balances = data['balances'] as List? ?? [];

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GlassCard(
                child: Column(
                  children: [
                    const Text('Settlement Summary', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        _buildStat('Total Paid', '₹${(summary['total_paid'] ?? 0).toStringAsFixed(0)}', AppTheme.orange),
                        _buildStat('Per Head', '₹${(summary['per_head'] ?? 0).toStringAsFixed(0)}', AppTheme.electricBlue),
                        _buildStat('Members', '${summary['member_count'] ?? 0}', AppTheme.purple),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (balances.isNotEmpty) ...[
                const Text('Balance Sheet', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                ...balances.map((b) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.cardDark,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(b['name'] ?? '', style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w500)),
                            Text('Paid: ₹${(b['paid'] ?? 0).toStringAsFixed(0)}', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                          ],
                        ),
                      ),
                      Text(
                        '₹${(b['balance'] ?? 0).toStringAsFixed(0)}',
                        style: TextStyle(
                          color: (b['balance'] ?? 0) >= 0 ? AppTheme.mintGreen : AppTheme.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                )),
              ],
              const SizedBox(height: 16),
              if (settlements.isNotEmpty) ...[
                const Text('Settlements', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                ...settlements.map((s) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.cardDark,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.mintGreen.withOpacity(0.2)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.swap_horiz, color: AppTheme.mintGreen),
                      const SizedBox(width: 12),
                      Expanded(
                        child: RichText(
                          text: TextSpan(
                            style: const TextStyle(fontSize: 14),
                            children: [
                              TextSpan(text: s['from'], style: const TextStyle(color: AppTheme.red, fontWeight: FontWeight.w600)),
                              const TextSpan(text: ' owes ', style: TextStyle(color: AppTheme.textSecondary)),
                              TextSpan(text: s['to'], style: const TextStyle(color: AppTheme.mintGreen, fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                      ),
                      Text(
                        '₹${(s['amount'] ?? 0).toStringAsFixed(0)}',
                        style: const TextStyle(color: AppTheme.mintGreen, fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                    ],
                  ),
                )),
                if (settlements.isEmpty)
                  const Text('All settled up! 🎉', style: TextStyle(color: AppTheme.mintGreen, fontSize: 16)),
              ],
            ],
          );
        },
      ),
    );
  }
}