import 'package:flutter/material.dart';

import '../../models/attendance.dart';
import '../../services/report_service.dart';
import '../../widgets/stat_card.dart';

/// Counts, and the two percentages when [showPercentages] is true, meaning the
/// records belong to one student in one subject (FR29, FR35).
class AttendanceSummaryView extends StatelessWidget {
  const AttendanceSummaryView({
    super.key,
    required this.records,
    this.showPercentages = false,
  });
  final List<AttendanceRecord> records;
  final bool showPercentages;

  static String _percent(double? value) =>
      value == null ? '—' : '\u2066${value.toStringAsFixed(1)}%\u2069';

  @override
  Widget build(BuildContext context) {
    final summary = AttendanceSummary(records);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final status in AttendanceStatus.values)
              StatCard(
                key: Key('count-${status.name}'),
                label: status.label,
                value: '${summary.count(status)}',
              ),
            if (showPercentages) ...[
              StatCard(
                key: const Key('percent-attendance'),
                label: 'نسبة الحضور',
                value: _percent(summary.attendancePercent),
              ),
              StatCard(
                key: const Key('percent-absence'),
                label: 'نسبة الغياب',
                value: _percent(summary.absencePercent),
              ),
            ],
          ],
        ),
        if (showPercentages)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              'النسب لا تحتسب المحاضرات التي بعذر، والتأخر يعد حضوراً.',
            ),
          ),
      ],
    );
  }
}

/// One student's report in one subject, opened from the absence ranking.
class StudentReportScreen extends StatelessWidget {
  const StudentReportScreen({
    super.key,
    required this.records,
    required this.onBack,
  });
  final List<AttendanceRecord> records;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) onBack();
    },
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_rounded),
            label: const Text('العودة إلى التقرير'),
          ),
        ),
        if (records.isEmpty)
          const Text('لا توجد سجلات.')
        else ...[
          Text(
            records.first.studentName,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text('الرقم الجامعي: ${records.first.studentNumber}'),
          Text(records.first.lecture.subject),
          const SizedBox(height: 16),
          AttendanceSummaryView(records: records, showPercentages: true),
          for (final record in records)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(record.lecture.when),
              trailing: Text(record.status.label),
            ),
        ],
      ],
    ),
  );
}
