import 'dart:io';

import 'package:aiu_lecture_attendance/database/database_helper.dart';
import 'package:aiu_lecture_attendance/database/subject_dao.dart';
import 'package:aiu_lecture_attendance/database/user_dao.dart';
import 'package:aiu_lecture_attendance/main.dart';
import 'package:aiu_lecture_attendance/models/instructor.dart';
import 'package:aiu_lecture_attendance/models/student.dart';
import 'package:aiu_lecture_attendance/models/subject.dart';
import 'package:aiu_lecture_attendance/providers/auth_provider.dart';
import 'package:aiu_lecture_attendance/providers/student_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'auth_flow.dart';

const _password = String.fromEnvironment('DEMO_PASSWORD');

/// SPEC 02 through the real screens and a real SQLite file: editing, deleting
/// and deactivating students, their details, subjects and instructors.
void academicRecordsFlowTests() {
  late Database db;
  late String path;

  setUp(() async {
    final dir = await Directory.systemTemp.createTemp('aiu-records-');
    path = p.join(dir.path, 'test.db');
    db = await DatabaseHelper.open(path: path);
  });
  tearDown(() => db.close());

  Finder key(String name) => find.byKey(Key(name));

  Future<void> tap(WidgetTester tester, Finder target) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    // The loading circle never settles, so wait for it to go first.
    await waitFor(tester, find.byType(CircularProgressIndicator), absent: true);
    await waitFor(tester, target);
    await Scrollable.ensureVisible(tester.element(target), alignment: 0.5);
    await tester.pumpAndSettle();
    await waitFor(tester, target.hitTestable());
    await tester.tap(target);
    await tester.pump();
  }

  Future<void> enter(WidgetTester tester, String name, String value) async {
    await waitFor(tester, key(name));
    // Focus the field first. Android's real keyboard otherwise may put the
    // old text back.
    await tester.ensureVisible(key(name));
    await tester.pumpAndSettle();
    await tester.tap(key(name));
    await tester.pumpAndSettle();
    await tester.enterText(key(name), value);
    await tester.pumpAndSettle();
  }

  /// Signs in and opens a page from the Drawer.
  Future<void> open(WidgetTester tester, String role, String page) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(AttendanceApp(auth: AuthProvider(db)));
    await tester.pumpAndSettle();
    await signIn(tester, role, _password);
    await tap(tester, key('drawer-open'));
    await tap(tester, key('menu/$page'));
  }

  Future<void> reopenDatabase(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await db.close();
    db = await DatabaseHelper.open(path: path, demoPassword: '');
  }

  Future<int> userId(String name) async =>
      (await db.query(
            'users',
            where: 'username = ?',
            whereArgs: [name],
          )).single['id']
          as int;

  Future<int> addStudent(String number, String name, {String? email}) =>
      db.insert('students', {
        'student_number': number,
        'full_name': name,
        'email': email,
      });

  /// One section with one lecture, ready for enrollments and attendance.
  Future<({int section, int lecture})> addLecture() async {
    final instructor = await db.insert('instructors', {
      'user_id': await userId('instructor'),
    });
    final subject = await db.insert('subjects', {
      'subject_code': 'MAP',
      'subject_name': 'برمجة الموبايل',
    });
    final section = await db.insert('sections', {
      'subject_id': subject,
      'instructor_id': instructor,
      'section_number': '7',
      'semester': 'الأول',
      'academic_year': '2026-2027',
    });
    final lecture = await db.insert('lectures', {
      'section_id': section,
      'lecture_date': '2026-12-01',
      'start_time': '09:00',
      'end_time': '10:00',
    });
    return (section: section, lecture: lecture);
  }

  testWidgets('FR8 an edited student is validated, saved and kept', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await addStudent('1001', 'ريم علي', email: 'reem@x.test');
      await addStudent('1002', 'سامي حسن', email: 'sami@x.test');
      await open(tester, 'registrar', 'students');
      await waitFor(tester, key('student-open-1001'));
      await enter(tester, 'student-search', '١٠٠١');
      expect(key('student-open-1002'), findsNothing);
      await tap(tester, key('student-open-1001'));
      await tap(tester, key('student-edit'));

      // The form starts with the saved values.
      await waitFor(tester, key('student-name'));
      expect(find.text('ريم علي'), findsOneWidget);
      // Arabic digits are the same number, so this is still a duplicate.
      await enter(tester, 'student-number', '١٠٠٢');
      await tap(tester, find.text('حفظ الطالب'));
      await waitFor(tester, find.text('الرقم الجامعي مستخدم بالفعل'));
      await enter(tester, 'student-number', '1001');
      await enter(tester, 'student-email', 'SAMI@x.test');
      await tap(tester, find.text('حفظ الطالب'));
      await waitFor(tester, find.text('البريد الإلكتروني مستخدم بالفعل'));

      // Keeping her own number and email is not a duplicate.
      await enter(tester, 'student-email', 'reem@x.test');
      await enter(tester, 'student-name', 'ريم العلي');
      await enter(tester, 'student-department', 'المعلوماتية');
      for (final bad in ['-5', '5', '20255']) {
        await enter(tester, 'student-year', bad);
        await tap(tester, find.text('حفظ الطالب'));
        await waitFor(tester, find.text('أدخل سنة الالتحاق من أربعة أرقام'));
      }
      await enter(tester, 'student-year', '٢٠٢٥');
      await tap(tester, find.text('حفظ الطالب'));
      await waitFor(tester, find.text('تم حفظ الطالب بنجاح.'), settle: false);
      await waitFor(
        tester,
        find.byType(CircularProgressIndicator),
        absent: true,
      );
      expect(find.text('ريم العلي'), findsOneWidget);

      await reopenDatabase(tester);
      final rows = await db.query('students', orderBy: 'id');
      expect(rows, hasLength(2));
      expect(rows.first['full_name'], 'ريم العلي');
      expect(rows.first['email'], 'reem@x.test');
      expect(rows.first['department'], 'المعلوماتية');
      expect(rows.first['enrollment_year'], 2025);
      expect(rows.last['full_name'], 'سامي حسن');
    });
  });

  testWidgets(
    'FR9 only an unreferenced student is deleted, others are deactivated',
    (tester) async {
      await tester.runAsync(() async {
        final (:section, :lecture) = await addLecture();
        final linked = await addStudent('1001', 'ريم علي');
        await addStudent('1002', 'سامي حسن');
        // Withdrawn registrations are records too, so they block deletion.
        await db.insert('enrollments', {
          'student_id': linked,
          'section_id': section,
          'status': 'withdrawn',
        });
        await open(tester, 'registrar', 'students');

        await tap(tester, key('student-open-1002'));
        await tap(tester, key('student-delete'));
        await waitFor(tester, key('confirm-yes'));
        await tap(tester, find.text('إلغاء'));
        await tester.pumpAndSettle();
        expect(await db.query('students'), hasLength(2));
        await tap(tester, key('student-delete'));
        await tap(tester, key('confirm-yes'));
        await waitFor(tester, find.text('تم حذف الطالب.'));
        expect(find.text('سامي حسن'), findsNothing);
        expect(await db.query('students'), hasLength(1));

        await tap(tester, key('student-open-1001'));
        await tap(tester, key('student-delete'));
        await tap(tester, key('confirm-yes'));
        await waitFor(tester, find.textContaining('لا يمكن حذف الطالب'));
        expect(find.text('ريم علي'), findsOneWidget);
        expect(await db.query('students'), hasLength(1));
        expect(await db.query('enrollments'), hasLength(1));

        await tap(tester, key('student-active'));
        await waitFor(tester, find.textContaining('سجلات الحضور السابقة'));
        await tap(tester, key('confirm-yes'));
        await waitFor(tester, find.text('الحالة: معطّل'));
        expect((await db.query('students')).single['is_active'], 0);
        expect(await db.query('enrollments'), hasLength(1));
        expect(await db.query('lectures'), hasLength(1));
        expect(lecture, isPositive);

        await tap(tester, key('student-active'));
        await tap(tester, key('confirm-yes'));
        await waitFor(tester, find.text('الحالة: معطّل'), absent: true);
        expect((await db.query('students')).single['is_active'], 1);
      });
    },
  );

  testWidgets(
    'FR10 details show only this student\'s subjects and attendance',
    (tester) async {
      await tester.runAsync(() async {
        final (:section, :lecture) = await addLecture();
        final reem = await addStudent('1001', 'ريم علي', email: 'reem@x.test');
        final sami = await addStudent('1002', 'سامي حسن');
        await addStudent('1003', 'ليلى أحمد');
        for (final (student, status) in [(reem, 'late'), (sami, 'absent')]) {
          await db.insert('enrollments', {
            'student_id': student,
            'section_id': section,
          });
          await db.insert('attendance', {
            'lecture_id': lecture,
            'student_id': student,
            'attendance_status': status,
          });
        }
        await open(tester, 'admin', 'students');
        await tap(tester, key('student-open-1001'));
        final subject = find.text('برمجة الموبايل (MAP) · الشعبة 7');
        await waitFor(tester, find.text('سجل الحضور'));
        // Once as a registered subject and once as an attendance record.
        expect(subject, findsNWidgets(2));
        expect(find.textContaining('reem@x.test'), findsOneWidget);
        expect(find.textContaining('2026-12-01'), findsOneWidget);
        expect(find.text('متأخر'), findsOneWidget);
        expect(find.text('غائب'), findsNothing);
        expect(
          Directionality.of(tester.element(subject.first)),
          TextDirection.rtl,
        );

        // The phone's Back button returns to the list, not out of the app.
        await tester.binding.handlePopRoute();
        await waitFor(tester, key('student-search'));
        await tap(tester, key('student-open-1003'));
        await waitFor(tester, find.text('لا توجد مواد مسجلة.'));
        expect(find.text('لا يوجد حضور محفوظ.'), findsOneWidget);
      });
    },
  );

  testWidgets('FR13 subjects are added, validated, edited and searched', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await open(tester, 'registrar', 'subjects');
      await waitFor(tester, find.text('لا توجد مواد مسجلة بعد.'));
      await tap(tester, key('subject-add'));
      // One credit hour is the default in the PDF's table.
      await waitFor(tester, find.widgetWithText(TextFormField, '1'));
      await enter(tester, 'subject-hours', '');
      await tap(tester, key('subject-save'));
      await waitFor(tester, find.text('أدخل رمز المادة'));
      expect(find.text('أدخل اسم المادة'), findsOneWidget);
      expect(find.textContaining('أدخل عدد الساعات'), findsOneWidget);
      await enter(tester, 'subject-code', 'CS101');
      await enter(tester, 'subject-name', 'مبادئ البرمجة');
      for (final bad in ['0', '-2', '1.5', 'ثلاث']) {
        await enter(tester, 'subject-hours', bad);
        await tap(tester, key('subject-save'));
        await tester.pumpAndSettle();
        expect(find.textContaining('أدخل عدد الساعات'), findsOneWidget);
      }
      expect(await db.query('subjects'), isEmpty);
      await enter(tester, 'subject-hours', '3');
      await tap(tester, key('subject-save'));
      await waitFor(tester, find.text('تم حفظ المادة بنجاح.'));

      // The same code in small letters is still a duplicate.
      await tap(tester, key('subject-add'));
      await enter(tester, 'subject-code', 'cs101');
      await enter(tester, 'subject-name', 'قواعد البيانات');
      await enter(tester, 'subject-hours', '4');
      await tap(tester, key('subject-save'));
      await waitFor(tester, find.text('رمز المادة مستخدم بالفعل.'));
      expect(await db.query('subjects'), hasLength(1));
      await enter(tester, 'subject-code', 'DB201');
      await tap(tester, key('subject-save'));
      await waitFor(tester, find.text('تم حفظ المادة بنجاح.'));

      await tap(tester, key('subject-edit-CS101'));
      await enter(tester, 'subject-name', 'برمجة 1');
      await enter(tester, 'subject-department', 'البرمجيات');
      // Arabic phone keyboards type Arabic digits.
      await enter(tester, 'subject-hours', '٥');
      await tap(tester, key('subject-save'));
      await waitFor(tester, find.text('تم حفظ المادة بنجاح.'));

      await enter(tester, 'subject-search', 'db٢');
      expect(find.text('قواعد البيانات'), findsOneWidget);
      expect(find.text('برمجة 1'), findsNothing);
      await enter(tester, 'subject-search', 'برمجة');
      expect(find.text('برمجة 1'), findsOneWidget);
      expect(find.text('قواعد البيانات'), findsNothing);
      await enter(tester, 'subject-search', 'كيمياء');
      expect(find.text('لا توجد نتائج مطابقة.'), findsOneWidget);
      await tap(tester, find.byTooltip('مسح البحث'));
      expect(find.text('برمجة 1'), findsOneWidget);
      expect(find.text('قواعد البيانات'), findsOneWidget);

      await reopenDatabase(tester);
      final rows = await db.query('subjects', orderBy: 'id');
      expect(rows, hasLength(2));
      expect(rows.first['subject_code'], 'CS101');
      expect(rows.first['subject_name'], 'برمجة 1');
      expect(rows.first['credit_hours'], 5);
      expect(rows.first['department'], 'البرمجيات');
      expect(rows.last['department'], isNull);
    });
  });

  testWidgets('FR12 instructors are linked to accounts and edited', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final first = await userId('instructor');
      final original = (await db.query(
        'users',
        where: 'id = ?',
        whereArgs: [first],
      )).single;
      await db.insert('users', {
        'username': 'teacher2',
        'full_name': 'هدى سالم',
        'user_type': 'instructor',
        'password_hash': 'unused',
      });
      await open(tester, 'admin', 'instructors');
      await waitFor(tester, find.text('لا يوجد مدرسون مسجلون بعد.'));

      Future<void> add(String account, String number) async {
        await tap(tester, key('instructor-add'));
        await tap(tester, key('instructor-account'));
        await tester.pumpAndSettle();
        // Only instructor accounts without a record are offered.
        expect(find.textContaining('(registrar)'), findsNothing);
        await tester.tap(find.textContaining('($account)').last);
        await tester.pumpAndSettle();
        await enter(tester, 'instructor-number', number);
        await tap(tester, key('instructor-save'));
      }

      await tap(tester, key('instructor-add'));
      await tap(tester, key('instructor-save'));
      await waitFor(tester, find.text('اختر حساب المدرس'));
      await tap(tester, find.text('إلغاء'));
      await add('instructor', 'E1');
      await waitFor(tester, find.text('تم حفظ المدرس بنجاح.'));
      await add('teacher2', 'E1');
      await waitFor(tester, find.text('الرقم الوظيفي مستخدم بالفعل.'));
      await enter(tester, 'instructor-number', '');
      await tap(tester, key('instructor-save'));
      await waitFor(tester, find.text('تم حفظ المدرس بنجاح.'));
      // Every account is linked now, so there is nobody left to add.
      expect(key('instructor-add'), findsNothing);
      expect(find.textContaining('أنشئ أولاً حساباً'), findsOneWidget);

      // A rejected change leaves the saved number as it was.
      await tap(tester, key('instructor-edit-teacher2'));
      await enter(tester, 'instructor-number', 'E١');
      await tap(tester, key('instructor-save'));
      await waitFor(tester, find.text('الرقم الوظيفي مستخدم بالفعل.'));
      await tester.binding.handlePopRoute();
      await waitFor(tester, key('instructor-edit-teacher2'));
      expect(
        find.text('الرقم الوظيفي: غير محدد\nالتخصص: غير محدد'),
        findsOneWidget,
      );

      await tap(tester, key('instructor-edit-instructor'));
      await enter(tester, 'instructor-specialization', 'هندسة البرمجيات');
      await tap(tester, key('instructor-save'));
      await waitFor(tester, find.text('تم حفظ المدرس بنجاح.'));
      expect(find.textContaining('هندسة البرمجيات'), findsOneWidget);

      await reopenDatabase(tester);
      final rows = await db.query('instructors', orderBy: 'id');
      expect(rows, hasLength(2));
      expect(rows.first['user_id'], first);
      expect(rows.first['employee_number'], 'E1');
      expect(rows.first['specialization'], 'هندسة البرمجيات');
      expect(rows.last['employee_number'], isNull);
      // Editing the instructor never changes the linked account.
      expect(
        (await db.query('users', where: 'id = ?', whereArgs: [first])).single,
        original,
      );
    });
  });

  test('changes are refused for roles without permission', () async {
    final student = await addStudent('1001', 'ريم علي');
    final teacher = await userId('instructor');
    final auth = AuthProvider(db);
    addTearDown(auth.dispose);
    Future<void> refusedStudents() async {
      final students = StudentProvider(auth.service);
      addTearDown(students.dispose);
      for (final change in [
        () => students.save(Student(id: student, number: '1', name: 'اسم')),
        () => students.delete(student),
        () => students.setActive(student, active: false),
        () => students.details(student),
      ]) {
        await expectLater(change, throwsA(isA<StudentException>()));
      }
    }

    Future<void> refusedInstructors() => expectLater(
      () =>
          InstructorDao(auth.service)
              .add(userId: teacher, employeeNumber: '', specialization: ''),
      throwsA(isA<InstructorException>()),
    );

    expect(await auth.login('instructor', _password), isTrue);
    await refusedStudents();
    await refusedInstructors();
    await expectLater(
      () =>
          SubjectDao(auth.service).save(code: 'A', name: 'ب', creditHours: '1'),
      throwsA(isA<SubjectException>()),
    );
    // Student affairs manage students and subjects, but not instructors.
    expect(await auth.login('registrar', _password), isTrue);
    await refusedInstructors();
    // An account of another role, or one that does not exist, is no instructor.
    expect(await auth.login('admin', _password), isTrue);
    for (final account in [await userId('supervisor'), 999]) {
      await expectLater(
        () =>
            InstructorDao(auth.service)
                .add(userId: account, employeeNumber: '', specialization: ''),
        throwsA(isA<InstructorException>()),
      );
    }

    final saved = (await db.query('students')).single;
    expect(saved['full_name'], 'ريم علي');
    expect(saved['is_active'], 1);
    expect(await db.query('subjects'), isEmpty);
    expect(await db.query('instructors'), isEmpty);
  });
}
