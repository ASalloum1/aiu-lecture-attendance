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
  bool get alreadySaved => roster.any((entry) => entry.status != null);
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
      await _read();
    } on AttendanceException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'تعذر تحميل طلاب المحاضرة.';
    } finally {
      loading = false;
      _changed();
    }
  }

  Future<void> _read() async {
    roster = await _service.roster(lecture.id);
    states
      ..clear()
      ..addAll({
        for (final entry in roster)
          if (entry.status != null) entry.studentId: entry.status!,
      });
  }

  /// Ignored while saving or loading: the reload would undo the change.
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
      await _read();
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
