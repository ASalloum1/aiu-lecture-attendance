/// A subject, as shown in lists and when selecting or reopening a section.
class Subject {
  const Subject({
    required this.id,
    required this.name,
    required this.code,
    this.creditHours,
    this.department,
  });

  final int id;
  final String name;
  final String code;

  /// Null when the query did not ask for it.
  final int? creditHours;
  final String? department;

  String get label => '$name ($code)';

  factory Subject.fromRow(Map<String, Object?> row) => Subject(
    id: row['subject_id'] as int,
    name: row['subject_name'] as String,
    code: row['subject_code'] as String,
    creditHours: row['credit_hours'] as int?,
    department: row['department'] as String?,
  );
}

/// A rule was broken; [message] is shown to the user in Arabic.
class SubjectException implements Exception {
  const SubjectException(this.message);
  final String message;
}
