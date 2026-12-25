import 'package:flutter/foundation.dart';

import '../database/lecture_dao.dart';
import '../models/lecture.dart';
import '../models/user.dart';
import '../services/auth_service.dart';

class LectureProvider extends ChangeNotifier {
  LectureProvider(AuthService auth) : _dao = LectureDao(auth);
  final LectureDao _dao;
  Schedule? _schedule;
  bool _disposed = false;
  bool loading = true;
  String? day;
  int? subject, instructor;
  bool get canCreate => switch (_dao.auth.currentUser?.role) {
    UserRole.admin || UserRole.registrar => true,
    _ => false,
  };
  Schedule? get schedule => _schedule;
  Iterable<Lecture> get matches => _schedule!.lectures.where(
    (l) =>
        (day == null || l.date == day) &&
        (subject == null || l.section.subject.id == subject) &&
        (instructor == null || l.section.instructor.id == instructor),
  );

  void filter({String? day, int? subject, int? instructor}) {
    this.day = day;
    this.subject = subject;
    this.instructor = instructor;
    notifyListeners();
  }

  Future<void> load() async {
    loading = true;
    notifyListeners();
    try {
      _schedule = await _dao.load();
    } catch (_) {
      _schedule = null;
    } finally {
      loading = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> create({
    required int sectionId,
    required String date,
    required String start,
    required String end,
    required String topic,
  }) async {
    _schedule = await _dao.create(
      sectionId: sectionId,
      date: date,
      start: start,
      end: end,
      topic: topic,
    );
    if (!_disposed) filter();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
