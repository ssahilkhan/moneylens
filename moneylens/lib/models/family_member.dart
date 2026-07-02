class FamilyMember {
  final String? id;
  final String userId;
  final String name;
  final String relationship;
  final String? profilePicture;
  final DateTime? birthday;
  final DateTime? dateOfBirth;
  final String? occupation;
  final String? phone;
  final String? email;
  final double monthlyIncome;
  final String status;
  final String? notes;
  final DateTime? createdAt;

  FamilyMember({
    this.id,
    required this.userId,
    required this.name,
    required this.relationship,
    this.profilePicture,
    this.birthday,
    this.dateOfBirth,
    this.occupation,
    this.phone,
    this.email,
    this.monthlyIncome = 0,
    this.status = 'active',
    this.notes,
    this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'name': name,
    'relationship': relationship,
    'profile_picture': profilePicture,
    'birthday': birthday != null ? _fmtDate(birthday!) : null,
    'date_of_birth': dateOfBirth != null ? _fmtDate(dateOfBirth!) : null,
    'occupation': occupation,
    'phone': phone,
    'email': email,
    'monthly_income': monthlyIncome,
    'status': status,
    'notes': notes,
    'created_at': createdAt?.toIso8601String(),
  };

  static String _fmtDate(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  factory FamilyMember.fromJson(Map<String, dynamic> json) => FamilyMember(
    id: json['id']?.toString(),
    userId: json['user_id']?.toString() ?? '',
    name: json['name'] ?? '',
    relationship: json['relationship'] ?? 'Other',
    profilePicture: json['profile_picture'],
    birthday: json['birthday'] != null ? DateTime.tryParse(json['birthday'].toString()) : null,
    dateOfBirth: json['date_of_birth'] != null ? DateTime.tryParse(json['date_of_birth'].toString()) : null,
    occupation: json['occupation'],
    phone: json['phone'],
    email: json['email'],
    monthlyIncome: _pDouble(json['monthly_income']),
    status: json['status'] ?? 'active',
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
