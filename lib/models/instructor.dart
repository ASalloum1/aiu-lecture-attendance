/// The instructor record and its linked account have different IDs.
class Instructor {
  const Instructor({
    required this.id,
    required this.fullName,
    required this.username,
    this.employeeNumber,
    this.specialization,
  });

  final int id;
  final String fullName;
  final String username;
  final String? employeeNumber, specialization;

  String get label => '$fullName ($username)';

  factory Instructor.fromRow(Map<String, Object?> row) => Instructor(
    id: row['instructor_id'] as int,
    fullName: row['full_name'] as String,
    username: row['username'] as String,
    employeeNumber: row['employee_number'] as String?,
    specialization: row['specialization'] as String?,
  );
}

/// Saved instructors, and the instructor accounts not linked to one yet
/// (account id to its label).
typedef InstructorData = ({
  List<Instructor> instructors,
  Map<int, String> accounts,
});

/// A rule was broken; [message] is shown to the user in Arabic.
class InstructorException implements Exception {
  const InstructorException(this.message);
  final String message;
}
