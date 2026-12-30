import 'dart:async';
import 'dart:io';

import 'package:aiu_lecture_attendance/database/database_helper.dart';
import 'package:aiu_lecture_attendance/database/lecture_dao.dart';
import 'package:aiu_lecture_attendance/database/section_dao.dart';
import 'package:aiu_lecture_attendance/main.dart';
import 'package:aiu_lecture_attendance/models/attendance.dart';
import 'package:aiu_lecture_attendance/models/lecture.dart';
import 'package:aiu_lecture_attendance/models/student.dart';
import 'package:aiu_lecture_attendance/models/user.dart';
import 'package:aiu_lecture_attendance/providers/auth_provider.dart';
import 'package:aiu_lecture_attendance/providers/student_provider.dart';
import 'package:aiu_lecture_attendance/services/attendance_service.dart';
import 'package:aiu_lecture_attendance/utils/date_helpers.dart';
import 'package:aiu_lecture_attendance/utils/validators.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'auth_flow.dart';

const _password = String.fromEnvironment('DEMO_PASSWORD');

// Hashing passwords is slow on a phone or a busy computer.
const _slow = Timeout(Duration(minutes: 3));

/// One test for each bug found while the four specs were checked together.
void safetyRulesFlowTests() {
  late Database db;
  late int section, otherSection, subject, instructor;

  setUp(() async {
    final dir = await Directory.systemTemp.createTemp('aiu-rules-');
    db = await DatabaseHelper.open(path: p.join(dir.path, 'test.db'));
    final user = (await db.query(
      'users',
      where: "username = 'instructor'",
    )).single['id'];
    instructor = await db.insert('instructors', {'user_id': user});
    subject = await db.insert('subjects', {
      'subject_code': 'CS1',
      'subject_name': 'البرمجة',
    });
    Future<int> add(String number) => db.insert('sections', {
      'subject_id': subject,
      'instructor_id': instructor,
      'section_number': number,
      'semester': 'الأول',
      'academic_year': '2026-2027',
    });
    section = await add('1');
    otherSection = await add('2');
  });
  tearDown(() => db.close());

  Finder key(String name) => find.byKey(Key(name));

  Future<AuthProvider> admin() async {
    final auth = AuthProvider(db);
    addTearDown(auth.dispose);
    expect(await auth.login('admin', _password), isTrue);
    return auth;
  }

  Future<void> tap(WidgetTester tester, Finder target) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    await waitFor(tester, find.byType(CircularProgressIndicator), absent: true);
    await waitFor(tester, target);
    await Scrollable.ensureVisible(tester.element(target), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pump();
  }

  Future<void> openPage(WidgetTester tester, String page) async {
    await tap(tester, key('drawer-open'));
    await tester.pumpAndSettle();
    await tap(tester, key('menu/$page'));
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> start(WidgetTester tester) async {
    await tester.pumpWidget(AttendanceApp(auth: AuthProvider(db)));
    await tester.pumpAndSettle();
    await signIn(tester, 'admin', _password);
    await waitFor(tester, key('staff-home'));
  }

  testWidgets('Back while a lecture is saving never leaves an empty screen', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await start(tester);
      await openPage(tester, 'lectures');
      await tap(tester, key('add-lecture'));
      await tester.pumpAndSettle();
      await tap(tester, key('lecture-section'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('الشعبة 1').last);
      await tester.pumpAndSettle();
      for (final (name, value) in [
        ('date', '2026-12-01'),
        ('start', '09:00'),
        ('end', '10:00'),
      ]) {
        // Focus the field first, or Android's keyboard may restore old text.
        await tester.ensureVisible(key('lecture-$name'));
        await tester.pumpAndSettle();
        await tester.tap(key('lecture-$name'));
        await tester.pumpAndSettle();
        await tester.enterText(key('lecture-$name'), value);
        await tester.pumpAndSettle();
      }
      // Hold the database so that the save is still waiting during Back.
      final release = Completer<void>();
      final held = db.transaction((_) => release.future);
      try {
        await tap(tester, key('save-lecture'));
        await tester.binding.handlePopRoute();
        await tester.pump(const Duration(milliseconds: 50));
        expect(key('save-lecture'), findsOneWidget);
      } finally {
        release.complete();
        await held;
      }
      while ((await db.query('lectures')).isEmpty) {
        await Future<void>.delayed(const Duration(milliseconds: 25));
      }
      // Let the save close the form, and every closing animation end.
      await Future<void>.delayed(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(key('lecture-schedule'), findsOneWidget);
      expect(key('save-lecture'), findsNothing);
      expect(await db.query('lectures'), hasLength(1));
    });
  }, timeout: _slow);

  testWidgets('Back returns to a refreshed home page, then leaves the app', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await start(tester);
      Finder total(String value) =>
          find.descendant(of: key('stat-students'), matching: find.text(value));
      await waitFor(tester, total('0'));
      await openPage(tester, 'students');
      await waitFor(tester, key('student-search'), settle: false);
      // A second page replaces the first one instead of piling up on it.
      await openPage(tester, 'subjects');
      await waitFor(tester, key('subject-search'));
      await db.insert('students', {
        'student_number': '1001',
        'full_name': 'أحمد',
      });
      await tester.binding.handlePopRoute();
      await waitFor(tester, total('1'));
      expect(Navigator.of(tester.element(key('staff-home'))).canPop(), isFalse);
    });
  }, timeout: _slow);

  test('a section cannot have two lectures at the same time', () async {
    final dao = LectureDao((await admin()).service);
    Future<void> save(
      String from,
      String to, {
      int? id,
      int? of,
      String day = '2026-12-01',
    }) => dao.save(
      lectureId: id,
      sectionId: of ?? section,
      date: day,
      start: from,
      end: to,
      topic: '',
    );
    Matcher refused(String text) => throwsA(
      isA<LectureException>().having(
        (e) => e.message,
        'message',
        contains(text),
      ),
    );

    await save('09:00', '10:00');
    for (final (from, to) in [
      ('09:30', '10:30'),
      ('08:30', '09:01'),
      ('09:15', '09:45'),
      ('08:00', '11:00'),
    ]) {
      await expectLater(save(from, to), refused('يتداخل'), reason: from);
    }
    await expectLater(save('09:00', '10:00'), refused('مسجلة مسبقاً'));
    // Touching times, another section and another day are all fine.
    await save('10:00', '11:00');
    await save('08:00', '09:00');
    await save('09:30', '10:30', of: otherSection);
    await save('09:30', '10:30', day: '2026-12-02');

    final first =
        (await db.query(
              'lectures',
              where: "section_id = ? AND start_time = '09:00'",
              whereArgs: [section],
            )).single['id']
            as int;
    // A lecture does not overlap itself, but may not move onto another one.
    await save('09:10', '09:50', id: first);
    await expectLater(save('09:10', '10:10', id: first), refused('يتداخل'));
    // A cancelled lecture frees its time.
    await db.update(
      'lectures',
      {'status': 'cancelled'},
      where: 'id = ?',
      whereArgs: [first],
    );
    await save('09:00', '10:00');
  }, timeout: _slow);

  testWidgets('attendance opens on the day of the lecture, not before', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final student = await db.insert('students', {
        'student_number': '1001',
        'full_name': 'أحمد',
      });
      await db.insert('enrollments', {
        'student_id': student,
        'section_id': section,
      });
      final now = DateTime.now();
      Future<int> lecture(int days) => db.insert('lectures', {
        'section_id': section,
        'lecture_date': isoDate(DateTime(now.year, now.month, now.day + days)),
        'start_time': '23:00',
        'end_time': '23:59',
      });
      final today = await lecture(0);
      // Two days, so the test is still right if it runs across midnight.
      final future = await lecture(2);
      final service = AttendanceService((await admin()).service);
      final present = {student: AttendanceStatus.present};
      await expectLater(
        service.save(future, present),
        throwsA(isA<AttendanceException>()),
      );
      expect(await db.query('attendance'), isEmpty);
      await service.save(today, present);
      expect(await db.query('attendance'), hasLength(1));

      await start(tester);
      await openPage(tester, 'attendance');
      await tap(tester, key('lecture-$future'));
      await waitFor(
        tester,
        find.text('لا يمكن تسجيل الحضور قبل يوم المحاضرة.'),
      );
      expect(key('attendance-save'), findsNothing);
      expect(find.text('أحمد'), findsOneWidget);
    });
  }, timeout: _slow);

  test('usernames and emails ignore letter case', () async {
    final service = (await admin()).service;
    Future<void> create(String username, String email) => service.createAccount(
      username: username,
      fullName: 'موظف',
      password: _password,
      email: email,
      role: UserRole.registrar,
    );
    final refused = throwsA(isA<AccountCreationException>());
    await expectLater(create('ADMIN', ''), refused);
    await create('first', 'École@example.test');
    await expectLater(create('second', 'école@EXAMPLE.test'), refused);
    await create('second', '');
    expect(await db.query('users'), hasLength(6));
  }, timeout: _slow);

  test('legacy student numbers remain unique', () async {
    final provider = StudentProvider((await admin()).service);
    addTearDown(provider.dispose);
    await db.insert('students', {
      'student_number': '١٠٠١',
      'full_name': 'أحمد',
    });
    await expectLater(
      provider.save(const Student(name: 'سارة', number: '1001')),
      throwsA(isA<StudentException>()),
    );
    expect(await db.query('students'), hasLength(1));
  }, timeout: _slow);

  test('logout cancels queued student writes', () async {
    final auth = await admin();
    final provider = StudentProvider(auth.service);
    addTearDown(provider.dispose);
    final id = await db.insert('students', {
      'student_number': '1',
      'full_name': 'أحمد',
    });
    final release = Completer<void>();
    final held = db.transaction((_) => release.future);
    final rejected = throwsA(isA<StudentException>());
    final checks = [
      expectLater(
        provider.save(const Student(name: 'سارة', number: '2')),
        rejected,
      ),
      expectLater(provider.setActive(id, active: false), rejected),
      expectLater(provider.delete(id), rejected),
    ];
    auth.logout();
    release.complete();
    await held;
    await Future.wait(checks);
    expect((await db.query('students')).single['is_active'], 1);
  }, timeout: _slow);

  test('sections need a real academic year and one form of digits', () async {
    final dao = SectionDao((await admin()).service);
    Future<void> create(String number, String year) => dao.create(
      subject: subject,
      instructor: instructor,
      number: number,
      semester: 'الأول',
      year: year,
    );
    final refused = throwsA(isA<SectionException>());
    for (final bad in ['abc', '26', '2026-27', '2026-2027-2028']) {
      await expectLater(create('9', bad), refused, reason: bad);
    }
    await expectLater(create('١', '٢٠٢٦-٢٠٢٧'), refused);
    await db.update(
      'sections',
      {'section_number': '١', 'academic_year': '٢٠٢٦/٢٠٢٧'},
      where: 'id=?',
      whereArgs: [section],
    );
    await expectLater(create('1', '2026-2027'), refused);
    await expectLater(create('2', '2026/2027'), refused);
    await create('٣', '٢٠٢٦-٢٠٢٧');
    final saved = (await db.query('sections', orderBy: 'id')).last;
    expect(saved['section_number'], '3');
    expect(saved['academic_year'], '2026-2027');
  }, timeout: _slow);

  test('email, phone and search text rules', () {
    for (final good in ['', 'a@b.co', 'first.last@mail.aiu.edu.sy']) {
      expect(Validators.email(good), isNull, reason: good);
    }
    for (final bad in [
      '@.',
      'a@.',
      '@b.co',
      'a@b',
      'a@b.',
      'a@@b.co',
      'a b@c.d',
    ]) {
      expect(Validators.email(bad), isNotNull, reason: bad);
    }
    for (final good in ['', '0912345678', '+963 11 123-4567', '٠٩١٢٣٤٥٦٧٨']) {
      expect(Validators.phone(good), isNull, reason: good);
    }
    for (final bad in ['abc', '09abc45678', '12', '+', '1----', '1((((']) {
      expect(Validators.phone(bad), isNotNull, reason: bad);
    }
    expect(searchText(' أحْمَد '), searchText('احمد'));
    expect(searchText('سارة'), searchText('ساره'));
    expect(searchText('ليلى'), searchText('ليلي'));
    expect(searchText('CS١٠١'), 'cs101');
    expect(searchText('أحمد'), isNot(searchText('محمد')));
  });
}
