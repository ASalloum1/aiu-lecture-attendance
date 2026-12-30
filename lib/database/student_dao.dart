import 'package:sqflite/sqflite.dart';

import '../models/lecture.dart';
import '../models/section.dart';
import '../models/student.dart';

class StudentDao {
  StudentDao(this.database, this._checkSession);
  final Database database;
  final void Function() _checkSession;

  Future<void> _write(Future<void> Function(Transaction) action) =>
      database.transaction((txn) async {
        _checkSession();
        await action(txn);
        _checkSession();
      });

  Future<List<Student>> list() async {
    final rows = await database.query(
      'students',
      orderBy: 'full_name, student_number',
    );
    return rows.map(Student.fromRow).toList();
  }

  /// Adds a new student, or updates the saved one when it has an id
  /// (FR6, FR8).
  Future<void> save(Student student) => _write((txn) async {
    // Ids start at 1, so 0 matches nobody when the student is new.
    final id = student.id ?? 0;
    // ١٠٠١ and 1001 are the same number, so store one form.
    final number = LectureInput.normalize(student.number);
    final existing = await txn.query(
      'students',
      columns: ['student_number', 'email'],
      where: 'id <> ?',
      whereArgs: [id],
    );
    // Older databases may still contain Arabic digits.
    if (existing.any(
      (row) =>
          LectureInput.normalize(row['student_number'] as String) == number,
    )) {
      throw const StudentException('الرقم الجامعي مستخدم بالفعل');
    }
    final email = student.email;
    if (email != null && email.isNotEmpty) {
      final key = email.toLowerCase();
      if (existing.any(
        (row) => (row['email'] as String?)?.toLowerCase() == key,
      )) {
        throw const StudentException('البريد الإلكتروني مستخدم بالفعل');
      }
    }
    final values = {
      'student_number': number,
      'full_name': student.name.trim(),
      'email': email == '' ? null : email,
      'phone': student.phone,
      'department': student.department,
      'enrollment_year': student.year,
    };
    if (student.id == null) {
      await txn.insert('students', values);
    } else {
      _found(
        await txn.update('students', values, where: 'id = ?', whereArgs: [id]),
      );
    }
  });

  /// FR9: only a student without enrollments or attendance can be deleted.
  Future<void> delete(int id) => _write((txn) async {
    final linked = await txn.rawQuery(
      '''
      SELECT 1 FROM enrollments WHERE student_id = ?
      UNION ALL SELECT 1 FROM attendance WHERE student_id = ?
      LIMIT 1
      ''',
      [id, id],
    );
    if (linked.isNotEmpty) {
      throw const StudentException(
        'لا يمكن حذف الطالب لارتباطه بسجلات. يمكنك تعطيله بدلاً من ذلك.',
      );
    }
    _found(await txn.delete('students', where: 'id = ?', whereArgs: [id]));
  });

  /// FR9: the student's records stay as they are; only the flag changes.
  Future<void> setActive(int id, {required bool active}) => _write((txn) async {
    _found(
      await txn.update(
        'students',
        {'is_active': active ? 1 : 0},
        where: 'id = ?',
        whereArgs: [id],
      ),
    );
  });

  /// FR10: the sections where the student is registered now.
  Future<List<Section>> sections(int studentId) async {
    final rows = await database.rawQuery(
      '''
      SELECT s.id, s.subject_id, s.instructor_id, s.section_number,
        s.semester, s.academic_year, m.subject_name, m.subject_code,
        u.full_name, u.username
      FROM enrollments e
      JOIN sections s ON s.id = e.section_id
      JOIN subjects m ON m.id = s.subject_id
      JOIN instructors i ON i.id = s.instructor_id
      JOIN users u ON u.id = i.user_id
      WHERE e.student_id = ? AND e.status = 'active'
      ORDER BY s.id DESC
      ''',
      [studentId],
    );
    return rows.map(Section.fromRow).toList();
  }

  void _found(int changedRows) {
    if (changedRows != 1) {
      throw const StudentException('الطالب غير موجود. حدّث القائمة.');
    }
  }
}
