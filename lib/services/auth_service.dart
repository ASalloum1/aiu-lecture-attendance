import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:cryptography/helpers.dart';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../database/user_dao.dart';
import '../models/user.dart';
import '../utils/validators.dart';

class AuthService {
  AuthService(this.database, this._readUser);

  final Database database;
  final User? Function() _readUser;
  User? get currentUser => _readUser();

  Future<User?> authenticate(String username, String password) async {
    final row = await UserDao(database).findActiveByUsername(username.trim());
    if (row == null ||
        !await PasswordHash.verify(password, row['password_hash'] as String)) {
      return null;
    }
    final role = UserRole.values
        .where((role) => role.name == row['user_type'])
        .firstOrNull;
    if (role == null) return null;
    return User(
      id: row['id'] as int,
      username: row['username'] as String,
      fullName: row['full_name'] as String,
      role: role,
    );
  }

  Future<void> changePassword(String password) async {
    final user = currentUser;
    if (user == null) {
      throw const PasswordChangeException(
        'يرجى تسجيل الدخول لتغيير كلمة المرور.',
      );
    }
    final error = Validators.password(password);
    if (error != null) throw PasswordChangeException(error);
    final hash = await PasswordHash.create(password);
    if (currentUser != user) {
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
    final administrator = currentUser;
    if (administrator?.role != UserRole.admin) {
      throw const AccountCreationException('ليس لديك صلاحية لإنشاء حساب.');
    }
    for (final error in [
      Validators.username(username),
      Validators.fullName(fullName),
      Validators.password(password),
      Validators.email(email),
      Validators.role(role),
    ]) {
      if (error != null) throw AccountCreationException(error);
    }
    final hash = await PasswordHash.create(password);
    if (currentUser != administrator) {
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

class PasswordHash {
  static const iterations = 600000;
  static final _algorithm = Pbkdf2.hmacSha256(
    iterations: iterations,
    bits: 256,
  );

  static Future<String> create(String password) async {
    if (password.isEmpty) throw ArgumentError('Empty password');
    final salt = randomBytes(16);
    final hash = await compute(_derive, (
      password,
      salt,
    ), debugLabel: 'PasswordHash');
    return 'pbkdf2-sha256\$$iterations\$${base64Encode(salt)}\$${base64Encode(hash)}';
  }

  static Future<bool> verify(String password, String encoded) async {
    if (password.isEmpty) return false;
    try {
      final parts = encoded.split(r'$');
      if (parts.length != 4 ||
          parts[0] != 'pbkdf2-sha256' ||
          parts[1] != '$iterations') {
        return false;
      }
      final salt = base64Decode(parts[2]);
      final expected = base64Decode(parts[3]);
      if (salt.length != 16 || expected.length != 32) return false;
      final actual = await compute(_derive, (
        password,
        salt,
      ), debugLabel: 'PasswordHash');
      var difference = 0;
      for (var i = 0; i < expected.length; i++) {
        difference |= expected[i] ^ actual[i];
      }
      return difference == 0;
    } on FormatException {
      return false;
    }
  }

  static Future<List<int>> _derive((String, List<int>) input) async {
    final key = await _algorithm.deriveKeyFromPassword(
      password: input.$1,
      nonce: input.$2,
    );
    return key.extractBytes();
  }
}
