import 'package:flutter_test/flutter_test.dart';
import 'package:huid_print/models/user_model.dart';
import 'package:huid_print/repositories/local_user_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('UserModel Tests', () {
    test('UserModel serialization and role properties', () {
      final user = UserModel(
        id: 'usr_001',
        username: 'patil_op',
        displayName: 'Ramesh Patil',
        role: 'operator',
        passwordHash: '1234',
        phone: '9876543210',
        isActive: true,
        createdAt: DateTime(2026, 11, 26),
      );

      expect(user.isOperator, true);
      expect(user.isAdmin, false);
      expect(user.isDeveloper, false);

      final json = user.toJson();
      final restored = UserModel.fromJson(json);

      expect(restored.id, 'usr_001');
      expect(restored.username, 'patil_op');
      expect(restored.displayName, 'Ramesh Patil');
      expect(restored.role, 'operator');
      expect(restored.phone, '9876543210');
      expect(restored.isActive, true);
    });

    test('Developer role and Admin role permissions check', () {
      final dev = UserModel(
        id: 'usr_dev',
        username: 'isecure',
        displayName: 'iSecure Developer',
        role: 'developer',
        passwordHash: '9326',
        createdAt: DateTime.now(),
      );

      expect(dev.isDeveloper, true);
      expect(dev.isAdmin, true); // Developers inherit admin capabilities
      expect(dev.isOperator, false);

      final admin = UserModel(
        id: 'usr_adm',
        username: 'admin',
        displayName: 'Center Admin',
        role: 'admin',
        passwordHash: 'admin123',
        createdAt: DateTime.now(),
      );

      expect(admin.isAdmin, true);
      expect(admin.isDeveloper, false);
      expect(admin.isOperator, false);
    });

    test('Developer Master Key & PIN bypass verification', () async {
      final repo = LocalUserRepository();

      // Master Developer PIN: 9326
      final devUser = await repo.authenticate('isecure', '9326');
      expect(devUser, isNotNull);
      expect(devUser!.role, 'developer');
      expect(devUser.isDeveloper, true);

      // Master Developer Key: isecure2026
      final devUserKey = await repo.authenticate('developer', 'isecure2026');
      expect(devUserKey, isNotNull);
      expect(devUserKey!.role, 'developer');
    });
  });
}
