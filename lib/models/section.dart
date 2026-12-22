import 'instructor.dart';
import 'subject.dart';

class Section {
  const Section({
    required this.id,
    required this.subject,
    required this.instructor,
    required this.number,
    required this.semester,
    required this.academicYear,
  });

  final int id;
  final Subject subject;
  final Instructor instructor;
  final String number;
  final String semester;
  final String academicYear;

  factory Section.fromRow(Map<String, Object?> row) => Section(
    id: row['id'] as int,
    subject: Subject.fromRow(row),
    instructor: Instructor.fromRow(row),
    number: row['section_number'] as String,
    semester: row['semester'] as String,
    academicYear: row['academic_year'] as String,
  );
}
