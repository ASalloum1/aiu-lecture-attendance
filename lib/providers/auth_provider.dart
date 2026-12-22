import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../models/user.dart';
import '../services/auth_service.dart';

/// Owns the active session. Account operations recheck it after hashing.
class AuthProvider extends ChangeNotifier {
  AuthProvider(Database database) {
    service = AuthService(database, () => _currentUser);
  }

  late final AuthService service;
  User? _currentUser;
  User? get currentUser => _currentUser;

  // A logout or another login invalidates a pending authentication.
  int _revision = 0;

  Future<bool> login(String username, String password) async {
    final revision = ++_revision;
    _currentUser = null;
    try {
      final user = await service.authenticate(username, password);
      if (revision != _revision) return false;
      _currentUser = user;
      return user != null;
    } finally {
      if (revision == _revision) notifyListeners();
    }
  }

  void logout() {
    _revision++;
    _currentUser = null;
    notifyListeners();
  }
}
