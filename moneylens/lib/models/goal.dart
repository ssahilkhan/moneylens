class Goal {
  final String? id;
  final String userId;
  final String title;
  final String? emoji;
  final double targetAmount;
  final double currentAmount;
  final DateTime? deadline;
  final DateTime? createdAt;

  Goal({
    this.id,
    required this.userId,
    required this.title,
    this.emoji,
    required this.targetAmount,
    this.currentAmount = 0,
    this.deadline,
    this.createdAt,
  });

  double get progress => targetAmount > 0 ? (currentAmount / targetAmount) : 0;

  int get remainingMonths {
    if (deadline == null) return 0;
    return deadline!.difference(DateTime.now()).inDays ~/ 30;
  }

  double get monthlyTarget {
    if (remainingMonths <= 0) return targetAmount - currentAmount;
    final remaining = targetAmount - currentAmount;
    return remaining / remainingMonths;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'title': title,
    'emoji': emoji,
    'target_amount': targetAmount,
    'current_amount': currentAmount,
    'deadline': deadline != null ? _formatDate(deadline!) : null,
    'created_at': createdAt?.toIso8601String(),
  };

  static String _formatDate(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  factory Goal.fromJson(Map<String, dynamic> json) => Goal(
    id: json['id']?.toString(),
    userId: json['user_id']?.toString() ?? '',
    title: json['title'] ?? '',
    emoji: json['emoji'],
    targetAmount: _parseDouble(json['target_amount']),
    currentAmount: _parseDouble(json['current_amount']),
    deadline: json['deadline'] != null
        ? DateTime.parse(json['deadline'].toString())
        : null,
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
