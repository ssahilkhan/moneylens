class Expense {
  final String? id;
  final String userId;
  final double amount;
  final String category;
  final DateTime date;
  final String? note;
  final String? beneficiary;
  final DateTime? createdAt;

  Expense({
    this.id,
    required this.userId,
    required this.amount,
    required this.category,
    required this.date,
    this.note,
    this.beneficiary,
    this.createdAt,
  });

  Map<String, dynamic> toMap() => {
    'user_id': userId,
    'amount': amount,
    'category': category,
    'date': _formatDate(date),
    'note': note,
    'beneficiary': beneficiary,
  };

  factory Expense.fromMap(Map<String, dynamic> map, String id) => Expense(
    id: id,
    userId: map['user_id']?.toString() ?? '',
    amount: _parseDouble(map['amount']),
    category: map['category'] ?? 'Other',
    date: DateTime.parse(map['date'] ?? DateTime.now().toIso8601String()),
    note: map['note'],
    beneficiary: map['beneficiary'],
    createdAt: map['created_at'] != null
        ? DateTime.parse(map['created_at'].toString())
        : null,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'amount': amount,
    'category': category,
    'date': _formatDate(date),
    'note': note,
    'beneficiary': beneficiary,
  };

  static String _formatDate(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  factory Expense.fromJson(Map<String, dynamic> json) => Expense(
    id: json['id']?.toString(),
    userId: json['user_id']?.toString() ?? '',
    amount: _parseDouble(json['amount']),
    category: json['category'] ?? 'Other',
    date: json['date'] is String ? DateTime.parse(json['date']) : DateTime.now(),
    note: json['note'],
    beneficiary: json['beneficiary'],
    createdAt: json['created_at'] != null
        ? DateTime.parse(json['created_at'].toString())
        : null,
  );

  static double _parseDouble(dynamic v) {
    if (v == null) return 0;
    if (v is double) return v;
    if (v is int) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0;
  }
}
