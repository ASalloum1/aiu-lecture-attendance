import 'package:flutter/material.dart';

import '../models/student.dart';

class StudentCard extends StatelessWidget {
  const StudentCard({super.key, required this.student});
  final Student student;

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
    ],
  );
}
