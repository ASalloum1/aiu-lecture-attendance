import 'package:sqflite/sqflite.dart';

import '../models/attendance.dart';
import '../models/subject.dart';

/// All SQL for attendance. [instructorUserId] limits results to the sections
/// taught by that instructor; null means every section.
class AttendanceDao {
  AttendanceDao(this.database);
  final DatabaseExecutor database;

  static const _lectureColumns = '''
    l.id AS lecture_id, l.lecture_date, l.start_time, l.end_time, l.topic,
    l.status AS lecture_status, sec.section_number,
    sub.id AS subject_id, sub.subject_name, sub.subject_code''';

  // A lecture belongs to a section, which has a subject and an instructor.
  static const _lectureJoins = '''
    JOIN sections sec ON sec.id = l.section_id
    JOIN subjects sub ON sub.id = sec.subject_id
    JOIN instructors i ON i.id = sec.instructor_id''';

  Future<List<LectureInfo>> lectures({
    int? instructorUserId,
    int? lectureId,
  }) async {
    final filters = [
      if (instructorUserId != null) 'i.user_id = ?',
      if (lectureId != null) 'l.id = ?',
    ];
    final rows = await database.rawQuery(
      '''
      SELECT $_lectureColumns FROM lectures l $_lectureJoins
      ${filters.isEmpty ? '' : 'WHERE ${filters.join(' AND ')}'}
      ORDER BY l.lecture_date DESC, l.start_time DESC
      ''',
      [?instructorUserId, ?lectureId],
    );
    return rows.map(LectureInfo.fromRow).toList();
  }

  /// Students registered in the lecture's section, plus anyone who already has
  /// a saved state. LEFT JOIN keeps students with no attendance yet.
  Future<List<RosterEntry>> roster(int lectureId) async {
    final rows = await database.rawQuery(
      '''
      SELECT s.id AS student_id, s.full_name, s.student_number,
        a.attendance_status
      FROM lectures l
      JOIN enrollments e ON e.section_id = l.section_id
      JOIN students s ON s.id = e.student_id
      LEFT JOIN attendance a ON a.lecture_id = l.id AND a.student_id = s.id
      WHERE l.id = ?
        AND ((e.status = 'active' AND s.is_active = 1) OR a.id IS NOT NULL)
      ORDER BY s.full_name, s.student_number
      ''',
      [lectureId],
    );
    return rows.map(RosterEntry.fromRow).toList();
  }

  /// Include the code because different subjects may share a name.
  Future<Map<int, String>> subjects() async {
    final rows = await database.rawQuery('''
      SELECT id AS subject_id, subject_name, subject_code
      FROM subjects ORDER BY subject_name, subject_code
    ''');
    return {
      for (final subject in rows.map(Subject.fromRow))
        subject.id: subject.label,
    };
  }

  /// Saved attendance, newest lecture first. [studentId] limits it to one
  /// student.
  Future<List<AttendanceRecord>> records({
    int? instructorUserId,
    int? studentId,
  }) async {
    final filters = [
      if (instructorUserId != null) 'i.user_id = ?',
      if (studentId != null) 's.id = ?',
    ];
    final rows = await database.rawQuery(
      '''
      SELECT $_lectureColumns, s.id AS student_id, s.full_name,
        s.student_number, a.attendance_status
      FROM attendance a
      JOIN lectures l ON l.id = a.lecture_id
      JOIN students s ON s.id = a.student_id
      $_lectureJoins
      ${filters.isEmpty ? '' : 'WHERE ${filters.join(' AND ')}'}
      ORDER BY l.lecture_date DESC, l.start_time DESC, s.full_name
      ''',
      [?instructorUserId, ?studentId],
    );
    return rows.map(AttendanceRecord.fromRow).toList();
  }

  /// Updates the student's row for this lecture, or inserts it the first time,
  /// so there is never a second row. (Older Android has no SQL "upsert".)
  Future<void> save({
    required int lectureId,
    required int studentId,
    required AttendanceStatus status,
    required int recordedBy,
  }) async {
    final changed = await database.rawUpdate(
      '''
      UPDATE attendance
      SET attendance_status = ?, recorded_by = ?, recorded_at = CURRENT_TIMESTAMP
      WHERE lecture_id = ? AND student_id = ?
      ''',
      [status.name, recordedBy, lectureId, studentId],
    );
    if (changed == 0) {
      await database.insert('attendance', {
        'lecture_id': lectureId,
        'student_id': studentId,
        'attendance_status': status.name,
        'recorded_by': recordedBy,
      });
    }
  }
}
