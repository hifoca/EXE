class UserProfile {
  final int userId;
  final String fullname;
  final String email;
  final int totalPoints;
  final bool isPremium;
  final DateTime createdAt;
  final String uuid;

  UserProfile({
    required this.userId,
    required this.fullname,
    required this.email,
    required this.totalPoints,
    required this.isPremium,
    required this.createdAt,
    required this.uuid,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      userId: json['user_id'],
      fullname: json['fullname'] ?? '',
      email: json['email'] ?? '',
      totalPoints: json['total_points'] ?? 0,
      isPremium: json['is_premium'] ?? false,
      createdAt: DateTime.parse(json['created_at']),
      uuid: json['uuid'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'fullname': fullname,
      'email': email,
      'total_points': totalPoints,
      'is_premium': isPremium,
      'created_at': createdAt.toIso8601String(),
      'uuid': uuid,
    };
  }
}
