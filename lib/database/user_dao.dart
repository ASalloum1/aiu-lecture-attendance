import 'package:sqflite/sqflite.dart';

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
}
