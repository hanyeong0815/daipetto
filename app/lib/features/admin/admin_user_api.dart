import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/session/session.dart';
import '../../core/session/user_profile.dart';

class AdminUser {
  const AdminUser({
    required this.id,
    required this.email,
    required this.nickname,
    required this.role,
    required this.isSuspended,
    required this.createdAt,
  });

  factory AdminUser.fromJson(Map<String, dynamic> json) => AdminUser(
    id: json['userId'] as int,
    email: json['email'] as String,
    nickname: json['nickname'] as String,
    role: UserRole.fromValue(json['role'] as String?),
    isSuspended: json['status'] == 'SUSPENDED',
    createdAt: json['createdAt'] as String,
  );

  final int id;
  final String email;
  final String nickname;
  final UserRole role;
  final bool isSuspended;
  final String createdAt;
}

/// 検索条件。Provider の family の引数に使うため record にしている。
typedef AdminUserQuery = ({
  String keyword,
  UserRole? role,
  bool? suspended,
  int page,
});

typedef AdminUserPage = ({List<AdminUser> users, int total, int totalPages});

final adminUsersProvider = FutureProvider.autoDispose
    .family<AdminUserPage, AdminUserQuery>(
      (ref, query) => ref
          .watch(apiClientProvider)
          .get(
            '/api/v1/admin/users',
            query: {
              if (query.keyword.isNotEmpty) 'keyword': query.keyword,
              if (query.role != null) 'role': query.role!.value,
              if (query.suspended != null)
                'status': query.suspended! ? 'SUSPENDED' : 'ACTIVE',
              'page': query.page,
              'size': 20,
            },
            (data) => (
              users: [
                for (final json in (data as Map)['content'] as List)
                  AdminUser.fromJson(json as Map<String, dynamic>),
              ],
              total: data['totalElements'] as int,
              totalPages: data['totalPages'] as int,
            ),
          ),
    );

extension AdminUserApi on ApiClient {
  Future<void> suspendUser(int id) =>
      patch('/api/v1/admin/users/$id/suspend', (_) {});

  Future<void> activateUser(int id) =>
      patch('/api/v1/admin/users/$id/activate', (_) {});

  Future<void> changeUserRole(int id, UserRole role) =>
      patch('/api/v1/admin/users/$id/role', (_) {}, body: {'role': role.value});
}
