import '../database/attendance_dao.dart';
import '../models/attendance.dart';
import '../models/user.dart';
import '../utils/constants.dart';
import 'auth_service.dart';

/// How many times each state appears, and the two percentages.
class AttendanceSummary {
  AttendanceSummary(Iterable<AttendanceRecord> records) {
    for (final record in records) {
      _counts[record.status] = count(record.status) + 1;
    }
  }
  final Map<AttendanceStatus, int> _counts = {};

  int count(AttendanceStatus status) => _counts[status] ?? 0;

  // Percentage rule (change it here only): excused lectures are left out,
  // and arriving late still counts as attending.
  int get _counted =>
      count(AttendanceStatus.present) +
      count(AttendanceStatus.late) +
      count(AttendanceStatus.absent);

  double? _percent(int part) => _counted == 0 ? null : part * 100 / _counted;

  double? get attendancePercent =>
      _percent(count(AttendanceStatus.present) + count(AttendanceStatus.late));
  double? get absencePercent => _percent(count(AttendanceStatus.absent));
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

  /// Saved attendance that counts: cancelled lectures are left out of every
  /// report. History still shows their records.
  Future<List<AttendanceRecord>> records() async {
    final user = auth.currentUser;
    if (user == null || !AppDestination.reports.allows(user.role)) {
      throw const AttendanceException('ليس لديك صلاحية لعرض التقارير.');
    }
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
