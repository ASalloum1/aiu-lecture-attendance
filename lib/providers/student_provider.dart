import 'package:flutter/foundation.dart';

import '../database/student_dao.dart';
import '../models/student.dart';
import '../services/auth_service.dart';
import '../utils/constants.dart';
import '../utils/validators.dart';

class StudentProvider extends ChangeNotifier {
  StudentProvider(this._auth);
  final AuthService _auth;
  List<Student> _students = [];
  String _query = '';
  bool _loading = false;
  bool _failed = false;
  bool _disposed = false;

  bool get loading => _loading;
  bool get failed => _failed;
  bool get empty => _students.isEmpty;
  Iterable<Student> get matches => _students.where(
    (student) =>
        student.name.toLowerCase().contains(_query) ||
        student.number.toLowerCase().contains(_query),
  );

  StudentDao get _dao {
    final user = _auth.currentUser;
    if (user == null || !AppDestination.students.allows(user.role)) {
      throw const StudentException('ليس لديك صلاحية لإدارة الطلاب.');
    }
    return StudentDao(_auth.database);
  }

  void search(String value) {
    _query = value.trim().toLowerCase();
    notifyListeners();
  }

  Future<void> load() async {
    _loading = true;
    _failed = false;
    notifyListeners();
    try {
      _students = await _dao.list();
    } catch (_) {
      _failed = true;
    } finally {
      _loading = false;
      if (!_disposed) notifyListeners();
    }
  }

  static String? number(String? value) =>
      Validators.requiredText(value, 'الرقم الجامعي');

  Future<void> add(Student student) async {
    final dao = _dao;
    final error =
        number(student.number) ??
        Validators.fullName(student.name) ??
        Validators.email(student.email);
    if (error != null) throw StudentException(error);
    await dao.insert(student);
    if (!_disposed) await load();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
