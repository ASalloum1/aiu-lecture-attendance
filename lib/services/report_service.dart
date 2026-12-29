import '../database/attendance_dao.dart';
import '../models/attendance.dart';
import '../models/lecture.dart';
import '../models/user.dart';
import '../utils/constants.dart';
import 'auth_service.dart';

/// How many times each state appears.
class AttendanceSummary {
  AttendanceSummary(Iterable<AttendanceRecord> records) {
    for (final record in records) {
      _counts[record.status] = count(record.status) + 1;
    }
  }
  final Map<AttendanceStatus, int> _counts = {};

  int count(AttendanceStatus status) => _counts[status] ?? 0;
}

/// FR29, decision C2. The report query has already excluded cancelled lectures.
({double attendance, double absence})? attendancePercentages(
  Iterable<AttendanceRecord> records,
) {
  int minutes(String time) =>
      int.parse(time.substring(0, 2)) * 60 + int.parse(time.substring(3));

  var attended = 0;
  var missed = 0;
  for (final record in records) {
    final lecture = record.lecture;
    final start = lecture.startTime;
    final end = lecture.endTime;
    if (LectureInput.timeError(start) != null ||
        LectureInput.timeError(end, start: start) != null) {
      return null;
    }
    final duration =
        minutes(LectureInput.normalize(end)) -
        minutes(LectureInput.normalize(start));
    switch (record.status) {
      case AttendanceStatus.present || AttendanceStatus.late:
        attended += duration;
      case AttendanceStatus.absent || AttendanceStatus.excused:
        missed += duration;
    }
  }
  final total = attended + missed;
  if (total == 0) return null;
  return (attendance: attended * 100 / total, absence: missed * 100 / total);
}

/// A student and their number of absences, for the ranking report.
typedef Absences = ({int studentId, String name, String number, int count});

/// Students with at least one absence, most absent first (FR34).
List<Absences> rankAbsences(Iterable<AttendanceRecord> records) {
  final byStudent = <int, Absences>{};
  for (final r in records) {
    if (r.status != AttendanceStatus.absent) continue;
    byStudent[r.studentId] = (
      studentId: r.studentId,
      name: r.studentName,
      number: r.studentNumber,
      count: (byStudent[r.studentId]?.count ?? 0) + 1,
    );
  }
  return byStudent.values.toList()..sort(
    (a, b) => b.count != a.count
        ? b.count.compareTo(a.count)
        : a.name.compareTo(b.name),
  );
}

/// The figures on the home page (FR36 and the dashboard description).
typedef DashboardData = ({
  int students,
  int subjects,
  int sections,
  int lectures,
  int records,
  List<LectureInfo> today,
});

class ReportService {
  ReportService(this.auth);
  final AuthService auth;

  void _requireReports() {
    final user = auth.currentUser;
    if (user == null || !AppDestination.reports.allows(user.role)) {
      throw const AttendanceException('ليس لديك صلاحية لعرض التقارير.');
    }
  }

  /// Choices for the subject filter, even subjects with no attendance yet.
  Future<Map<int, String>> subjects() async {
    _requireReports();
    return AttendanceDao(auth.database).subjects();
  }

  /// Saved attendance that counts: cancelled lectures are left out of every
  /// report. History still shows their records.
  Future<List<AttendanceRecord>> records() async {
    _requireReports();
    return [
      for (final record in await AttendanceDao(auth.database).records())
        if (!record.lecture.cancelled) record,
    ];
  }

  Future<DashboardData> dashboard(String todayDate) {
    final user = auth.currentUser;
    if (user == null) {
      throw const AttendanceException('يرجى تسجيل الدخول.');
    }
    return auth.database.transaction((txn) async {
      Future<int> total(String table) async =>
          (await txn.rawQuery('SELECT COUNT(*) AS n FROM $table')).single['n']
              as int;
      final lectures = await AttendanceDao(txn).lectures(
        instructorUserId: user.role == UserRole.instructor ? user.id : null,
      );
      return (
        students: await total('students'),
        subjects: await total('subjects'),
        sections: await total('sections'),
        lectures: await total('lectures'),
        records: await total('attendance'),
        today: [
          for (final lecture in lectures)
            if (lecture.date == todayDate && !lecture.cancelled) lecture,
        ],
      );
    });
  }
}
