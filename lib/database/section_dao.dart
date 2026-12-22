import 'package:sqflite/sqflite.dart';

import '../models/instructor.dart';
import '../models/section.dart';
import '../models/subject.dart';
import '../services/auth_service.dart';
import '../utils/constants.dart';

typedef SectionData = ({
  Map<int, String> subjects,
  Map<int, String> instructors,
  List<Section> sections,
});

class SectionException implements Exception {
  const SectionException(this.message);
  final String message;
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
    final sections = await txn.rawQuery('''
      SELECT s.id, s.subject_id, s.instructor_id,
        s.section_number, s.semester, s.academic_year, m.subject_name, m.subject_code, u.full_name, u.username
      FROM sections s JOIN subjects m ON m.id=s.subject_id
      JOIN instructors i ON i.id=s.instructor_id JOIN users u ON u.id=i.user_id
      ORDER BY s.id DESC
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
      sections: sections.map(Section.fromRow).toList(),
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
    _authorize();
    try {
      await txn.insert('sections', {
        'subject_id': subject,
        'instructor_id': instructor,
        'section_number': number.trim(),
        'semester': semester.trim(),
        'academic_year': year.trim(),
      });
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw const SectionException(
          'هذه الشعبة مسجلة مسبقاً لهذه المادة والفترة الدراسية.',
        );
      }
      rethrow;
    }
    return _read(txn);
  });
}
