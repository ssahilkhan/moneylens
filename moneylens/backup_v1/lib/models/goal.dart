class Goal {
  final String? id;
  final String userId;
  final String title;
  final String? emoji;
  final double targetAmount;
  final double currentAmount;
  final DateTime? deadline;
  final String? deadlineTime;
  final String? timezone;
  final DateTime? createdAt;

  Goal({
    this.id,
    required this.userId,
    required this.title,
    this.emoji,
    required this.targetAmount,
    this.currentAmount = 0,
    this.deadline,
    this.deadlineTime,
    this.timezone,
    this.createdAt,
  });

  double get progress => targetAmount > 0 ? (currentAmount / targetAmount) : 0;

  DateTime? get deadlineDateTime {
    if (deadline == null) return null;
    if (deadlineTime == null) return deadline;
    final parts = deadlineTime!.split(':');
    final h = int.tryParse(parts[0]) ?? 0;
    final m = int.tryParse(parts[1]) ?? 0;
    return DateTime(deadline!.year, deadline!.month, deadline!.day, h, m);
  }

  String get remainingTime {
    final dt = deadlineDateTime;
    if (dt == null) return '';
    final diff = dt.difference(DateTime.now());
    if (diff.isNegative) return 'Deadline passed';

    if (diff.inDays > 30) {
      final months = diff.inDays ~/ 30;
      final days = diff.inDays % 30;
      return '$months Months $days Days Left';
    } else if (diff.inDays > 0) {
      return '${diff.inDays} Days Left';
    } else if (diff.inHours > 0) {
      return '${diff.inHours} Hours Left';
    } else if (diff.inMinutes > 0) {
      return '${diff.inMinutes} Minutes Left';
    } else {
      return '${diff.inSeconds} Seconds Left';
    }
  }

  int get remainingMonths {
    final dt = deadlineDateTime;
    if (dt == null) return 0;
    return dt.difference(DateTime.now()).inDays ~/ 30;
  }

  double get monthlyTarget {
    final dt = deadlineDateTime;
    if (dt == null) return targetAmount - currentAmount;
    final months = dt.difference(DateTime.now()).inDays ~/ 30;
    if (months <= 0) return targetAmount - currentAmount;
    final remaining = targetAmount - currentAmount;
    return remaining / months;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'title': title,
    'emoji': emoji,
    'target_amount': targetAmount,
    'current_amount': currentAmount,
    'deadline': deadline != null ? _formatDate(deadline!) : null,
    'deadline_time': deadlineTime,
    'timezone': timezone,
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
    deadlineTime: json['deadline_time'],
    timezone: json['timezone'],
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