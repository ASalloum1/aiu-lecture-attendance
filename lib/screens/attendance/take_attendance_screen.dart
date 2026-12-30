import 'package:flutter/material.dart';

import '../../models/attendance.dart';
import '../../providers/attendance_provider.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/attendance_status_chip.dart';

/// Mark every student of one lecture and save (FR24-FR27, FR30).
class TakeAttendanceScreen extends StatefulWidget {
  const TakeAttendanceScreen({
    super.key,
    required this.auth,
    required this.lecture,
    required this.onBack,
  });
  final AuthService auth;
  final LectureInfo lecture;
  final VoidCallback onBack;

  @override
  State<TakeAttendanceScreen> createState() => _TakeAttendanceScreenState();
}

class _TakeAttendanceScreenState extends State<TakeAttendanceScreen> {
  late final AttendanceProvider _attendance;

  @override
  void initState() {
    super.initState();
    _attendance = AttendanceProvider(widget.auth, widget.lecture)..load();
  }

  @override
  void dispose() {
    _attendance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    // The phone's back button returns to the lecture list.
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) widget.onBack();
    },
    child: ListenableBuilder(
      listenable: _attendance,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: widget.onBack,
              icon: const Icon(Icons.arrow_back_rounded),
              label: const Text('كل المحاضرات'),
            ),
          ),
          PageHeading(widget.lecture.title),
          Text(widget.lecture.when),
          const SizedBox(height: 8),
          if (_attendance.loading)
            const Center(
              child: CircularProgressIndicator(
                semanticsLabel: 'جارٍ تحميل الطلاب',
              ),
            )
          else ...[
            if (_attendance.roster.isEmpty && _attendance.error == null)
              const Text('لا يوجد طلاب مسجلون في هذه الشعبة.'),
            if (widget.lecture.isFuture && _attendance.error == null)
              const Text('لا يمكن تسجيل الحضور قبل يوم المحاضرة.')
            else if (_attendance.alreadySaved)
              const Text('الحضور محفوظ لهذه المحاضرة ويمكنك تعديله.'),
            for (final entry in _attendance.roster) ...[
              const Divider(height: 24),
              Text(entry.name, style: Theme.of(context).textTheme.titleMedium),
              Text('الرقم الجامعي: ${entry.number}'),
              const SizedBox(height: 4),
              AttendanceStatusPicker(
                studentId: entry.studentId,
                value: _attendance.states[entry.studentId],
                onChanged: _attendance.saving || widget.lecture.isFuture
                    ? null
                    : (status) => _attendance.mark(entry.studentId, status),
              ),
            ],
          ],
          if (_attendance.error != null)
            _message(_attendance.error!, Theme.of(context).colorScheme.error),
          if (_attendance.success != null)
            _message(
              _attendance.success!,
              Theme.of(context).colorScheme.primary,
            ),
          if (_attendance.roster.isNotEmpty && !widget.lecture.isFuture)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: FilledButton.icon(
                key: const Key('attendance-save'),
                onPressed: _attendance.saving || _attendance.loading
                    ? null
                    : _attendance.save,
                icon: const Icon(Icons.save_outlined),
                label: Text(_attendance.saving ? 'جارٍ الحفظ…' : 'حفظ الحضور'),
              ),
            ),
        ],
      ),
    ),
  );

  Widget _message(String text, Color color) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Semantics(
      liveRegion: true,
      child: Text(text, style: TextStyle(color: color)),
    ),
  );
}
