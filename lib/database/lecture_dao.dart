import 'package:sqflite/sqflite.dart';

import '../models/lecture.dart';
import '../models/section.dart';
import '../models/user.dart';
import '../services/auth_service.dart';
import '../utils/constants.dart';

class LectureDao {
  LectureDao(this.auth);
  final AuthService auth;

  User _user({bool creating = false}) {
    final user = auth.currentUser;
    if (user == null ||
        !AppDestination.lectures.allows(user.role) ||
        (creating && user.role == UserRole.instructor)) {
      throw const LectureException('ليس لديك صلاحية لهذا الإجراء.');
    }
    return user;
  }

  Future<Schedule> load() => auth.database.transaction(_read);

  Future<Schedule> _read(Transaction txn) async {
    final user = _user();
    final own = user.role == UserRole.instructor;
    final rows = await txn.rawQuery(
      '''
      SELECT s.id, s.subject_id, s.instructor_id, s.section_number,
        s.semester, s.academic_year, m.subject_name, m.subject_code,
        u.full_name, u.username, u.is_active AS teacher_active,
        m.is_active AS subject_active, u.user_type
      FROM sections s JOIN subjects m ON m.id=s.subject_id
      JOIN instructors i ON i.id=s.instructor_id JOIN users u ON u.id=i.user_id
      ${own ? 'WHERE i.user_id = ?' : ''}
      ORDER BY m.subject_name, s.section_number
    ''',
      [if (own) user.id],
    );
    final sections = {
      for (final row in rows) row['id'] as int: Section.fromRow(row),
    };
    final lectures = await txn.rawQuery(
      '''
      SELECT l.* FROM lectures l JOIN sections s ON s.id=l.section_id
      JOIN instructors i ON i.id=s.instructor_id
      ${own ? 'WHERE i.user_id = ?' : ''}
      ORDER BY l.lecture_date, l.start_time, l.id
    ''',
      [if (own) user.id],
    );
    return (
      sections: [
        for (final row in rows)
          if (row['teacher_active'] == 1 &&
              row['subject_active'] == 1 &&
              row['user_type'] == 'instructor')
            sections[row['id']]!,
      ],
      lectures: [
        for (final row in lectures)
          Lecture(
            id: row['id'] as int,
            section: sections[row['section_id']]!,
            date: row['lecture_date'] as String,
            start: row['start_time'] as String,
            end: row['end_time'] as String,
            topic: row['topic'] as String?,
            status: row['status'] as String,
          ),
      ],
    );
  }

  Future<Schedule> create({
    required int sectionId,
    required String date,
    required String start,
    required String end,
    required String topic,
  }) => auth.database.transaction((txn) async {
    final user = _user(creating: true);
    final error =
        LectureInput.dateError(date) ??
        LectureInput.timeError(start) ??
        LectureInput.timeError(end, start: start);
    if (error != null) throw LectureException(error);
    final valid = await txn.rawQuery(
      '''
        SELECT 1 FROM sections s JOIN subjects m ON m.id=s.subject_id
        JOIN instructors i ON i.id=s.instructor_id JOIN users u ON u.id=i.user_id
        WHERE s.id=? AND m.is_active=1 AND u.is_active=1 AND u.user_type='instructor'
      ''',
      [sectionId],
    );
    if (valid.isEmpty) {
      throw const LectureException('الشعبة غير متاحة. اختر شعبة أخرى.');
    }
    final day = LectureInput.normalize(date);
    final from = LectureInput.normalize(start);
    final to = LectureInput.normalize(end);
    final duplicate = await txn.query(
      'lectures',
      columns: ['id'],
      where: "section_id=? AND lecture_date=? AND start_time=? AND end_time=? AND status <> 'cancelled'",
      whereArgs: [sectionId, day, from, to],
      limit: 1,
    );
    if (duplicate.isNotEmpty) {
      throw const LectureException('هذه المحاضرة مسجلة مسبقاً.');
    }
    if (_user(creating: true) != user) {
      throw const LectureException('انتهت الجلسة.');
    }
    await txn.insert('lectures', {
      'section_id': sectionId,
      'lecture_date': day,
      'start_time': from,
      'end_time': to,
      'topic': topic.trim().isEmpty ? null : topic.trim(),
      'status': 'scheduled',
    });
    return _read(txn);
  });
}
