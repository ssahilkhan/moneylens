import 'family_member.dart';

class FamilyGoal {
  final String? id;
  final String userId;
  final String title;
  final String? emoji;
  final double targetAmount;
  final double currentAmount;
  final DateTime? deadline;
  final String category;
  final DateTime? createdAt;
  final double totalContributed;
  final List<FamilyGoalContribution>? contributors;

  FamilyGoal({
    this.id,
    required this.userId,
    required this.title,
    this.emoji,
    required this.targetAmount,
    this.currentAmount = 0,
    this.deadline,
    this.category = 'General',
    this.createdAt,
    this.totalContributed = 0,
    this.contributors,
  });

  double get progress => targetAmount > 0 ? (currentAmount / targetAmount).clamp(0.0, 1.0) : 0;
  double get remaining => (targetAmount - currentAmount).clamp(0, double.infinity);

  String get remainingTime {
    if (deadline == null) return '';
    final diff = deadline!.difference(DateTime.now());
    if (diff.isNegative) return 'Overdue';
    if (diff.inDays > 30) return '${diff.inDays ~/ 30} Months ${diff.inDays % 30} Days';
    if (diff.inDays > 0) return '${diff.inDays} Days Left';
    return '${diff.inHours} Hours Left';
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'title': title,
    'emoji': emoji,
    'target_amount': targetAmount,
    'current_amount': currentAmount,
    'deadline': deadline != null
        ? '${deadline!.year.toString().padLeft(4, '0')}-${deadline!.month.toString().padLeft(2, '0')}-${deadline!.day.toString().padLeft(2, '0')}'
        : null,
    'category': category,
  };

  factory FamilyGoal.fromJson(Map<String, dynamic> json) => FamilyGoal(
    id: json['id']?.toString(),
    userId: json['user_id']?.toString() ?? '',
    title: json['title'] ?? '',
    emoji: json['emoji'],
    targetAmount: _pDouble(json['target_amount']),
    currentAmount: _pDouble(json['current_amount']),
    deadline: json['deadline'] != null ? DateTime.tryParse(json['deadline'].toString()) : null,
    category: json['category'] ?? 'General',
    createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at'].toString()) : null,
    totalContributed: _pDouble(json['total_contributed']),
    contributors: json['contributors'] != null
        ? (json['contributors'] as List).map((e) => FamilyGoalContribution.fromJson(e)).toList()
        : null,
  );

  static double _pDouble(dynamic v) {
    if (v == null) return 0;
    if (v is double) return v;
    if (v is int) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0;
  }
}

class FamilyGoalContribution {
  final String? id;
  final String? goalId;
  final String? memberId;
  final String? memberName;
  final String? relationship;
  final double amount;
  final DateTime? date;
  final String? notes;

  FamilyGoalContribution({
    this.id,
    this.goalId,
    this.memberId,
    this.memberName,
    this.relationship,
    required this.amount,
    this.date,
    this.notes,
  });

  Map<String, dynamic> toJson() => {
    'goal_id': goalId,
    'member_id': memberId,
    'amount': amount,
    'notes': notes,
  };

  factory FamilyGoalContribution.fromJson(Map<String, dynamic> json) => FamilyGoalContribution(
    id: json['id']?.toString(),
    goalId: json['goal_id']?.toString(),
    memberId: json['member_id']?.toString(),
    memberName: json['name'],
    relationship: json['relationship'],
    amount: _pDouble(json['amount']),
    date: json['date'] != null ? DateTime.tryParse(json['date'].toString()) : null,
    notes: json['notes'],
  );

  static double _pDouble(dynamic v) {
    if (v == null) return 0;
    if (v is double) return v;
    if (v is int) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0;
  }
}
