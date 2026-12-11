import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../database/user_dao.dart';
import '../models/user.dart';
import 'password_hash.dart';

class AuthService extends ChangeNotifier {
  AuthService(this.database);
  final Database database;
  User? _currentUser;
  User? get currentUser => _currentUser;

  Future<bool> login(String username, String password) async {
    _currentUser = null;
    final row = await UserDao(database).findActiveByUsername(username.trim());
    if (row == null ||
        !await PasswordHash.verify(password, row['password_hash'] as String)) {
      notifyListeners();
      return false;
    }
    final role = UserRole.values
        .where((role) => role.name == row['user_type'])
        .firstOrNull;
    if (role == null) return false;
    _currentUser = User(
      id: row['id'] as int,
      username: row['username'] as String,
      fullName: row['full_name'] as String,
      role: role,
    );
    notifyListeners();
    return true;
  }

  void logout() {
    _currentUser = null;
    notifyListeners();
  }
}
