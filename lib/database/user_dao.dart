import 'package:sqflite/sqflite.dart';

import '../models/user.dart';

class UserDao {
  UserDao(this.database);
  final Database database;

  Future<Map<String, Object?>?> findActiveByUsername(String username) async {
    final rows = await database.query(
      'users',
      where: 'username = ? AND is_active = 1',
      whereArgs: [username],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.single;
  }

  Future<bool> changePassword(int userId, String passwordHash) async =>
      await database.update(
        'users',
        {'password_hash': passwordHash},
        where: 'id = ? AND is_active = 1',
        whereArgs: [userId],
      ) ==
      1;

  Future<void> createAccount({
    required String username,
    required String fullName,
    required String passwordHash,
    required String email,
    required UserRole role,
  }) => database.transaction((txn) async {
    if ((await txn.query(
      'users',
      columns: ['id'],
      where: 'username = ?',
      whereArgs: [username],
      limit: 1,
    )).isNotEmpty) {
      throw const AccountCreationException('اسم المستخدم مستخدم بالفعل');
    }
    if (email.isNotEmpty &&
        (await txn.query(
          'users',
          columns: ['id'],
          where: 'lower(email) = lower(?)',
          whereArgs: [email],
          limit: 1,
        )).isNotEmpty) {
      throw const AccountCreationException('البريد الإلكتروني مستخدم بالفعل');
    }
    await txn.insert('users', {
      'username': username,
      'full_name': fullName,
      'password_hash': passwordHash,
      'email': email.isEmpty ? null : email,
      'user_type': role.name,
    });
  });
}
