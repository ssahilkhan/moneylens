class Investment {
  final String? id;
  final String userId;
  final String type;
  final String name;
  final double amount;
  final double? returns;
  final DateTime? createdAt;

  Investment({
    this.id,
    required this.userId,
    required this.type,
    required this.name,
    required this.amount,
    this.returns,
    this.createdAt,
  });

  double? get returnsPercentage {
    if (returns == null || amount == 0) return null;
    return ((returns! - amount) / amount) * 100;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'type': type,
    'name': name,
    'amount': amount,
    'returns': returns,
    'created_at': createdAt?.toIso8601String(),
  };

  factory Investment.fromJson(Map<String, dynamic> json) => Investment(
    id: json['id']?.toString(),
    userId: json['user_id']?.toString() ?? '',
    type: json['type'] ?? '',
    name: json['name'] ?? '',
    amount: _parseDouble(json['amount']),
    returns: json['returns'] != null ? _parseDouble(json['returns']) : null,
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
