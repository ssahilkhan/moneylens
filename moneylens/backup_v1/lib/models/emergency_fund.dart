class EmergencyFund {
  final String? id;
  final String userId;
  final double targetAmount;
  final double currentAmount;
  final double monthlyContribution;
  final DateTime? createdAt;

  EmergencyFund({
    this.id,
    required this.userId,
    this.targetAmount = 0,
    this.currentAmount = 0,
    this.monthlyContribution = 0,
    this.createdAt,
  });

  double get progress => targetAmount > 0 ? (currentAmount / targetAmount) : 0;

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'target_amount': targetAmount,
    'current_amount': currentAmount,
    'monthly_contribution': monthlyContribution,
    'created_at': createdAt?.toIso8601String(),
  };

  factory EmergencyFund.fromJson(Map<String, dynamic> json) => EmergencyFund(
    id: json['id']?.toString(),
    userId: json['user_id']?.toString() ?? '',
    targetAmount: _parseDouble(json['target_amount']),
    currentAmount: _parseDouble(json['current_amount']),
    monthlyContribution: _parseDouble(json['monthly_contribution']),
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
