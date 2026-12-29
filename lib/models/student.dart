class Student {
  const Student({
    this.id,
    required this.number,
    required this.name,
    this.email,
    this.phone,
    this.department,
    this.year,
    this.isActive = true,
  });

  /// Null until the student has been saved.
  final int? id;
  final String number, name;
  final String? email, phone, department;
  final int? year;
  final bool isActive;
  factory Student.fromRow(Map<String, Object?> row) => Student(
    id: row['id'] as int?,
    number: row['student_number'] as String,
    name: row['full_name'] as String,
    email: row['email'] as String?,
    phone: row['phone'] as String?,
    department: row['department'] as String?,
    year: row['enrollment_year'] as int?,
    // Rows that do not select the flag count as active.
    isActive: row['is_active'] != 0,
  );
}

class StudentException implements Exception {
  const StudentException(this.message);
  final String message;
}
