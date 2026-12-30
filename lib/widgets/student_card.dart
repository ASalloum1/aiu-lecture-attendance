import 'package:flutter/material.dart';

import '../models/student.dart';

class StudentCard extends StatelessWidget {
  const StudentCard({super.key, required this.student, this.onOpen});
  final Student student;

  /// Opens the student's details. The details page itself passes nothing.
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Divider(height: 24),
      Text(student.name, style: Theme.of(context).textTheme.titleMedium),
      Text('الرقم الجامعي: ${student.number}'),
      if (student.department != null) Text('القسم: ${student.department}'),
      if (student.year != null) Text('سنة الالتحاق: ${student.year}'),
      if (student.email != null)
        Text('البريد الإلكتروني: \u2066${student.email}\u2069'),
      if (student.phone != null) Text('الهاتف: \u2066${student.phone}\u2069'),
      if (!student.isActive)
        Text(
          'الحالة: معطّل',
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
      if (onOpen != null)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            key: Key('student-open-${student.number}'),
            onPressed: onOpen,
            icon: const Icon(Icons.badge_outlined),
            label: const Text('عرض التفاصيل'),
          ),
        ),
    ],
  );
}
