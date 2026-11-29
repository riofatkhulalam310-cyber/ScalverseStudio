class RoleModel {
  final String name;
  final String displayName;

  const RoleModel({
    required this.name,
    required this.displayName,
  });

  factory RoleModel.fromJson(Map<String, dynamic> json) {
    return RoleModel(
      name: json['name'] as String? ?? 'customer',
      displayName: json['display_name'] as String? ?? 'Customer',
    );
  }

  bool get isAdmin => name == 'super_admin' || name == 'admin';
  bool get isSuperAdmin => name == 'super_admin';
}

class UserModel {
  final int id;
  final String name;
  final String email;
  final String? phone;
  final String? avatarUrl;
  final bool isActive;
  final RoleModel? role;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    this.avatarUrl,
    required this.isActive,
    this.role,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as int,
      name: json['name'] as String,
      email: json['email'] as String,
      phone: json['phone'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      isActive: json['is_active'] as bool? ?? true,
      role: json['role'] != null
          ? RoleModel.fromJson(json['role'] as Map<String, dynamic>)
          : null,
    );
  }

  bool get isAdmin => role?.isAdmin ?? false;
}
