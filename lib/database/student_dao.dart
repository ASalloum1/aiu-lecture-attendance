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
    Future<bool> exists(String condition, String value) async =>
        (await txn.query(
          'students',
          columns: ['id'],
          where: condition,
          whereArgs: [value],
          limit: 1,
        )).isNotEmpty;
    if (await exists('student_number = ?', student.number.trim())) {
      throw const StudentException('الرقم الجامعي مستخدم بالفعل');
    }
    final email = student.email;
    if (email != null &&
        email.isNotEmpty &&
        await exists('lower(email) = lower(?)', email)) {
      throw const StudentException('البريد الإلكتروني مستخدم بالفعل');
    }
    await txn.insert('students', {
      'student_number': student.number.trim(),
      'full_name': student.name.trim(),
      'email': email == '' ? null : email,
      'phone': student.phone,
      'department': student.department,
      'enrollment_year': student.year,
    });
  });
}
