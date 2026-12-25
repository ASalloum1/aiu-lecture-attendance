import 'package:flutter/material.dart';

import '../../models/attendance.dart';
import '../../services/auth_service.dart';
import '../../services/report_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/date_helpers.dart';
import '../../widgets/option_field.dart';
import '../../widgets/period_filter.dart';
import 'student_report_screen.dart';

/// Reports by subject, student and period (FR29, FR34, FR35).
class AttendanceReportScreen extends StatefulWidget {
  const AttendanceReportScreen({super.key, required this.auth});
  final AuthService auth;

  @override
  State<AttendanceReportScreen> createState() => _AttendanceReportScreenState();
}

class _AttendanceReportScreenState extends State<AttendanceReportScreen> {
  List<AttendanceRecord>? _records;
  int? _subject, _student, _opened;
  DateTime? _from, _to;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final records = await ReportService(widget.auth).records();
      if (mounted) setState(() => _records = records);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final records = _records;
    if (_failed) {
      return TextButton(
        onPressed: _load,
        child: const Text('تعذر تحميل التقارير. اضغط لإعادة المحاولة.'),
      );
    }
    if (records == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final inSubject = [
      for (final r in records)
        if ((_subject == null || r.lecture.subjectId == _subject) &&
            inPeriod(r.lecture.date, _from, _to))
          r,
    ];
    if (_opened != null) {
      return StudentReportScreen(
        records: [
          for (final r in inSubject)
            if (r.studentId == _opened) r,
        ],
        onBack: () => setState(() => _opened = null),
      );
    }
    final shown = [
      for (final r in inSubject)
        if (_student == null || r.studentId == _student) r,
    ];
    final ranking = rankAbsences(inSubject);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OptionField(
          name: 'report-subject',
          label: 'المادة',
          options: {
            for (final r in records) r.lecture.subjectId: r.lecture.subject,
          },
          value: _subject,
          onChanged: (value) => setState(() => _subject = value),
        ),
        const SizedBox(height: 12),
        OptionField(
          name: 'report-student',
          label: 'الطالب',
          options: {
            for (final r in records)
              r.studentId: '${r.studentName} (${r.studentNumber})',
          },
          value: _student,
          onChanged: (value) => setState(() => _student = value),
        ),
        const SizedBox(height: 12),
        PeriodFilter(
          from: _from,
          to: _to,
          onChanged: (from, to) => setState(() {
            _from = from;
            _to = to;
          }),
        ),
        const Divider(height: 32),
        const PageHeading('تقرير الحضور'),
        const SizedBox(height: 8),
        if (shown.isEmpty)
          const Text('لا توجد سجلات حضور مطابقة.')
        else ...[
          AttendanceSummaryView(
            records: shown,
            showPercentages: _student != null && _subject != null,
          ),
          if (_student == null || _subject == null)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('اختر مادة وطالباً لعرض نسبة الحضور والغياب.'),
            ),
        ],
        const Divider(height: 32),
        const PageHeading('الأكثر غياباً'),
        const SizedBox(height: 8),
        if (_subject == null)
          const Text('اختر مادة لعرض ترتيب الغياب.')
        else if (ranking.isEmpty)
          const Text('لا يوجد غياب مسجل.')
        else
          for (final student in ranking)
            ListTile(
              key: Key('absent-${student.studentId}'),
              contentPadding: EdgeInsets.zero,
              title: Text(student.name),
              subtitle: Text('الرقم الجامعي: ${student.number}'),
              trailing: Text('غياب: ${student.count}'),
              onTap: () => setState(() => _opened = student.studentId),
            ),
      ],
    );
  }
}
