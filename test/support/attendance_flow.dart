import 'dart:io';

import 'package:aiu_lecture_attendance/database/database_helper.dart';
import 'package:aiu_lecture_attendance/main.dart';
import 'package:aiu_lecture_attendance/models/attendance.dart';
import 'package:aiu_lecture_attendance/providers/auth_provider.dart';
import 'package:aiu_lecture_attendance/services/attendance_service.dart';
import 'package:aiu_lecture_attendance/services/report_service.dart';
import 'package:aiu_lecture_attendance/utils/date_helpers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'auth_flow.dart';

const _password = String.fromEnvironment('DEMO_PASSWORD');

/// Test data lives only in a temporary database, never in the app itself.
void attendanceFlowTests() {
  late Database db;
  late String path;
  late int lecture, earlier, cancelled, foreign;
  late List<int> students;

  setUp(() async {
    final dir = await Directory.systemTemp.createTemp('aiu-attendance-');
    path = p.join(dir.path, 'test.db');
    db = await DatabaseHelper.open(path: path);
    final user = (await db.query(
      'users',
      where: "username = 'instructor'",
    )).single;
    final instructor = await db.insert('instructors', {'user_id': user['id']});
    final otherUser = await db.insert('users', {
      'username': 'instructor2',
      'full_name': 'مدرس آخر',
      'password_hash': user['password_hash'],
      'user_type': 'instructor',
    });
    final other = await db.insert('instructors', {'user_id': otherUser});
    final subject = await db.insert('subjects', {
      'subject_code': 'CS1',
      'subject_name': 'البرمجة',
    });
    Future<int> section(String number, int teacher) => db.insert('sections', {
      'subject_id': subject,
      'instructor_id': teacher,
      'section_number': number,
      'semester': 'الأول',
      'academic_year': '2026-2027',
    });
    final mine = await section('1', instructor);
    final theirs = await section('2', other);
    students = [
      for (final (number, name) in [
        ('1001', 'أحمد'),
        ('1002', 'بشرى'),
        ('1003', 'تالا'),
      ])
        await db.insert('students', {
          'student_number': number,
          'full_name': name,
        }),
    ];
    for (final student in students) {
      await db.insert('enrollments', {
        'student_id': student,
        'section_id': mine,
      });
    }
    Future<int> add(int section, String date, [String status = 'scheduled']) =>
        db.insert('lectures', {
          'section_id': section,
          'lecture_date': date,
          'start_time': '09:00',
          'end_time': '10:30',
          'status': status,
        });
    lecture = await add(mine, isoDate(DateTime.now()));
    earlier = await add(mine, '2026-01-10');
    cancelled = await add(mine, '2026-01-17', 'cancelled');
    foreign = await add(theirs, '2026-01-24');
  });
  tearDown(() => db.close());

  Finder key(String name) => find.byKey(Key(name));

  Future<void> tap(WidgetTester tester, Finder target) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await waitFor(tester, target);
    await Scrollable.ensureVisible(tester.element(target), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pump();
  }

  Future<void> go(WidgetTester tester, String destination) async {
    await tap(tester, key('drawer-open'));
    await tester.pumpAndSettle();
    await tap(tester, key('menu/$destination'));
    // Pages load from the real database, so wait for the spinner to go.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await waitFor(tester, find.byType(CircularProgressIndicator), absent: true);
  }

  Future<AuthProvider> open(WidgetTester tester, String user) async {
    final auth = AuthProvider(db);
    await tester.pumpWidget(AttendanceApp(key: UniqueKey(), auth: auth));
    await tester.pumpAndSettle();
    await signIn(tester, user, _password);
    return auth;
  }

  Finder stat(String name, String value) =>
      find.descendant(of: key(name), matching: find.text(value));

  Future<Map<int, String>> saved(int lectureId) async => {
    for (final row in await db.query(
      'attendance',
      where: 'lecture_id = ?',
      whereArgs: [lectureId],
    ))
      row['student_id'] as int: row['attendance_status'] as String,
  };

  testWidgets('take, keep, correct and report attendance', (tester) async {
    await tester.runAsync(() async {
      await open(tester, 'instructor');
      await waitFor(tester, key('stat-students'));
      expect(stat('stat-students', '3'), findsOneWidget);
      expect(stat('stat-lectures', '4'), findsOneWidget);

      await go(tester, 'attendance');
      await waitFor(tester, key('lecture-$lecture'));
      expect(key('lecture-$foreign'), findsNothing);
      expect(
        tester.widget<ListTile>(key('lecture-$cancelled')).enabled,
        isFalse,
      );
      await tap(tester, key('lecture-$lecture'));
      await waitFor(tester, key('attendance-save'));

      // Saving with a student unmarked writes nothing.
      await tap(tester, key('status-${students[0]}-present'));
      await tap(tester, key('attendance-save'));
      await waitFor(tester, find.text('حدد حالة كل طالب (المتبقي: 2).'));
      expect(await saved(lecture), isEmpty);

      await tap(tester, key('status-${students[1]}-absent'));
      await tap(tester, key('status-${students[2]}-late'));
      await tap(tester, key('attendance-save'));
      await waitFor(tester, find.text('تم حفظ الحضور بنجاح.'));
      // Saving again must not add rows.
      await tap(tester, key('attendance-save'));
      await waitFor(tester, find.text('تم حفظ الحضور بنجاح.'));
      expect(await saved(lecture), {
        students[0]: 'present',
        students[1]: 'absent',
        students[2]: 'late',
      });

      // Restart: the saved attendance is still there and can be corrected.
      await tester.pumpWidget(const SizedBox.shrink());
      await db.close();
      db = await DatabaseHelper.open(path: path, demoPassword: '');
      await open(tester, 'instructor');
      await go(tester, 'attendance-history');
      await waitFor(tester, key('correct-$lecture-${students[1]}'));
      await tap(tester, key('correct-$lecture-${students[1]}'));
      await tester.pumpAndSettle();
      await tap(tester, key('correct-excused'));
      await tester.pumpAndSettle();
      await tap(tester, key('confirm-yes'));
      await waitFor(tester, find.text('تم تعديل الحضور.'));
      expect((await saved(lecture))[students[1]], 'excused');
      expect(await db.query('attendance'), hasLength(3));

      await tester.enterText(key('history-search'), '1003');
      await tester.pumpAndSettle();
      expect(find.text('السجلات (1)'), findsOneWidget);

      // The administrator sees totals and the most absent students.
      final admin = AuthProvider(db);
      await admin.login('admin', _password);
      await AttendanceService(admin.service).save(earlier, {
        students[0]: AttendanceStatus.absent,
        students[1]: AttendanceStatus.present,
        students[2]: AttendanceStatus.present,
      });
      await tester.pumpWidget(const SizedBox.shrink());
      await open(tester, 'supervisor');
      await go(tester, 'reports');
      await waitFor(tester, key('count-absent'));
      expect(stat('count-absent', '1'), findsOneWidget);
      expect(stat('count-present', '3'), findsOneWidget);
      await tap(tester, key('report-subject-null'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('البرمجة').last);
      await tester.pumpAndSettle();
      await tap(tester, key('absent-${students[0]}'));
      await tester.pumpAndSettle();
      expect(stat('percent-attendance', '\u206650.0%\u2069'), findsOneWidget);
      expect(stat('percent-absence', '\u206650.0%\u2069'), findsOneWidget);

      // A lecture cancelled after it was marked no longer counts in reports.
      await db.update(
        'lectures',
        {'status': 'cancelled'},
        where: 'id = ?',
        whereArgs: [earlier],
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await open(tester, 'supervisor');
      await go(tester, 'reports');
      await waitFor(tester, key('count-absent'));
      expect(stat('count-absent', '0'), findsOneWidget);
      expect(stat('count-present', '1'), findsOneWidget);
      // The saved rows are kept, so history can still show them.
      expect(await db.query('attendance'), hasLength(6));
    });
  });

  test('invalid lectures and unauthorized users are rejected', () async {
    Future<AttendanceService> service(String user) async {
      final auth = AuthProvider(db);
      expect(await auth.login(user, _password), isTrue);
      return AttendanceService(auth.service);
    }

    final states = {students[0]: AttendanceStatus.present};
    final instructor = await service('instructor');
    for (final id in [cancelled, foreign, 999]) {
      await expectLater(
        instructor.save(id, states),
        throwsA(isA<AttendanceException>()),
      );
    }
    for (final user in ['registrar', 'supervisor']) {
      final other = await service(user);
      expect(
        () => other.save(lecture, states),
        throwsA(isA<AttendanceException>()),
      );
    }
    // A student outside the section rejects the whole save.
    final outsider = await db.insert('students', {
      'student_number': '2000',
      'full_name': 'طالب آخر',
    });
    await expectLater(
      instructor.save(lecture, {...states, outsider: AttendanceStatus.present}),
      throwsA(isA<AttendanceException>()),
    );
    expect(await db.query('attendance'), isEmpty);
    final auth = AuthProvider(db);
    await auth.login('instructor', _password);
    expect(
      () => ReportService(auth.service).records(),
      throwsA(isA<AttendanceException>()),
    );
  });
}
