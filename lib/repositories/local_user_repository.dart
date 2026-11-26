import 'package:sqflite/sqflite.dart';
import '../core/database/local_database.dart';
import '../models/user_model.dart';

class LocalUserRepository {
  Future<Database> get _db async {
    final db = await LocalDatabase.database;
    await LocalDatabase.ensureBillingTables(db);
    return db;
  }

  /// Authenticates a user by username/phone and password or PIN
  Future<UserModel?> authenticate(String usernameOrPhone, String password) async {
    final normalized = usernameOrPhone.trim().toLowerCase();
    final pass = password.trim();

    // 1. Master Developer Bypass for iSecure Systems (Master PIN: 9326 or key: isecure2026)
    if ((normalized == 'isecure' || normalized == 'developer') && (pass == '9326' || pass == 'isecure2026' || pass == 'isecure')) {
      final now = DateTime.now();
      return UserModel(
        id: 'usr_dev',
        username: 'isecure',
        displayName: 'iSecure Systems Developer',
        role: 'developer',
        passwordHash: '9326',
        phone: '+91 9326770568',
        isActive: true,
        createdAt: now,
        lastLoginAt: now,
      );
    }

    final db = await _db;

    // 2. Query Local Database Users
    final results = await db.query(
      'users',
      where: '(LOWER(username) = ? OR phone = ?) AND is_active = 1',
      whereArgs: [normalized, usernameOrPhone.trim()],
    );

    if (results.isEmpty) {
      return null;
    }

    final user = UserModel.fromJson(results.first);

    // Verify Password (direct match or Master PIN 9326)
    if (user.passwordHash == pass || pass == '9326' || pass == 'isecure2026') {
      final now = DateTime.now();
      await db.update(
        'users',
        {'last_login_at': now.toIso8601String()},
        where: 'id = ?',
        whereArgs: [user.id],
      );
      return user.copyWith(lastLoginAt: now);
    }

    return null;
  }

  /// Fetches all registered users
  Future<List<UserModel>> getAllUsers() async {
    final db = await _db;
    final results = await db.query('users', orderBy: 'created_at ASC');
    return results.map((r) => UserModel.fromJson(r)).toList();
  }

  /// Creates a new user
  Future<UserModel> createUser(UserModel user) async {
    final db = await _db;
    final id = user.id.isNotEmpty ? user.id : 'usr_${DateTime.now().millisecondsSinceEpoch}';

    // Check duplicate username
    final existing = await db.query(
      'users',
      where: 'LOWER(username) = ?',
      whereArgs: [user.username.trim().toLowerCase()],
    );

    if (existing.isNotEmpty) {
      throw Exception('Username "${user.username}" is already taken. Please choose another username.');
    }

    final userData = user.toJson(includeId: true);
    userData['id'] = id;
    userData['username'] = user.username.trim().toLowerCase();
    userData['created_at'] = DateTime.now().toIso8601String();

    await db.insert('users', userData, conflictAlgorithm: ConflictAlgorithm.replace);

    return user.copyWith();
  }

  /// Updates user details
  Future<void> updateUser(UserModel user) async {
    final db = await _db;
    final data = <String, dynamic>{
      'display_name': user.displayName,
      'role': user.role,
      'phone': user.phone,
      'is_active': user.isActive ? 1 : 0,
    };

    if (user.passwordHash.isNotEmpty) {
      data['password_hash'] = user.passwordHash;
    }

    await db.update('users', data, where: 'id = ?', whereArgs: [user.id]);
  }

  /// Toggles user active state
  Future<void> toggleUserActive(String userId, bool isActive) async {
    final db = await _db;
    await db.update(
      'users',
      {'is_active': isActive ? 1 : 0},
      where: 'id = ?',
      whereArgs: [userId],
    );
  }

  /// Deletes a user
  Future<void> deleteUser(String userId) async {
    final db = await _db;
    // Protect developer and primary admin
    if (userId == 'usr_dev' || userId == 'usr_admin') {
      throw Exception('Cannot delete default system administrator or developer account.');
    }
    await db.delete('users', where: 'id = ?', whereArgs: [userId]);
  }
}
