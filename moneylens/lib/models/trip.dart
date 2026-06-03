class Trip {
  final String? id;
  final String userId;
  final String name;
  final String? destination;
  final DateTime? startDate;
  final DateTime? endDate;
  final double budget;
  final DateTime? createdAt;

  Trip({
    this.id,
    required this.userId,
    required this.name,
    this.destination,
    this.startDate,
    this.endDate,
    this.budget = 0,
    this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'name': name,
    'destination': destination,
    'start_date': startDate != null ? _formatDate(startDate!) : null,
    'end_date': endDate != null ? _formatDate(endDate!) : null,
    'budget': budget,
    'created_at': createdAt?.toIso8601String(),
  };

  static String _formatDate(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  factory Trip.fromJson(Map<String, dynamic> json) => Trip(
    id: json['id']?.toString(),
    userId: json['user_id']?.toString() ?? '',
    name: json['name'] ?? '',
    destination: json['destination'],
    startDate: json['start_date'] != null ? DateTime.parse(json['start_date'].toString()) : null,
    endDate: json['end_date'] != null ? DateTime.parse(json['end_date'].toString()) : null,
    budget: _parseDouble(json['budget']),
    createdAt: json['created_at'] != null ? DateTime.parse(json['created_at'].toString()) : null,
  );

  static double _parseDouble(dynamic v) {
    if (v == null) return 0;
    if (v is double) return v;
    if (v is int) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0;
  }
}

class TripMember {
  final String? id;
  final String tripId;
  final String name;
  final String? email;
  final String? phone;
  final double contribution;
  final DateTime? createdAt;

  TripMember({
    this.id,
    required this.tripId,
    required this.name,
    this.email,
    this.phone,
    this.contribution = 0,
    this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'trip_id': tripId,
    'name': name,
    'email': email,
    'phone': phone,
    'contribution': contribution,
    'created_at': createdAt?.toIso8601String(),
  };

  factory TripMember.fromJson(Map<String, dynamic> json) => TripMember(
    id: json['id']?.toString(),
    tripId: json['trip_id']?.toString() ?? '',
    name: json['name'] ?? '',
    email: json['email'],
    phone: json['phone'],
    contribution: _parseDouble(json['contribution']),
    createdAt: json['created_at'] != null ? DateTime.parse(json['created_at'].toString()) : null,
  );

  static double _parseDouble(dynamic v) {
    if (v == null) return 0;
    if (v is double) return v;
    if (v is int) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0;
  }
}

class TripExpense {
  final String? id;
  final String tripId;
  final String? paidByMemberId;
  final String? paidByName;
  final String title;
  final String? place;
  final double amount;
  final String? notes;
  final String? userEmail;
  final DateTime? createdAt;

  TripExpense({
    this.id,
    required this.tripId,
    this.paidByMemberId,
    this.paidByName,
    required this.title,
    this.place,
    required this.amount,
    this.notes,
    this.userEmail,
    this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'trip_id': tripId,
    'paid_by_member_id': paidByMemberId,
    'title': title,
    'place': place,
    'amount': amount,
    'notes': notes,
    'user_email': userEmail,
    'created_at': createdAt?.toIso8601String(),
  };

  factory TripExpense.fromJson(Map<String, dynamic> json) => TripExpense(
    id: json['id']?.toString(),
    tripId: json['trip_id']?.toString() ?? '',
    paidByMemberId: json['paid_by_member_id']?.toString(),
    paidByName: json['paid_by_name'],
    title: json['title'] ?? '',
    place: json['place'],
    amount: _parseDouble(json['amount']),
    notes: json['notes'],
    userEmail: json['user_email'],
    createdAt: json['created_at'] != null ? DateTime.parse(json['created_at'].toString()) : null,
  );

  static double _parseDouble(dynamic v) {
    if (v == null) return 0;
    if (v is double) return v;
    if (v is int) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0;
  }
}

class TripShare {
  final String? id;
  final String tripId;
  final String sharedWithUserId;
  final String permission;
  final DateTime? createdAt;

  TripShare({
    this.id,
    required this.tripId,
    required this.sharedWithUserId,
    this.permission = 'view',
    this.createdAt,
  });

  factory TripShare.fromJson(Map<String, dynamic> json) => TripShare(
    id: json['id']?.toString(),
    tripId: json['trip_id']?.toString() ?? '',
    sharedWithUserId: json['shared_with_user_id']?.toString() ?? '',
    permission: json['permission'] ?? 'view',
    createdAt: json['created_at'] != null ? DateTime.parse(json['created_at'].toString()) : null,
  );
}