class FamilyGroup {
  final String? id;
  final String name;
  final String groupKey;
  final List<String> memberIds;
  final DateTime? createdAt;

  FamilyGroup({
    this.id,
    required this.name,
    required this.groupKey,
    required this.memberIds,
    this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'group_key': groupKey,
    'member_ids': memberIds,
    'created_at': createdAt?.toIso8601String(),
  };

  factory FamilyGroup.fromJson(Map<String, dynamic> json) => FamilyGroup(
    id: json['id']?.toString(),
    name: json['name'] ?? '',
    groupKey: json['group_key'] ?? '',
    memberIds: (json['member_ids'] as List?)?.map((e) => e.toString()).toList() ?? [],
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
