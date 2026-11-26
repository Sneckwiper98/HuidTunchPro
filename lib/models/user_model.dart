class UserModel {
  final String id;
  final String username;
  final String displayName;
  final String role; // 'developer', 'admin', 'operator'
  final String passwordHash;
  final String? phone;
  final bool isActive;
  final DateTime createdAt;
  final DateTime? lastLoginAt;

  UserModel({
    required this.id,
    required this.username,
    required this.displayName,
    required this.role,
    required this.passwordHash,
    this.phone,
    this.isActive = true,
    required this.createdAt,
    this.lastLoginAt,
  });

  bool get isDeveloper => role.toLowerCase() == 'developer';
  bool get isAdmin => role.toLowerCase() == 'admin' || isDeveloper;
  bool get isOperator => role.toLowerCase() == 'operator';

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String,
      username: json['username'] as String? ?? '',
      displayName: json['display_name'] as String? ?? '',
      role: json['role'] as String? ?? 'operator',
      passwordHash: json['password_hash'] as String? ?? '',
      phone: json['phone'] as String?,
      isActive: json['is_active'] == 1 || json['is_active'] == true,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ?? DateTime.now(),
      lastLoginAt: json['last_login_at'] != null
          ? DateTime.tryParse(json['last_login_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson({bool includeId = true}) {
    final data = <String, dynamic>{
      'username': username,
      'display_name': displayName,
      'role': role,
      'password_hash': passwordHash,
      'phone': phone,
      'is_active': isActive ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
      'last_login_at': lastLoginAt?.toIso8601String(),
    };
    if (includeId) {
      data['id'] = id;
    }
    return data;
  }

  UserModel copyWith({
    String? username,
    String? displayName,
    String? role,
    String? passwordHash,
    String? phone,
    bool? isActive,
    DateTime? lastLoginAt,
  }) {
    return UserModel(
      id: id,
      username: username ?? this.username,
      displayName: displayName ?? this.displayName,
      role: role ?? this.role,
      passwordHash: passwordHash ?? this.passwordHash,
      phone: phone ?? this.phone,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
      lastLoginAt: lastLoginAt ?? this.lastLoginAt,
    );
  }
}
