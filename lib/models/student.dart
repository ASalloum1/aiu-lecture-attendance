class Student {
  const Student({
    required this.number,
    required this.name,
    this.email,
    this.phone,
    this.department,
    this.year,
  });
  final String number, name;
  final String? email, phone, department;
  final int? year;
  factory Student.fromRow(Map<String, Object?> row) => Student(
    number: row['student_number'] as String,
    name: row['full_name'] as String,
    email: row['email'] as String?,
    phone: row['phone'] as String?,
    department: row['department'] as String?,
    year: row['enrollment_year'] as int?,
  );
}

class StudentException implements Exception {
  const StudentException(this.message);
  final String message;
}
