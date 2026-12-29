import 'package:flutter/material.dart';

import '../../models/attendance.dart';
import '../../services/report_service.dart';
import '../../widgets/stat_card.dart';

/// How many times each state appears in [records] (FR35).
class AttendanceSummaryView extends StatelessWidget {
  const AttendanceSummaryView({
    super.key,
    required this.records,
    required this.showPercentages,
  });
  final List<AttendanceRecord> records;
  final bool showPercentages;

  String _percent(double value) => '\u2066${value.toStringAsFixed(2)}%\u2069';

  @override
  Widget build(BuildContext context) {
    final summary = AttendanceSummary(records);
    final rates = showPercentages ? attendancePercentages(records) : null;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final status in AttendanceStatus.values)
          StatCard(
            key: Key('count-${status.name}'),
            label: status.label,
            value: '${summary.count(status)}',
          ),
        if (rates != null) ...[
          StatCard(
            key: const Key('percent-attendance'),
            label: 'نسبة الحضور',
            value: _percent(rates.attendance),
          ),
          StatCard(
            key: const Key('percent-absence'),
            label: 'نسبة الغياب',
            value: _percent(rates.absence),
          ),
        ] else if (showPercentages)
          const Text('لا تتوفر بيانات كافية لحساب النسب.'),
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
