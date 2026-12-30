import 'package:flutter/foundation.dart';

import '../database/attendance_dao.dart';
import '../database/student_dao.dart';
import '../models/attendance.dart';
import '../models/section.dart';
import '../models/student.dart';
import '../services/auth_service.dart';
import '../utils/constants.dart';
import '../utils/validators.dart';

/// What the details page shows next to the student's own data (FR10).
typedef StudentDetails = ({
  List<Section> sections,
  List<AttendanceRecord> records,
});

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
        searchText(student.name).contains(_query) ||
        searchText(student.number).contains(_query),
  );

  Student? byId(int? id) =>
      _students.where((student) => student.id == id).firstOrNull;

  StudentDao get _dao {
    final user = _auth.currentUser;
    if (user == null || !AppDestination.students.allows(user.role)) {
      throw const StudentException('ليس لديك صلاحية لإدارة الطلاب.');
    }
    return StudentDao(_auth.database, () {
      if (!identical(_auth.currentUser, user)) {
        throw const StudentException('انتهت الجلسة. لم يتم حفظ التغييرات.');
      }
    });
  }

  void search(String value) {
    _query = searchText(value);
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

  Future<StudentDetails> details(int id) async {
    final dao = _dao;
    return (
      sections: await dao.sections(id),
      records: await AttendanceDao(_auth.database).records(studentId: id),
    );
  }

  Future<void> save(Student student) async {
    final dao = _dao;
    final error =
        number(student.number) ??
        Validators.fullName(student.name) ??
        Validators.email(student.email) ??
        Validators.phone(student.phone);
    if (error != null) throw StudentException(error);
    await dao.save(student);
    if (!_disposed) await load();
  }

  Future<void> delete(int id) async {
    await _dao.delete(id);
    if (!_disposed) await load();
  }

  Future<void> setActive(int id, {required bool active}) async {
    await _dao.setActive(id, active: active);
    if (!_disposed) await load();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
