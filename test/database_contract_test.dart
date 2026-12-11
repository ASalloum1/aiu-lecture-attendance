import 'dart:io';

import 'package:aiu_lecture_attendance/database/database_helper.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  late Database db;
  setUpAll(() async {
    final directory = await Directory.systemTemp.createTemp('aiu-schema-');
    db = await DatabaseHelper.open(path: p.join(directory.path, 'test.db'));
  });
  tearDownAll(() => db.close());

  test('initializes the eight PDF tables and enables foreign keys', () async {
    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name != 'sqlite_sequence'",
    );
    expect(
      tables.map((row) => row['name']),
      unorderedEquals([
        'users',
        'students',
        'instructors',
        'subjects',
        'sections',
        'enrollments',
        'lectures',
        'attendance',
      ]),
    );
    expect((await db.rawQuery('PRAGMA foreign_keys')).single.values.single, 1);
  });

  test(
    'seeds four independently salted hashes without plaintext credentials',
    () async {
      final users = await db.query('users');
      expect(
        users.map((row) => row['username']),
        unorderedEquals(['admin', 'registrar', 'instructor', 'supervisor']),
      );
      final hashes = users
          .map((row) => row['password_hash'] as String)
          .toList();
      expect(hashes.toSet(), hasLength(4));
      for (final hash in hashes) {
        expect(hash, startsWith(r'pbkdf2-sha256$600000$'));
        expect(hash, isNot(const String.fromEnvironment('DEMO_PASSWORD')));
      }
    },
  );

  test('missing demo secret rejects creation of a new database', () async {
    final directory = await Directory.systemTemp.createTemp('aiu-no-secret-');
    await expectLater(
      DatabaseHelper.open(
        path: p.join(directory.path, 'test.db'),
        demoPassword: '',
      ),
      throwsStateError,
    );
  });

  // Literals below are transcribed from PDF pages 4-10, not generated from SQL.
  final requiredColumns = <String, List<String>>{
    'users': [
      'username',
      'password_hash',
      'full_name',
      'user_type',
      'is_active',
      'created_at',
    ],
    'students': ['student_number', 'full_name', 'is_active', 'created_at'],
    'instructors': ['user_id'],
    'subjects': ['subject_code', 'subject_name', 'credit_hours', 'is_active'],
    'sections': [
      'subject_id',
      'instructor_id',
      'section_number',
      'semester',
      'academic_year',
    ],
    'enrollments': ['student_id', 'section_id', 'enrolled_at', 'status'],
    'lectures': [
      'section_id',
      'lecture_date',
      'start_time',
      'end_time',
      'status',
      'created_at',
    ],
    'attendance': [
      'lecture_id',
      'student_id',
      'attendance_status',
      'recorded_at',
    ],
  };
  final columns = <String, String>{
    'users': 'id username password_hash full_name email user_type is_active created_at',
    'students': 'id student_number full_name email phone department enrollment_year is_active created_at',
    'instructors': 'id user_id employee_number specialization',
    'subjects':
        'id subject_code subject_name credit_hours department is_active',
    'sections':
        'id subject_id instructor_id section_number semester academic_year',
    'enrollments': 'id student_id section_id enrolled_at status',
    'lectures': 'id section_id lecture_date start_time end_time topic status created_at',
    'attendance': 'id lecture_id student_id attendance_status notes recorded_by recorded_at',
  };
  final integerColumns = {
    'id',
    'is_active',
    'enrollment_year',
    'user_id',
    'credit_hours',
    'subject_id',
    'instructor_id',
    'student_id',
    'section_id',
    'lecture_id',
    'recorded_by',
  };
  for (final table in columns.keys) {
    test(
      '$table has exactly the supplied columns, types, nullability and primary key',
      () async {
        final info = await db.rawQuery('PRAGMA table_info($table)');
        expect(info.map((c) => c['name']), columns[table]!.split(' '));
        expect(
          info.where((c) => c['notnull'] == 1).map((c) => c['name']),
          requiredColumns[table],
        );
        for (final c in info) {
          expect(
            c['type'],
            integerColumns.contains(c['name']) ? 'INTEGER' : 'TEXT',
          );
          expect(c['pk'], c['name'] == 'id' ? 1 : 0);
        }
        expect(
          (await db.rawQuery("SELECT sql FROM sqlite_master WHERE name = ?", [
            table,
          ])).single['sql'],
          contains('AUTOINCREMENT'),
        );
      },
    );
  }

  test('preserves all seven supplied indexes and their column order', () async {
    const indexes = {
      'idx_students_number': ['student_number'],
      'idx_subjects_code': ['subject_code'],
      'idx_sections_instructor': ['instructor_id'],
      'idx_enrollments_section': ['section_id', 'status'],
      'idx_lectures_section_date': ['section_id', 'lecture_date'],
      'idx_attendance_student': ['student_id', 'attendance_status'],
      'idx_attendance_lecture': ['lecture_id'],
    };
    for (final index in indexes.entries) {
      expect(
        (await db.rawQuery('PRAGMA index_info(${index.key})'))
            .map((c) => c['name']),
        index.value,
      );
    }
  });

  test('defaults, required values, unique keys, states and foreign-key actions hold in real SQLite', () async {
    final user = {
      'username': 'schema-user',
      'password_hash': 'fixture-hash',
      'full_name': 'مستخدم',
      'user_type': 'admin',
      'email': 'same@example.test',
    };
    final uid = await db.insert('users', user);
    final recorder = await db.insert('users', {
      ...user,
      'username': 'recorder',
    });
    final student = {
      'student_number': 'S1',
      'full_name': 'طالب',
      'email': 'same@example.test',
    };
    final sid = await db.insert('students', student);
    // C1 deliberately adds no SQL uniqueness, within either table or across them.
    await db.insert('students', {...student, 'student_number': 'S2'});
    final instructor = {'user_id': uid, 'employee_number': 'E1'};
    final iid = await db.insert('instructors', instructor);
    final subject = {'subject_code': 'MAP', 'subject_name': 'برمجة الموبايل'};
    final subjectId = await db.insert('subjects', subject);
    final section = {
      'subject_id': subjectId,
      'instructor_id': iid,
      'section_number': '1',
      'semester': 'الأول',
      'academic_year': '2026',
    };
    final sectionId = await db.insert('sections', section);
    final enrollment = {'student_id': sid, 'section_id': sectionId};
    await db.insert('enrollments', enrollment);
    final lecture = {
      'section_id': sectionId,
      'lecture_date': '2026-12-11',
      'start_time': '09:00',
      'end_time': '10:00',
    };
    final lid = await db.insert('lectures', lecture);
    final attendance = {
      'lecture_id': lid,
      'student_id': sid,
      'attendance_status': 'present',
      'recorded_by': recorder,
    };
    await db.insert('attendance', attendance);

    final rows = <String, Map<String, Object?>>{
      'users': user,
      'students': student,
      'instructors': instructor,
      'subjects': subject,
      'sections': section,
      'enrollments': enrollment,
      'lectures': lecture,
      'attendance': attendance,
    };
    for (final entry in requiredColumns.entries) {
      for (final column in entry.value) {
        await expectLater(
          db.insert(entry.key, {...rows[entry.key]!, column: null}),
          throwsA(isA<DatabaseException>()),
          reason: '${entry.key}.$column is required',
        );
      }
    }
    for (final table in [
      'users',
      'students',
      'instructors',
      'subjects',
      'sections',
      'enrollments',
      'attendance',
    ]) {
      await expectLater(
        db.insert(table, rows[table]!),
        throwsA(isA<DatabaseException>()),
        reason: '$table unique key',
      );
    }
    final otherUser = await db.insert('users', {...user, 'username': 'other'});
    await expectLater(
      db.insert('instructors', {'user_id': otherUser, 'employee_number': 'E1'}),
      throwsA(isA<DatabaseException>()),
    );
    for (final (table, column, values) in [
      (
        'users',
        'user_type',
        ['admin', 'registrar', 'instructor', 'supervisor'],
      ),
      ('enrollments', 'status', ['active', 'withdrawn']),
      ('lectures', 'status', ['scheduled', 'completed', 'cancelled']),
      (
        'attendance',
        'attendance_status',
        ['present', 'absent', 'late', 'excused'],
      ),
    ]) {
      for (final value in values) {
        await db.update(table, {column: value});
      }
      await expectLater(
        db.update(table, {column: 'invalid'}),
        throwsA(isA<DatabaseException>()),
      );
    }
    for (final (table, column) in [
      ('instructors', 'user_id'),
      ('sections', 'subject_id'),
      ('sections', 'instructor_id'),
      ('enrollments', 'student_id'),
      ('enrollments', 'section_id'),
      ('lectures', 'section_id'),
      ('attendance', 'lecture_id'),
      ('attendance', 'student_id'),
      ('attendance', 'recorded_by'),
    ]) {
      await expectLater(
        db.update(table, {column: 999999}),
        throwsA(isA<DatabaseException>()),
        reason: '$table.$column rejects missing parent',
      );
    }
    for (final (table, id) in [
      ('users', uid),
      ('students', sid),
      ('instructors', iid),
      ('subjects', subjectId),
      ('sections', sectionId),
      ('lectures', lid),
    ]) {
      await expectLater(
        db.delete(table, where: 'id = ?', whereArgs: [id]),
        throwsA(isA<DatabaseException>()),
        reason: '$table deletion is restricted',
      );
    }
    await db.delete('users', where: 'id = ?', whereArgs: [recorder]);
    expect((await db.query('attendance')).single['recorded_by'], isNull);

    const defaults = {
      'users': {'is_active': '1', 'created_at': 'CURRENT_TIMESTAMP'},
      'students': {'is_active': '1', 'created_at': 'CURRENT_TIMESTAMP'},
      'subjects': {'credit_hours': '1', 'is_active': '1'},
      'enrollments': {'enrolled_at': 'CURRENT_TIMESTAMP', 'status': "'active'"},
      'lectures': {'status': "'scheduled'", 'created_at': 'CURRENT_TIMESTAMP'},
      'attendance': {'recorded_at': 'CURRENT_TIMESTAMP'},
    };
    for (final entry in defaults.entries) {
      final info = await db.rawQuery('PRAGMA table_info(${entry.key})');
      for (final expected in entry.value.entries) {
        expect(
          info.singleWhere((c) => c['name'] == expected.key)['dflt_value'],
          expected.value,
        );
      }
    }
    expect((await db.query('subjects')).single['credit_hours'], 1);
    expect((await db.query('students')).first['created_at'], isNotEmpty);
    expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
  });
}
