import '../database/attendance_dao.dart';
import '../models/attendance.dart';
import '../models/user.dart';
import '../utils/constants.dart';
import '../utils/date_helpers.dart';
import 'auth_service.dart';

/// The rules around attendance: who may see or change it, and when.
class AttendanceService {
  AttendanceService(this.auth);
  final AuthService auth;

  User _require(AppDestination page) {
    final user = auth.currentUser;
    if (user == null || !page.allows(user.role)) {
      throw const AttendanceException('ليس لديك صلاحية لهذه العملية.');
    }
    return user;
  }

  /// Stops a save whose user logged out while it was waiting or writing.
  void _checkSession(User user) {
    if (auth.currentUser != user) {
      throw const AttendanceException('انتهت الجلسة. لم يتم حفظ الحضور.');
    }
  }

  /// An instructor only reaches their own lectures.
  int? _scope(User user) => user.role == UserRole.instructor ? user.id : null;

  Future<List<LectureInfo>> lectures() {
    final user = _require(AppDestination.attendance);
    return AttendanceDao(auth.database)
        .lectures(instructorUserId: _scope(user));
  }

  /// Lectures and saved records for the history screen.
  Future<({List<LectureInfo> lectures, List<AttendanceRecord> records})>
  history() {
    final user = _require(AppDestination.history);
    return auth.database.transaction((txn) async {
      final dao = AttendanceDao(txn);
      return (
        lectures: await dao.lectures(instructorUserId: _scope(user)),
        records: await dao.records(instructorUserId: _scope(user)),
      );
    });
  }

  /// FR22: the lecture must exist, be yours, not be cancelled, and its day
  /// must have come.
  Future<void> _checkLecture(
    AttendanceDao dao,
    User user,
    int lectureId,
  ) async {
    final found = await dao.lectures(
      instructorUserId: _scope(user),
      lectureId: lectureId,
    );
    if (found.isEmpty) {
      throw const AttendanceException(
        'المحاضرة غير موجودة أو ليست من محاضراتك.',
      );
    }
    if (found.single.cancelled) {
      throw const AttendanceException('لا يمكن تسجيل الحضور لمحاضرة ملغاة.');
    }
    if (found.single.date.compareTo(isoDate(DateTime.now())) > 0) {
      throw const AttendanceException('لا يمكن تسجيل الحضور قبل يوم المحاضرة.');
    }
  }

  Future<List<RosterEntry>> roster(int lectureId) {
    final user = _require(AppDestination.attendance);
    return auth.database.transaction((txn) async {
      final dao = AttendanceDao(txn);
      await _checkLecture(dao, user, lectureId);
      return dao.roster(lectureId);
    });
  }

  /// Saves or corrects states. One transaction: all are saved, or none.
  /// The database may be busy, so the session is checked again when the
  /// transaction starts and after the last row.
  Future<void> save(int lectureId, Map<int, AttendanceStatus> states) {
    final user = _require(AppDestination.attendance);
    if (states.isEmpty) {
      throw const AttendanceException('لا يوجد طلاب لحفظ حضورهم.');
    }
    return auth.database.transaction((txn) async {
      _checkSession(user);
      final dao = AttendanceDao(txn);
      await _checkLecture(dao, user, lectureId);
      final registered = {
        for (final entry in await dao.roster(lectureId)) entry.studentId,
      };
      if (!registered.containsAll(states.keys)) {
        throw const AttendanceException(
          'تغيرت قائمة طلاب الشعبة. أعد فتح المحاضرة.',
        );
      }
      for (final MapEntry(key: studentId, value: status) in states.entries) {
        await dao.save(
          lectureId: lectureId,
          studentId: studentId,
          status: status,
          recordedBy: user.id,
        );
      }
      _checkSession(user);
    });
  }
}
