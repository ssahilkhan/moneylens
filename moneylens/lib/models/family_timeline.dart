class FamilyTimelineEvent {
  final String? id;
  final String userId;
  final String type;
  final String title;
  final String? description;
  final double amount;
  final String? relatedId;
  final DateTime eventDate;
  final DateTime? createdAt;

  FamilyTimelineEvent({
    this.id,
    required this.userId,
    required this.type,
    required this.title,
    this.description,
    this.amount = 0,
    this.relatedId,
    required this.eventDate,
    this.createdAt,
  });

  factory FamilyTimelineEvent.fromJson(Map<String, dynamic> json) => FamilyTimelineEvent(
    id: json['id']?.toString(),
    userId: json['user_id']?.toString() ?? '',
    type: json['type'] ?? '',
    title: json['title'] ?? '',
    description: json['description'],
    amount: _pDouble(json['amount']),
    relatedId: json['related_id']?.toString(),
    eventDate: json['event_date'] != null ? DateTime.parse(json['event_date'].toString()) : DateTime.now(),
    createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at'].toString()) : null,
  );

  static double _pDouble(dynamic v) {
    if (v == null) return 0;
    if (v is double) return v;
    if (v is int) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0;
  }
}
