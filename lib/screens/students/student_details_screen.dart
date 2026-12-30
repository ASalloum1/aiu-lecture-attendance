import 'package:flutter/material.dart';

import '../../models/student.dart';
import '../../providers/student_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/attendance_status_chip.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/student_card.dart';

/// A student's data, registered subjects and attendance (FR10), with the
/// actions that change the student (FR8, FR9).
class StudentDetailsScreen extends StatefulWidget {
  const StudentDetailsScreen({
    super.key,
    required this.provider,
    required this.student,
    required this.onEdit,
    required this.onBack,
    required this.onDeleted,
    this.message,
  });
  final StudentProvider provider;
  final Student student;
  final VoidCallback onEdit, onBack, onDeleted;
  final String? message;

  @override
  State<StudentDetailsScreen> createState() => _StudentDetailsScreenState();
}

class _StudentDetailsScreenState extends State<StudentDetailsScreen> {
  StudentDetails? _details;
  bool _failed = false;
  bool _busy = false;
  String? _error;

  int get _id => widget.student.id!;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final details = await widget.provider.details(_id);
      if (mounted) setState(() => _details = details);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  /// Runs one change and shows its error here. Returns true when it worked.
  Future<bool> _run(Future<void> Function() change) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    String? error;
    try {
      await change();
    } on StudentException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'تعذر تنفيذ العملية. حاول مرة أخرى.';
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _error = error;
      });
    }
    return error == null;
  }

  Future<void> _delete() async {
    // A successful delete removes this page, so keep the callback first.
    final onDeleted = widget.onDeleted;
    final confirmed = await confirmAction(
      context,
      title: 'حذف الطالب',
      message: 'حذف ${widget.student.name} نهائياً؟ لا يمكن التراجع.',
    );
    if (!confirmed || !mounted) return;
    if (await _run(() => widget.provider.delete(_id))) onDeleted();
  }

  Future<void> _toggleActive() async {
    final activate = !widget.student.isActive;
    final confirmed = await confirmAction(
      context,
      title: activate ? 'تفعيل الطالب' : 'تعطيل الطالب',
      message: activate
          ? 'سيظهر ${widget.student.name} مجدداً عند التسجيل والحضور.'
          : 'لن تتمكّن من تسجيل ${widget.student.name} في شعبة جديدة أو إضافة حضور جديد له. تبقى سجلات الحضور السابقة متاحة.',
    );
    if (!confirmed || !mounted) return;
    await _run(() => widget.provider.setActive(_id, active: activate));
  }

  @override
  Widget build(BuildContext context) {
    final student = widget.student;
    final notice = _error ?? widget.message;
    return PopScope(
      // The phone's Back button closes this view, but never in mid-change.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_busy) widget.onBack();
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: const Key('student-back'),
              onPressed: _busy ? null : widget.onBack,
              icon: const Icon(Icons.arrow_back_rounded),
              label: const Text('العودة إلى الطلاب'),
            ),
          ),
          const PageHeading('تفاصيل الطالب'),
          StudentCard(student: student),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                key: const Key('student-edit'),
                onPressed: _busy ? null : widget.onEdit,
                icon: const Icon(Icons.edit_outlined),
                label: const Text('تعديل'),
              ),
              TextButton.icon(
                key: const Key('student-active'),
                onPressed: _busy ? null : _toggleActive,
                icon: Icon(
                  student.isActive
                      ? Icons.person_off_outlined
                      : Icons.person_outline,
                ),
                label: Text(student.isActive ? 'تعطيل' : 'تفعيل'),
              ),
              TextButton.icon(
                key: const Key('student-delete'),
                onPressed: _busy ? null : _delete,
                icon: const Icon(Icons.delete_outline_rounded),
                label: const Text('حذف'),
              ),
            ],
          ),
          if (notice != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  notice,
                  style: _error == null
                      ? null
                      : TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ),
          const Divider(height: 32),
          ..._records(context),
        ],
      ),
    );
  }

  List<Widget> _records(BuildContext context) {
    if (_failed) {
      return [
        TextButton(
          onPressed: _load,
          child: const Text('تعذر تحميل سجل الطالب. اضغط لإعادة المحاولة.'),
        ),
      ];
    }
    final details = _details;
    if (details == null) {
      return const [
        Center(
          child: CircularProgressIndicator(
            semanticsLabel: 'جارٍ تحميل سجل الطالب',
          ),
        ),
      ];
    }
    return [
      const PageHeading('المواد المسجل فيها'),
      if (details.sections.isEmpty) const Text('لا توجد مواد مسجلة.'),
      for (final section in details.sections)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('${section.subject.label} · الشعبة ${section.number}'),
          // Isolate year ranges so RTL text does not reverse their endpoints.
          subtitle: Text(
            '${section.instructor.label} · ${section.semester} · \u2066${section.academicYear}\u2069',
          ),
        ),
      const Divider(height: 32),
      const PageHeading('سجل الحضور'),
      if (details.records.isEmpty) const Text('لا يوجد حضور محفوظ.'),
      for (final record in details.records)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(record.lecture.title),
          subtitle: Text(
            record.lecture.cancelled
                ? '${record.lecture.when} · ملغاة'
                : record.lecture.when,
          ),
          trailing: AttendanceStatusChip(status: record.status),
        ),
    ];
  }
}
