import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../database/user_dao.dart';
import '../models/user.dart';
import 'account_validation.dart';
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

  Future<void> changePassword(String password) async {
    final user = _currentUser;
    if (user == null) {
      throw const PasswordChangeException(
        'يرجى تسجيل الدخول لتغيير كلمة المرور.',
      );
    }
    final error = AccountValidation.password(password);
    if (error != null) throw PasswordChangeException(error);
    final hash = await PasswordHash.create(password);
    if (_currentUser != user) {
      throw const PasswordChangeException(
        'انتهت الجلسة. يرجى تسجيل الدخول والمحاولة مرة أخرى.',
      );
    }
    if (!await UserDao(database).changePassword(user.id, hash)) {
      throw const PasswordChangeException(
        'تعذر تغيير كلمة المرور لهذا الحساب.',
      );
    }
  }

  Future<void> createAccount({
    required String username,
    required String fullName,
    required String password,
    String email = '',
    required UserRole? role,
  }) async {
    final administrator = _currentUser;
    if (administrator?.role != UserRole.admin) {
      throw const AccountCreationException('ليس لديك صلاحية لإنشاء حساب.');
    }
    for (final error in [
      AccountValidation.username(username),
      AccountValidation.fullName(fullName),
      AccountValidation.password(password),
      AccountValidation.email(email),
      AccountValidation.role(role),
    ]) {
      if (error != null) throw AccountCreationException(error);
    }
    final hash = await PasswordHash.create(password);
    if (_currentUser != administrator) {
      throw const AccountCreationException('ليس لديك صلاحية لإنشاء حساب.');
    }
    await UserDao(database).createAccount(
      username: username.trim(),
      fullName: fullName.trim(),
      passwordHash: hash,
      email: email,
      role: role!,
    );
  }
}
