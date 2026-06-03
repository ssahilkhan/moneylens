class AppUser {
  final String? id;
  final String name;
  final String email;
  final double monthlyIncome;
  final DateTime? createdAt;

  AppUser({
    this.id,
    required this.name,
    required this.email,
    this.monthlyIncome = 0,
    this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'monthly_income': monthlyIncome,
    'created_at': createdAt?.toIso8601String(),
  };

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
    id: (json['id'] ?? json['_id'])?.toString(),
    name: json['name'] ?? '',
    email: json['email'] ?? '',
    monthlyIncome: _parseDouble(json['monthly_income']),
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
