import '../models/family_member.dart';

class FamilyAnalyticsEngine {
  static Map<String, dynamic> compute({
    required List<FamilyMember> members,
    required List<dynamic> expenses,
  }) {
    final memberNames = members.map((m) => m.name.toLowerCase()).toSet();
    final memberNameToId = {for (var m in members) m.name.toLowerCase(): m.id};

    Map<String, double> individualSpending = {};
    Map<String, double> groupSpending = {};
    Map<String, Map<String, Map<String, double>>> monthlyBreakdown = {};
    Map<String, double> topCategories = {};
    double totalFamilySpending = 0;
    List<Map<String, dynamic>> recentTransactions = [];
    List<Map<String, dynamic>> orphanExpenses = [];

    for (final exp in expenses) {
      if (exp is! Map) continue;
      final amount = _parseDouble(exp['amount']);
      final category = exp['category']?.toString() ?? 'Other';
      final beneficiary = exp['beneficiary']?.toString() ?? '';
      final beneficiaryName = exp['beneficiary_name']?.toString() ?? beneficiary;
      final dateStr = exp['date']?.toString() ?? '';
      final monthKey = dateStr.length >= 7 ? dateStr.substring(0, 7) : '';

      if (beneficiaryName.isNotEmpty) {
        final key = beneficiaryName.toLowerCase();
        if (memberNames.contains(key)) {
          individualSpending[beneficiaryName] =
              (individualSpending[beneficiaryName] ?? 0) + amount;
          totalFamilySpending += amount;

          if (monthKey.isNotEmpty) {
            monthlyBreakdown.putIfAbsent(monthKey, () => {});
            monthlyBreakdown[monthKey]!.putIfAbsent(beneficiaryName, () => {});
            monthlyBreakdown[monthKey]![beneficiaryName]!['total'] =
                (monthlyBreakdown[monthKey]![beneficiaryName]!['total'] ?? 0) + amount;
          }
        } else {
          orphanExpenses.add({
            'amount': amount,
            'category': category,
            'beneficiary_name': beneficiaryName,
            'date': dateStr,
          });
        }
      }

      topCategories[category] = (topCategories[category] ?? 0) + amount;

      recentTransactions.add({
        'amount': amount,
        'category': category,
        'beneficiary_name': beneficiaryName,
        'date': dateStr,
        'note': exp['note'],
      });
    }

    recentTransactions.sort((a, b) {
      final da = a['date']?.toString() ?? '';
      final db = b['date']?.toString() ?? '';
      return db.compareTo(da);
    });
    if (recentTransactions.length > 5) {
      recentTransactions = recentTransactions.sublist(0, 5);
    }

    for (final month in monthlyBreakdown.keys) {
      final monthTotal = monthlyBreakdown[month]!.values
          .fold<double>(0, (sum, m) => sum + (m['total'] ?? 0));
      for (final member in monthlyBreakdown[month]!.keys) {
        final memberTotal = monthlyBreakdown[month]![member]!['total'] ?? 0;
        monthlyBreakdown[month]![member]!['percentage'] =
            monthTotal > 0 ? (memberTotal / monthTotal) * 100 : 0;
      }
    }

    final topSpendingMember = individualSpending.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return {
      'individualSpending': individualSpending,
      'groupSpending': groupSpending,
      'monthlyBreakdown': monthlyBreakdown,
      'topCategories': topCategories,
      'totalFamilySpending': totalFamilySpending,
      'recentTransactions': recentTransactions,
      'orphanExpenses': orphanExpenses,
      'topSpendingMember': topSpendingMember.isNotEmpty
          ? topSpendingMember.first.key
          : null,
      'topSpendingAmount': topSpendingMember.isNotEmpty
          ? topSpendingMember.first.value
          : 0.0,
      'memberCount': members.length,
    };
  }

  static double _parseDouble(dynamic v) {
    if (v == null) return 0;
    if (v is double) return v;
    if (v is int) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0;
  }
}
