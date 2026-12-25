import 'section.dart';
import 'student.dart';

/// Each active registration links one student to the selected section.
class Enrollment {
  const Enrollment(this.studentId, this.student);
  final int studentId;
  final Student student;

  factory Enrollment.fromRow(Map<String, Object?> row) =>
      Enrollment(row['student_id'] as int, Student.fromRow(row));
}

typedef EnrollmentData = ({
  List<Section> sections,
  Map<int, Student> students,
  List<Enrollment> roster,
});

class EnrollmentException implements Exception {
  const EnrollmentException(this.message);
  final String message;
}
