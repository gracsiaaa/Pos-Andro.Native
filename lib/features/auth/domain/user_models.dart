/// Role entity matching `roles` table in SQLite.
class RoleModel {
  const RoleModel({
    required this.id,
    required this.name,
    required this.displayName,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String name;
  final String displayName;
  final String createdAt;
  final String updatedAt;

  factory RoleModel.fromMap(Map<String, Object?> map) {
    return RoleModel(
      id: map['id']! as int,
      name: map['name']! as String,
      displayName: map['display_name']! as String,
      createdAt: map['created_at']! as String,
      updatedAt: map['updated_at']! as String,
    );
  }
}

/// Authenticated / managed user entity joined with its role metadata.
class UserModel {
  const UserModel({
    required this.id,
    required this.roleId,
    required this.roleName,
    required this.roleDisplayName,
    required this.name,
    required this.email,
    required this.passwordHash,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final int roleId;
  final String roleName;
  final String roleDisplayName;
  final String name;
  final String email;
  final String passwordHash;
  final bool isActive;
  final String createdAt;
  final String updatedAt;

  bool get isOwner => roleName == 'owner';
  bool get isAdmin => roleName == 'admin';
  bool get isCashier => roleName == 'cashier';

  factory UserModel.fromMap(Map<String, Object?> map) {
    return UserModel(
      id: map['id']! as int,
      roleId: map['role_id']! as int,
      roleName: (map['role_name'] as String?) ?? '',
      roleDisplayName: (map['role_display_name'] as String?) ?? '',
      name: map['name']! as String,
      email: map['email']! as String,
      passwordHash: map['password_hash']! as String,
      isActive: (map['is_active']! as int) == 1,
      createdAt: map['created_at']! as String,
      updatedAt: map['updated_at']! as String,
    );
  }

  @override
  String toString() =>
      'UserModel(id: $id, roleName: $roleName, name: $name, email: $email, isActive: $isActive)';
}
