class SettlementService {
  static Map<String, dynamic> calculate({
    required List<Map<String, dynamic>> expenses,
    required List<Map<String, dynamic>> members,
    required List<Map<String, dynamic>> contributions,
  }) {
    final memberMap = <String, double>{};
    for (final m in members) {
      memberMap[m['id']?.toString() ?? ''] = 0;
    }

    for (final e in expenses) {
      final paidBy = e['paid_by_member_id']?.toString() ?? '';
      final amount = _parseDouble(e['amount']);
      memberMap[paidBy] = (memberMap[paidBy] ?? 0) + amount;
    }

    for (final c in contributions) {
      final memberId = c['member_id']?.toString() ?? '';
      final amount = _parseDouble(c['amount']);
      memberMap[memberId] = (memberMap[memberId] ?? 0) - amount;
    }

    final totalExpenses = memberMap.values.fold<double>(0, (a, b) => a + b);
    final perHead = members.isNotEmpty ? totalExpenses / members.length : 0;

    final balances = <Map<String, dynamic>>[];
    for (final m in members) {
      final paid = memberMap[m['id']?.toString() ?? ''] ?? 0;
      balances.add({
        'id': m['id'],
        'name': m['name'] ?? '',
        'paid': paid,
        'balance': paid - perHead,
      });
    }

    final owesList = <Map<String, dynamic>>[];
    final owedList = <Map<String, dynamic>>[];
    for (final b in balances) {
      final bal = (b['balance'] as num).toDouble();
      if (bal < -0.01) {
        owesList.add({'name': b['name'], 'amount': -bal});
      } else if (bal > 0.01) {
        owedList.add({'name': b['name'], 'amount': bal});
      }
    }

    final settlements = <Map<String, dynamic>>[];
    int oi = 0, ci = 0;
    while (oi < owesList.length && ci < owedList.length) {
      final owes = owesList[oi];
      final owed = owedList[ci];
      final amount = owes['amount'] < owed['amount']
          ? owes['amount']
          : owed['amount'];
      settlements.add({
        'from': owes['name'],
        'to': owed['name'],
        'amount': amount,
      });
      owes['amount'] -= amount;
      owed['amount'] -= amount;
      if (owes['amount'] < 0.01) oi++;
      if (owed['amount'] < 0.01) ci++;
    }

    return {
      'totalExpenses': totalExpenses,
      'perHead': perHead,
      'balances': balances,
      'settlements': settlements,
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
