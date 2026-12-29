import 'package:sqflite/sqflite.dart';

import '../models/lecture.dart';
import '../models/subject.dart';
import '../services/auth_service.dart';
import '../utils/constants.dart';
import '../utils/validators.dart';

/// Reads and saves subjects (FR13).
class SubjectDao {
  SubjectDao(this.auth);
  final AuthService auth;

  void _authorize() {
    final user = auth.currentUser;
    if (user == null || !AppDestination.subjects.allows(user.role)) {
      throw const SubjectException('ليس لديك صلاحية لإدارة المواد.');
    }
  }

  Future<List<Subject>> list() => auth.database.transaction(_read);

  Future<List<Subject>> _read(Transaction txn) async {
    _authorize();
    final rows = await txn.rawQuery('''
      SELECT id AS subject_id, subject_code, subject_name, credit_hours,
        department
      FROM subjects ORDER BY subject_name, subject_code
    ''');
    return rows.map(Subject.fromRow).toList();
  }

  /// Adds a subject, or updates the one with [id]. Returns the new list.
  Future<List<Subject>> save({
    int? id,
    required String code,
    required String name,
    required String creditHours,
    String department = '',
  }) => auth.database.transaction((txn) async {
    _authorize();
    final error =
        Validators.subjectCode(code) ??
        Validators.subjectName(name) ??
        Validators.creditHours(creditHours);
    if (error != null) throw SubjectException(error);

    // cs101 and CS101 are the same code to a reader, so ignore letter case.
    // Ids start at 1, so 0 matches no subject when this one is new.
    final duplicate = await txn.query(
      'subjects',
      columns: ['id'],
      where: 'lower(subject_code) = lower(?) AND id <> ?',
      whereArgs: [LectureInput.normalize(code), id ?? 0],
      limit: 1,
    );
    if (duplicate.isNotEmpty) {
      throw const SubjectException('رمز المادة مستخدم بالفعل.');
    }
    _authorize();
    final values = {
      'subject_code': LectureInput.normalize(code),
      'subject_name': name.trim(),
      'department': department.trim().isEmpty ? null : department.trim(),
      'credit_hours': int.parse(LectureInput.normalize(creditHours)),
    };
    if (id == null) {
      await txn.insert('subjects', values);
    } else {
      final changed = await txn.update(
        'subjects',
        values,
        where: 'id = ?',
        whereArgs: [id],
      );
      if (changed != 1) throw const SubjectException('المادة غير موجودة.');
    }
    return _read(txn);
  });
}
