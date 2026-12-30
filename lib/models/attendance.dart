import '../utils/date_helpers.dart';
import 'subject.dart';

/// The four states allowed by the attendance table, with their Arabic names.
enum AttendanceStatus {
  present('حاضر'),
  absent('غائب'),
  late('متأخر'),
  excused('بعذر');

  const AttendanceStatus(this.label);
  final String label;
}

/// A lecture joined with its section and subject, ready to be listed.
class LectureInfo {
  const LectureInfo({
    required this.id,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.status,
    required this.subjectId,
    required this.subject,
    required this.section,
    this.topic,
  });
  final int id, subjectId;
  final String date, startTime, endTime, status, subject, section;
  final String? topic;

  bool get cancelled => status == 'cancelled';
  bool get isFuture => date.compareTo(isoDate(DateTime.now())) > 0;
  String get title => '$subject · الشعبة $section';

  // The isolate marks keep date and time in order inside right-to-left text.
  String get when => '\u2066$date  $startTime - $endTime\u2069';

  factory LectureInfo.fromRow(Map<String, Object?> row) => LectureInfo(
    id: row['lecture_id'] as int,
    date: row['lecture_date'] as String,
    startTime: row['start_time'] as String,
    endTime: row['end_time'] as String,
    status: row['lecture_status'] as String,
    topic: row['topic'] as String?,
    subjectId: row['subject_id'] as int,
    subject: Subject.fromRow(row).label,
    section: row['section_number'] as String,
  );
}

/// One student of a lecture. [status] is null until attendance is saved.
class RosterEntry {
  const RosterEntry({
    required this.studentId,
    required this.name,
    required this.number,
    this.status,
  });
  final int studentId;
  final String name, number;
  final AttendanceStatus? status;

  factory RosterEntry.fromRow(Map<String, Object?> row) => RosterEntry(
    studentId: row['student_id'] as int,
    name: row['full_name'] as String,
    number: row['student_number'] as String,
    status: AttendanceStatus.values.asNameMap()[row['attendance_status']],
  );
}

/// One saved attendance row together with its student and lecture.
class AttendanceRecord {
  const AttendanceRecord({
    required this.studentId,
    required this.studentName,
    required this.studentNumber,
    required this.status,
    required this.lecture,
  });
  final int studentId;
  final String studentName, studentNumber;
  final AttendanceStatus status;
  final LectureInfo lecture;

  factory AttendanceRecord.fromRow(Map<String, Object?> row) =>
      AttendanceRecord(
        studentId: row['student_id'] as int,
        studentName: row['full_name'] as String,
        studentNumber: row['student_number'] as String,
        status: AttendanceStatus.values.byName(
          row['attendance_status'] as String,
        ),
        lecture: LectureInfo.fromRow(row),
      );
}

/// A rule was broken; [message] is shown to the user in Arabic.
class AttendanceException implements Exception {
  const AttendanceException(this.message);
  final String message;
}
