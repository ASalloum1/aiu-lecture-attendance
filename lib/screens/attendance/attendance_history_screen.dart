import 'package:flutter/material.dart';

import '../../models/attendance.dart';
import '../../models/lecture.dart';
import '../../services/attendance_service.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/date_helpers.dart';
import '../../widgets/attendance_status_chip.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/search_field.dart';

/// Saved attendance with search, filters and correction
/// (FR27, FR28, FR31-FR33).
class AttendanceHistoryScreen extends StatefulWidget {
  const AttendanceHistoryScreen({super.key, required this.auth});
  final AuthService auth;

  @override
  State<AttendanceHistoryScreen> createState() =>
      _AttendanceHistoryScreenState();
}

class _AttendanceHistoryScreenState extends State<AttendanceHistoryScreen> {
  late final _service = AttendanceService(widget.auth);
  final _search = TextEditingController();
  List<LectureInfo> _lectures = [];
  List<AttendanceRecord>? _records;
  int? _subject, _lecture;
  AttendanceStatus? _status;
  Period _period = allDates;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final data = await _service.history();
      if (!mounted) return;
      setState(() {
        _lectures = data.lectures;
        _records = data.records;
        _error = null;
      });
    } catch (_) {
      if (mounted) setState(() => _error = 'تعذر تحميل سجل الحضور.');
    }
  }

  bool _lectureMatches(LectureInfo lecture) =>
      (_subject == null || lecture.subjectId == _subject) &&
      (_lecture == null || lecture.id == _lecture) &&
      inPeriod(lecture.date, _period);

  /// Part of a name is enough, but a number must be complete: searching 1001
  /// must not show student 10010.
  bool _matches(AttendanceRecord record) {
    final query = _search.text.trim().toLowerCase();
    return _lectureMatches(record.lecture) &&
        (_status == null || record.status == _status) &&
        (record.studentName.toLowerCase().contains(query) ||
            LectureInput.normalize(record.studentNumber).toLowerCase() ==
                LectureInput.normalize(query));
  }

  /// FR27: pick the new state, confirm, then save over the same row.
  Future<void> _correct(AttendanceRecord record) async {
    // Stops the search box from taking focus back when the dialogs close.
    FocusManager.instance.primaryFocus?.unfocus();
    final status = await showDialog<AttendanceStatus>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('تعديل حالة ${record.studentName}'),
        children: [
          for (final status in AttendanceStatus.values)
            SimpleDialogOption(
              key: Key('correct-${status.name}'),
              onPressed: () => Navigator.of(context).pop(status),
              child: Text(status.label),
            ),
        ],
      ),
    );
    if (status == null || status == record.status || !mounted) return;
    final confirmed = await confirmAction(
      context,
      title: 'تأكيد التعديل',
      message: 'تغيير الحالة من ${record.status.label} إلى ${status.label}؟',
    );
    if (!confirmed || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    var message = 'تم تعديل الحضور.';
    try {
      await _service.save(record.lecture.id, {record.studentId: status});
      await _load();
    } on AttendanceException catch (e) {
      message = e.message;
    } catch (_) {
      message = 'تعذر تعديل الحضور. حاول مرة أخرى.';
    }
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final records = _records;
    if (_error != null) {
      return TextButton(
        onPressed: _load,
        child: Text('$_error اضغط لإعادة المحاولة.'),
      );
    }
    if (records == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final shown = records.where(_matches).toList();
    final subjects = {
      for (final lecture in _lectures) lecture.subjectId: lecture.subject,
    };
    final lectures = {
      for (final lecture in _lectures)
        if (_subject == null || lecture.subjectId == _subject)
          lecture.id: '${lecture.title} · ${lecture.when}',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Without this the keyboard comes back after every date, list or dialog.
        TapRegion(
          onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
          child: SearchField(
            fieldKey: const Key('history-search'),
            label: 'البحث باسم الطالب أو رقمه الجامعي كاملاً',
            controller: _search,
            onChanged: (_) => setState(() {}),
          ),
        ),
        const SizedBox(height: 12),
        OptionField(
          name: 'history-subject',
          label: 'المادة',
          options: subjects,
          value: _subject,
          onChanged: (value) => setState(() {
            _subject = value;
            _lecture = null;
          }),
        ),
        const SizedBox(height: 12),
        OptionField(
          name: 'history-lecture',
          label: 'المحاضرة',
          options: lectures,
          value: _lecture,
          onChanged: (value) => setState(() => _lecture = value),
        ),
        const SizedBox(height: 12),
        OptionField(
          name: 'history-status',
          label: 'الحالة',
          options: {
            for (final status in AttendanceStatus.values) status: status.label,
          },
          value: _status,
          onChanged: (value) => setState(() => _status = value),
        ),
        const SizedBox(height: 12),
        PeriodFilter(
          period: _period,
          onChanged: (value) => setState(() => _period = value),
        ),
        // FR32: choosing a subject also lists its lectures.
        if (_subject != null) ...[
          const Divider(height: 32),
          const PageHeading('محاضرات المادة'),
          for (final lecture in _lectures.where(_lectureMatches))
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(lecture.title),
              subtitle: Text(
                lecture.cancelled ? '${lecture.when} · ملغاة' : lecture.when,
              ),
            ),
        ],
        const Divider(height: 32),
        PageHeading('السجلات (${shown.length})'),
        if (records.isEmpty)
          const Text('لا يوجد حضور محفوظ بعد.')
        else if (shown.isEmpty)
          const Text('لا توجد نتائج مطابقة.'),
        for (final record in shown) ...[
          const Divider(height: 24),
          Text(
            record.studentName,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Text('الرقم الجامعي: ${record.studentNumber}'),
          Text(record.lecture.title),
          Text(record.lecture.when),
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AttendanceStatusChip(status: record.status),
              if (!record.lecture.cancelled)
                TextButton.icon(
                  key: Key('correct-${record.lecture.id}-${record.studentId}'),
                  onPressed: () => _correct(record),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('تعديل'),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
