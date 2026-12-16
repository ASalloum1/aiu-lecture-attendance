import '../config/app_destination.dart';
import '../database/student_dao.dart';
import '../models/student.dart';
import 'account_validation.dart';
import 'auth_service.dart';

class StudentService {
  StudentService(this.auth);
  final AuthService auth;
  StudentDao get _dao {
    final user = auth.currentUser;
    if (user == null || !AppDestination.students.allows(user.role)) {
      throw const StudentException('ليس لديك صلاحية لإدارة الطلاب.');
    }
    return StudentDao(auth.database);
  }

  Future<List<Student>> list() async => _dao.list();
  static String? number(String? value) =>
      value == null || value.trim().isEmpty ? 'أدخل الرقم الجامعي' : null;
  Future<void> add(Student student) async {
    final dao = _dao;
    final error =
        number(student.number) ??
        AccountValidation.fullName(student.name) ??
        AccountValidation.email(student.email);
    if (error != null) throw StudentException(error);
    await dao.insert(student);
  }
}
