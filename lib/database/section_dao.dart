import 'package:sqflite/sqflite.dart';

import '../models/enrollment.dart';
import '../models/instructor.dart';
import '../models/lecture.dart';
import '../models/student.dart';
import '../models/section.dart';
import '../models/subject.dart';
import '../services/auth_service.dart';
import '../utils/constants.dart';
import '../utils/validators.dart';

typedef SectionData = ({
  Map<int, String> subjects,
  Map<int, String> instructors,
  List<Section> sections,
});

class SectionException implements Exception {
  const SectionException(this.message);
  final String message;
}

Future<List<Section>> _sections(Transaction txn) async {
  final sections = await txn.rawQuery('''
      SELECT s.id, s.subject_id, s.instructor_id,
        s.section_number, s.semester, s.academic_year, m.subject_name, m.subject_code, u.full_name, u.username
      FROM sections s JOIN subjects m ON m.id=s.subject_id
      JOIN instructors i ON i.id=s.instructor_id JOIN users u ON u.id=i.user_id
      ORDER BY s.id DESC
      ''');
  return sections.map(Section.fromRow).toList();
}

class SectionDao {
  SectionDao(this.auth);
  final AuthService auth;

  void _authorize() {
    final user = auth.currentUser;
    if (user == null || !AppDestination.sections.allows(user.role)) {
      throw const SectionException('ليس لديك صلاحية لإدارة الشعب.');
    }
  }

  Future<SectionData> load() => auth.database.transaction(_read);

  Future<SectionData> _read(Transaction txn) async {
    _authorize();
    final subjects = await txn.rawQuery(
      'SELECT id AS subject_id, subject_name, subject_code FROM subjects WHERE is_active = 1 ORDER BY subject_name',
    );
    final instructors = await txn.rawQuery('''
      SELECT i.id AS instructor_id, u.full_name, u.username FROM instructors i JOIN users u ON u.id=i.user_id
      WHERE u.is_active=1 AND u.user_type='instructor' ORDER BY u.full_name, u.username
      ''');
    return (
      subjects: {
        for (final subject in subjects.map(Subject.fromRow))
          subject.id: subject.label,
      },
      instructors: {
        for (final instructor in instructors.map(Instructor.fromRow))
          instructor.id: instructor.label,
      },
      sections: await _sections(txn),
    );
  }

  Future<SectionData> create({
    required int subject,
    required int instructor,
    required String number,
    required String semester,
    required String year,
  }) => auth.database.transaction((txn) async {
    _authorize();
    if ([number, semester, year].any((value) => value.trim().isEmpty)) {
      throw const SectionException('أكمل بيانات الشعبة.');
    }
    final yearError = Validators.academicYear(year);
    if (yearError != null) throw SectionException(yearError);
    final valid = await txn.rawQuery(
      '''
      SELECT 1 FROM subjects m CROSS JOIN instructors i JOIN users u ON u.id=i.user_id
      WHERE m.id=? AND m.is_active=1 AND i.id=? AND u.is_active=1 AND u.user_type='instructor'
      ''',
      [subject, instructor],
    );
    if (valid.isEmpty) {
      throw const SectionException('تحقق من المادة والمدرس ثم أعد المحاولة.');
    }
    final sectionNumber = LectureInput.normalize(number);
    String yearKey(String value) =>
        LectureInput.normalize(value).replaceAll('/', '-');
    final academicYear = yearKey(year);
    final existing = await txn.query(
      'sections',
      columns: ['section_number', 'academic_year'],
      where: 'subject_id = ? AND semester = ?',
      whereArgs: [subject, semester.trim()],
    );
    const duplicate = SectionException(
      'هذه الشعبة مسجلة مسبقاً لهذه المادة والفترة الدراسية.',
    );
    if (existing.any(
      (row) =>
          LectureInput.normalize(row['section_number'] as String) ==
              sectionNumber &&
          yearKey(row['academic_year'] as String) == academicYear,
    )) {
      throw duplicate;
    }
    _authorize();
    try {
      await txn.insert('sections', {
        'subject_id': subject,
        'instructor_id': instructor,
        // One form for Arabic and English digits, so ١ and 1 are one section.
        'section_number': sectionNumber,
        'semester': semester.trim(),
        'academic_year': academicYear,
      });
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw duplicate;
      }
      rethrow;
    }
    return _read(txn);
  });
}

class EnrollmentDao {
  EnrollmentDao(this.auth);
  final AuthService auth;

  void _authorize() {
    final user = auth.currentUser;
    if (user == null || !AppDestination.enrollments.allows(user.role)) {
      throw const EnrollmentException('ليس لديك صلاحية لإدارة التسجيل.');
    }
  }

  Future<EnrollmentData> load(int? sectionId) =>
      auth.database.transaction((txn) => _read(txn, sectionId));

  Future<EnrollmentData> _read(Transaction txn, int? sectionId) async {
    _authorize();
    final students = await txn.query(
      'students',
      columns: ['id', 'student_number', 'full_name'],
      where: 'is_active = 1',
      orderBy: 'full_name, student_number',
    );
    final roster = await txn.rawQuery(
      '''
      SELECT e.student_id, s.student_number, s.full_name
      FROM enrollments e JOIN students s ON s.id = e.student_id
      WHERE e.section_id = ? AND e.status = 'active'
      ORDER BY s.full_name, s.student_number
    ''',
      [sectionId],
    );
    return (
      sections: await _sections(txn),
      students: {
        for (final row in students) row['id'] as int: Student.fromRow(row),
      },
      roster: roster.map(Enrollment.fromRow).toList(),
    );
  }

  Future<EnrollmentData> enroll(int sectionId, int studentId) =>
      auth.database.transaction((txn) async {
        _authorize();
        if ((await txn.query(
          'sections',
          columns: ['id'],
          where: 'id = ?',
          whereArgs: [sectionId],
        )).isEmpty) {
          throw const EnrollmentException('الشعبة غير متاحة للتسجيل.');
        }
        if ((await txn.query(
          'students',
          columns: ['id'],
          where: 'id = ? AND is_active = 1',
          whereArgs: [studentId],
        )).isEmpty) {
          throw const EnrollmentException('الطالب غير متاح للتسجيل.');
        }
        final existing = await txn.query(
          'enrollments',
          columns: ['id', 'status'],
          where: 'section_id = ? AND student_id = ?',
          whereArgs: [sectionId, studentId],
        );
        _authorize();
        if (existing.isEmpty) {
          await txn.insert('enrollments', {
            'section_id': sectionId,
            'student_id': studentId,
          });
        } else if (existing.single['status'] == 'withdrawn') {
          await txn.rawUpdate(
            "UPDATE enrollments SET status = 'active', enrolled_at = CURRENT_TIMESTAMP WHERE id = ?",
            [existing.single['id']],
          );
        } else {
          throw const EnrollmentException('الطالب مسجل بالفعل في هذه الشعبة.');
        }
        return _read(txn, sectionId);
      });

  Future<EnrollmentData> withdraw(int sectionId, int studentId) =>
      auth.database.transaction((txn) async {
        _authorize();
        final count = await txn.update(
          'enrollments',
          {'status': 'withdrawn'},
          where: "section_id = ? AND student_id = ? AND status = 'active'",
          whereArgs: [sectionId, studentId],
        );
        if (count != 1) {
          throw const EnrollmentException(
            'لا يوجد تسجيل نشط لهذا الطالب في الشعبة.',
          );
        }
        return _read(txn, sectionId);
      });
}
