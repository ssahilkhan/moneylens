class FamilySharedExpense {
  final String? id;
  final String userId;
  final String expenseName;
  final double amount;
  final DateTime date;
  final String? paidBy;
  final String? paidByName;
  final List<dynamic> sharedAmong;
  final String category;
  final String? notes;
  final DateTime? createdAt;

  FamilySharedExpense({
    this.id,
    required this.userId,
    required this.expenseName,
    required this.amount,
    required this.date,
    this.paidBy,
    this.paidByName,
    this.sharedAmong = const [],
    this.category = 'Other',
    this.notes,
    this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'expense_name': expenseName,
    'amount': amount,
    'date': '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
    'paid_by': paidBy,
    'shared_among': sharedAmong,
    'category': category,
    'notes': notes,
  };

  factory FamilySharedExpense.fromJson(Map<String, dynamic> json) => FamilySharedExpense(
    id: json['id']?.toString(),
    userId: json['user_id']?.toString() ?? '',
    expenseName: json['expense_name'] ?? '',
    amount: _pDouble(json['amount']),
    date: json['date'] != null ? DateTime.parse(json['date'].toString()) : DateTime.now(),
    paidBy: json['paid_by']?.toString(),
    paidByName: json['paid_by_name']?.toString(),
    sharedAmong: json['shared_among'] is List ? json['shared_among'] : [],
    category: json['category'] ?? 'Other',
    notes: json['notes'],
    createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at'].toString()) : null,
  );

  static double _pDouble(dynamic v) {
    if (v == null) return 0;
    if (v is double) return v;
    if (v is int) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0;
  }
}
