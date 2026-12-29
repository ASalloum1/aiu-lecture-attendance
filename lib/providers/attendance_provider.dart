import 'package:flutter/foundation.dart';

import '../models/attendance.dart';
import '../services/attendance_service.dart';
import '../services/auth_service.dart';

/// State of the "take attendance" screen for one lecture. The screen rebuilds
/// every time notifyListeners() is called.
class AttendanceProvider extends ChangeNotifier {
  AttendanceProvider(AuthService auth, this.lecture)
    : _service = AttendanceService(auth);
  final AttendanceService _service;
  final LectureInfo lecture;

  List<RosterEntry> roster = [];
  final Map<int, AttendanceStatus> states = {};
  bool loading = false;
  bool saving = false;
  String? error;
  String? success;
  bool _disposed = false;

  /// True when this lecture already has saved attendance.
  bool alreadySaved = false;
  int get missing =>
      roster.where((entry) => !states.containsKey(entry.studentId)).length;

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  Future<void> load() async {
    loading = true;
    error = null;
    _changed();
    try {
      roster = await _service.roster(lecture.id);
      states
        ..clear()
        ..addAll({
          for (final entry in roster)
            if (entry.status != null) entry.studentId: entry.status!,
        });
      alreadySaved = states.isNotEmpty;
    } on AttendanceException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'تعذر تحميل طلاب المحاضرة.';
    } finally {
      loading = false;
      _changed();
    }
  }

  /// Keep the selection stable until the transaction finishes.
  void mark(int studentId, AttendanceStatus status) {
    if (saving || loading) return;
    states[studentId] = status;
    error = null;
    success = null;
    _changed();
  }

  /// Every student needs a state before anything is written.
  Future<void> save() async {
    success = null;
    if (missing > 0) {
      error = 'حدد حالة كل طالب (المتبقي: $missing).';
      return _changed();
    }
    saving = true;
    error = null;
    _changed();
    try {
      await _service.save(lecture.id, Map.of(states));
      // The transaction committed the selected states. A second read could
      // fail independently and incorrectly report a failed save.
      alreadySaved = true;
      success = 'تم حفظ الحضور بنجاح.';
    } on AttendanceException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'تعذر حفظ الحضور. حاول مرة أخرى.';
    } finally {
      saving = false;
      _changed();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
