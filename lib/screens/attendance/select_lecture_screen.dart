import 'package:flutter/material.dart';

import '../../models/attendance.dart';
import '../../services/attendance_service.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import 'take_attendance_screen.dart';

/// First step of taking attendance: choose the lecture (FR23).
class SelectLectureScreen extends StatefulWidget {
  const SelectLectureScreen({super.key, required this.auth});
  final AuthService auth;

  @override
  State<SelectLectureScreen> createState() => _SelectLectureScreenState();
}

class _SelectLectureScreenState extends State<SelectLectureScreen> {
  List<LectureInfo>? _lectures;
  LectureInfo? _selected;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final lectures = await AttendanceService(widget.auth).lectures();
      if (mounted) setState(() => _lectures = lectures);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selected;
    if (selected != null) {
      return TakeAttendanceScreen(
        key: ValueKey(selected.id),
        auth: widget.auth,
        lecture: selected,
        onBack: () => setState(() => _selected = null),
      );
    }
    final lectures = _lectures;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PageHeading('اختر المحاضرة'),
        const SizedBox(height: 8),
        if (_failed) ...[
          const Text('تعذر تحميل المحاضرات.'),
          TextButton(onPressed: _load, child: const Text('إعادة المحاولة')),
        ] else if (lectures == null)
          const Center(
            child: CircularProgressIndicator(
              semanticsLabel: 'جارٍ تحميل المحاضرات',
            ),
          )
        else if (lectures.isEmpty)
          const Text('لا توجد محاضرات لتسجيل حضورها.')
        else
          for (final lecture in lectures)
            ListTile(
              key: Key('lecture-${lecture.id}'),
              contentPadding: EdgeInsets.zero,
              enabled: !lecture.cancelled,
              title: Text(lecture.title),
              subtitle: Text(
                [
                  lecture.when,
                  ?lecture.topic,
                  if (lecture.cancelled) 'ملغاة',
                ].join(' · '),
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => setState(() => _selected = lecture),
            ),
      ],
    );
  }
}
