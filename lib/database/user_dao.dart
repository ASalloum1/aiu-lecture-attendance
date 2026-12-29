import 'package:sqflite/sqflite.dart';

import '../models/instructor.dart';
import '../models/lecture.dart';
import '../models/user.dart';
import '../services/auth_service.dart';
import '../utils/constants.dart';

class UserDao {
  UserDao(this.database);
  final Database database;

  Future<Map<String, Object?>?> findActiveByUsername(String username) async {
    final rows = await database.query(
      'users',
      where: 'username = ? AND is_active = 1',
      whereArgs: [username],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.single;
  }

  Future<bool> changePassword(int userId, String passwordHash) async =>
      await database.update(
        'users',
        {'password_hash': passwordHash},
        where: 'id = ? AND is_active = 1',
        whereArgs: [userId],
      ) ==
      1;

  Future<void> createAccount({
    required String username,
    required String fullName,
    required String passwordHash,
    required String email,
    required UserRole role,
  }) => database.transaction((txn) async {
    // Compare in Dart: SQLite's lower() changes only English letters.
    final users = await txn.query('users', columns: ['username', 'email']);
    bool used(String column, String value) => users.any(
      (row) => (row[column] as String?)?.toLowerCase() == value.toLowerCase(),
    );
    if (used('username', username)) {
      throw const AccountCreationException('اسم المستخدم مستخدم بالفعل');
    }
    if (email.isNotEmpty && used('email', email)) {
      throw const AccountCreationException('البريد الإلكتروني مستخدم بالفعل');
    }
    await txn.insert('users', {
      'username': username,
      'full_name': fullName,
      'password_hash': passwordHash,
      'email': email.isEmpty ? null : email,
      'user_type': role.name,
    });
  });
}

/// Reads and saves instructors (FR12). An instructor extends a user account,
/// and the PDF's file list has no separate instructor DAO, so it lives here.
class InstructorDao {
  InstructorDao(this.auth);
  final AuthService auth;

  void _authorize() {
    final user = auth.currentUser;
    if (user == null || !AppDestination.instructors.allows(user.role)) {
      throw const InstructorException('ليس لديك صلاحية لإدارة المدرسين.');
    }
  }

  Future<InstructorData> load() => auth.database.transaction(_read);

  Future<InstructorData> _read(Transaction txn) async {
    _authorize();
    final instructors = await txn.rawQuery('''
      SELECT i.id AS instructor_id, i.employee_number, i.specialization,
        u.full_name, u.username
      FROM instructors i JOIN users u ON u.id = i.user_id
      ORDER BY u.full_name, u.username
    ''');
    final accounts = await txn.rawQuery('''
      SELECT id, full_name, username FROM users
      WHERE user_type = 'instructor' AND is_active = 1
        AND id NOT IN (SELECT user_id FROM instructors)
      ORDER BY full_name, username
    ''');
    return (
      instructors: instructors.map(Instructor.fromRow).toList(),
      accounts: {
        for (final row in accounts)
          row['id'] as int: '${row['full_name']} (${row['username']})',
      },
    );
  }

  /// Links the account [userId] to a new instructor record.
  Future<InstructorData> add({
    required int userId,
    required String employeeNumber,
    required String specialization,
  }) => auth.database.transaction((txn) async {
    if (!(await _read(txn)).accounts.containsKey(userId)) {
      throw const InstructorException('الحساب غير متاح أو مرتبط بمدرس آخر.');
    }
    await _checkNumber(txn, employeeNumber);
    _authorize();
    await txn.insert('instructors', {
      'user_id': userId,
      ..._values(employeeNumber, specialization),
    });
    return _read(txn);
  });

  /// Edits the instructor's own fields. The linked account never changes.
  Future<InstructorData> update({
    required int id,
    required String employeeNumber,
    required String specialization,
  }) => auth.database.transaction((txn) async {
    _authorize();
    await _checkNumber(txn, employeeNumber, id: id);
    _authorize();
    final changed = await txn.update(
      'instructors',
      _values(employeeNumber, specialization),
      where: 'id = ?',
      whereArgs: [id],
    );
    if (changed != 1) throw const InstructorException('المدرس غير موجود.');
    return _read(txn);
  });

  /// Empty optional values are stored as NULL, so two instructors without an
  /// employee number do not break its UNIQUE rule.
  Map<String, Object?> _values(String employeeNumber, String specialization) {
    String? clean(String value) => value.trim().isEmpty ? null : value.trim();
    return {
      'employee_number': clean(LectureInput.normalize(employeeNumber)),
      'specialization': clean(specialization),
    };
  }

  Future<void> _checkNumber(Transaction txn, String number, {int? id}) async {
    // Ids start at 1, so 0 matches nobody when the instructor is new.
    final used = await txn.query(
      'instructors',
      columns: ['id'],
      where: 'employee_number = ? AND id <> ?',
      whereArgs: [LectureInput.normalize(number), id ?? 0],
      limit: 1,
    );
    if (used.isNotEmpty) {
      throw const InstructorException('الرقم الوظيفي مستخدم بالفعل.');
    }
  }
}
