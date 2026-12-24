enum UserRole {
  user('ROLE_USER'),
  systemAdmin('ROLE_SYSTEM_ADMIN');

  const UserRole(this.value);

  /// API で使う値。
  final String value;

  /// 未知の値は権限の小さい一般ユーザーとして扱う。
  static UserRole fromValue(String? value) =>
      value == systemAdmin.value ? systemAdmin : user;
}

class UserProfile {
  const UserProfile({
    required this.userId,
    required this.email,
    required this.nickname,
    required this.role,
    required this.status,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
    userId: json['userId'] as int,
    email: json['email'] as String,
    nickname: json['nickname'] as String,
    role: UserRole.fromValue(json['role'] as String?),
    status: json['status'] as String,
  );

  final int userId;
  final String email;
  final String nickname;
  final UserRole role;
  final String status;

  bool get isSystemAdmin => role == UserRole.systemAdmin;
}
