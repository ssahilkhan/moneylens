class FamilyMember {
  final String? id;
  final String userId;
  final String name;
  final String relationship;
  final String? profilePicture;
  final DateTime? birthday;
  final String? notes;
  final DateTime? createdAt;

  FamilyMember({
    this.id,
    required this.userId,
    required this.name,
    required this.relationship,
    this.profilePicture,
    this.birthday,
    this.notes,
    this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'name': name,
    'relationship': relationship,
    'profile_picture': profilePicture,
    'birthday': birthday != null
        ? '${birthday!.year.toString().padLeft(4, '0')}-${birthday!.month.toString().padLeft(2, '0')}-${birthday!.day.toString().padLeft(2, '0')}'
        : null,
    'notes': notes,
    'created_at': createdAt?.toIso8601String(),
  };

  factory FamilyMember.fromJson(Map<String, dynamic> json) => FamilyMember(
    id: json['id']?.toString(),
    userId: json['user_id']?.toString() ?? '',
    name: json['name'] ?? '',
    relationship: json['relationship'] ?? 'Other',
    profilePicture: json['profile_picture'],
    birthday: json['birthday'] != null ? DateTime.parse(json['birthday'].toString()) : null,
    notes: json['notes'],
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
