class FamilySharedIncome {
  final String? id;
  final String userId;
  final String sourceName;
  final double amount;
  final DateTime date;
  final String? receivedBy;
  final String? receivedByName;
  final String category;
  final String? notes;
  final DateTime? createdAt;

  FamilySharedIncome({
    this.id,
    required this.userId,
    required this.sourceName,
    required this.amount,
    required this.date,
    this.receivedBy,
    this.receivedByName,
    this.category = 'Other',
    this.notes,
    this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'source_name': sourceName,
    'amount': amount,
    'date': '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
    'received_by': receivedBy,
    'category': category,
    'notes': notes,
  };

  factory FamilySharedIncome.fromJson(Map<String, dynamic> json) => FamilySharedIncome(
    id: json['id']?.toString(),
    userId: json['user_id']?.toString() ?? '',
    sourceName: json['source_name'] ?? '',
    amount: _pDouble(json['amount']),
    date: json['date'] != null ? DateTime.parse(json['date'].toString()) : DateTime.now(),
    receivedBy: json['received_by']?.toString(),
    receivedByName: json['received_by_name']?.toString(),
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
