/// Subject information shown when selecting or reopening a section.
class Subject {
  const Subject({required this.id, required this.name, required this.code});

  final int id;
  final String name;
  final String code;

  String get label => '$name ($code)';

  factory Subject.fromRow(Map<String, Object?> row) => Subject(
    id: row['subject_id'] as int,
    name: row['subject_name'] as String,
    code: row['subject_code'] as String,
  );
}
