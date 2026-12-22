import 'package:sqflite/sqflite.dart';

import '../models/student.dart';

class StudentDao {
  StudentDao(this.database);
  final Database database;

  Future<List<Student>> list() async {
    final rows = await database.query(
      'students',
      orderBy: 'full_name, student_number',
    );
    return rows.map(Student.fromRow).toList();
  }

  Future<void> insert(Student student) => database.transaction((txn) async {
    final number = student.number.trim();
    final existing = await txn.query(
      'students',
      columns: ['id'],
      where: 'student_number = ?',
      whereArgs: [number],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      throw const StudentException('الرقم الجامعي مستخدم بالفعل');
    }
    final email = student.email;
    if (email != null && email.isNotEmpty) {
      final addresses = await txn.query(
        'students',
        columns: ['email'],
        where: 'email IS NOT NULL',
      );
      final key = email.toLowerCase();
      if (addresses.any(
        (row) => (row['email'] as String).toLowerCase() == key,
      )) {
        throw const StudentException('البريد الإلكتروني مستخدم بالفعل');
      }
    }
    await txn.insert('students', {
      'student_number': number,
      'full_name': student.name.trim(),
      'email': email == '' ? null : email,
      'phone': student.phone,
      'department': student.department,
      'enrollment_year': student.year,
    });
  });
}
