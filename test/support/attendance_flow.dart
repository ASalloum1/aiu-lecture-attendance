import 'dart:async';
import 'dart:io';

import 'package:aiu_lecture_attendance/database/database_helper.dart';
import 'package:aiu_lecture_attendance/database/lecture_dao.dart';
import 'package:aiu_lecture_attendance/main.dart';
import 'package:aiu_lecture_attendance/models/attendance.dart';
import 'package:aiu_lecture_attendance/providers/auth_provider.dart';
import 'package:aiu_lecture_attendance/services/attendance_service.dart';
import 'package:aiu_lecture_attendance/services/auth_service.dart';
import 'package:aiu_lecture_attendance/services/report_service.dart';
import 'package:aiu_lecture_attendance/utils/date_helpers.dart';
import 'package:aiu_lecture_attendance/widgets/attendance_status_chip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'auth_flow.dart';

const _password = String.fromEnvironment('DEMO_PASSWORD');

// Hashing the passwords of the test accounts is slow on a phone or busy PC.
const _slow = Timeout(Duration(minutes: 3));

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

  Map<int, AttendanceStatus> all(AttendanceStatus status) => {
    for (final student in students) student: status,
  };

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

  Future<void> pick(WidgetTester tester, String button, DateTime date) async {
    final dialog = find.byType(DatePickerDialog);
    await tap(tester, key(button));
    await tester.pumpAndSettle();
    final words = MaterialLocalizations.of(tester.element(dialog));
    await tester.tap(find.byTooltip(words.inputDateModeButtonLabel));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(of: dialog, matching: find.byType(TextField)),
      words.formatCompactDate(date),
    );
    await tester.tap(find.text(words.okButtonLabel));
    await tester.pumpAndSettle();
  }

  void expectRecords(String page, int count) => expect(
    page == 'reports'
        ? stat('count-present', '$count')
        : find.text('السجلات ($count)'),
    findsOneWidget,
    reason: page,
  );

  testWidgets(
    'committed attendance stays successful if the roster becomes unavailable',
    (tester) async {
      await tester.runAsync(() async {
        await open(tester, 'admin');
        await go(tester, 'attendance');
        await tap(tester, key('lecture-$lecture'));
        await waitFor(tester, key('attendance-save'));
        for (final id in students) {
          await tap(tester, key('status-$id-present'));
        }
        // Make a post-save roster read fail once all rows are written.
        await db.execute("""
        CREATE TRIGGER close_lecture AFTER INSERT ON attendance
        WHEN (SELECT count(*) FROM attendance) = 3
        BEGIN UPDATE lectures SET status='cancelled' WHERE id=NEW.lecture_id; END
      """);
        await tap(tester, key('attendance-save'));
        await waitFor(tester, find.text('جارٍ الحفظ…'), absent: true);
        expect(await saved(lecture), {
          for (final id in students) id: 'present',
        });
        expect(find.text('تم حفظ الحضور بنجاح.'), findsOneWidget);
      });
    },
  );

  testWidgets(
    'dashboard, lecture, status and student filters reflect stored rows',
    (tester) async {
      await tester.runAsync(() async {
        final auth = await open(tester, 'admin');
        await waitFor(tester, key('stat-sections'));
        expect(stat('stat-sections', '2'), findsOneWidget);
        expect(stat('stat-subjects', '1'), findsOneWidget);
        expect(find.text('البرمجة (CS1) · الشعبة 1'), findsOneWidget);
        final service = AttendanceService(auth.service);
        await service.save(lecture, {
          ...all(AttendanceStatus.present),
          students.first: AttendanceStatus.absent,
        });
        await service.save(earlier, all(AttendanceStatus.absent));
        Future<void> choose(String field, Finder option) async {
          await tap(tester, key('$field-null'));
          await tester.pumpAndSettle();
          await tap(tester, option.last);
          await tester.pumpAndSettle();
        }

        await go(tester, 'attendance-history');
        await choose(
          'history-lecture',
          find.textContaining('2026-01-10').hitTestable(),
        );
        expect(find.text('السجلات (3)'), findsOneWidget);
        await choose('history-status', find.text('حاضر').hitTestable());
        expect(find.text('لا توجد نتائج مطابقة.'), findsOneWidget);
        await go(tester, 'reports');
        await choose('report-student', find.text('بشرى (1002)'));
        expect(stat('count-present', '1'), findsOneWidget);
        expect(stat('count-absent', '1'), findsOneWidget);
      });
    },
  );

  void expectPercentages(String present, String absent) {
    expect(stat('percent-attendance', '\u2066$present%\u2069'), findsOneWidget);
    expect(stat('percent-absence', '\u2066$absent%\u2069'), findsOneWidget);
  }

  testWidgets(
    'FR29 weights minutes and refreshes after filters and correction',
    (tester) async {
      await tester.runAsync(() async {
        final auth = await open(tester, 'admin');
        await db.update(
          'lectures',
          {'end_time': '09:45'},
          where: 'id=?',
          whereArgs: [earlier],
        );
        await db.insert('subjects', {
          'subject_code': 'CS2',
          'subject_name': 'الشبكات',
        });
        final service = AttendanceService(auth.service);
        await service.save(earlier, {
          students.first: AttendanceStatus.excused,
          students.last: AttendanceStatus.present,
        });
        await service.save(lecture, {
          students.first: AttendanceStatus.late,
          students.last: AttendanceStatus.present,
        });
        await db.insert('attendance', {
          'student_id': students.first,
          'lecture_id': cancelled,
          'attendance_status': 'absent',
        });

        Future<void> choose(String field, String label) async {
          await tap(
            tester,
            find.byWidgetPredicate(
              (w) =>
                  w.key is ValueKey<String> &&
                  (w.key! as ValueKey<String>).value.startsWith(
                    'report-$field-',
                  ),
            ),
          );
          await tester.pumpAndSettle();
          await tap(tester, find.text(label).last);
          await tester.pumpAndSettle();
        }

        Future<void> report() async {
          await go(tester, 'reports');
          await waitFor(tester, key('report-subject-null'));
          await choose('subject', 'البرمجة (CS1)');
          expect(key('percent-attendance'), findsNothing);
          await choose('student', 'أحمد (1001)');
        }

        await report();
        expectPercentages('66.67', '33.33');
        expect(stat('count-excused', '1'), findsOneWidget);
        await choose('student', 'تالا (1003)');
        expectPercentages('100.00', '0.00');
        await choose('subject', 'الشبكات (CS2)');
        expect(find.text('لا توجد سجلات حضور مطابقة.'), findsOneWidget);
        expect(find.textContaining('%'), findsNothing);
        await go(tester, 'attendance-history');
        await tap(tester, key('correct-$lecture-${students.first}'));
        await tap(tester, key('correct-absent'));
        await tap(tester, key('confirm-yes'));
        await waitFor(tester, find.text('تم تعديل الحضور.'));
        await report();
        expectPercentages('0.00', '100.00');
      });
    },
  );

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
      await tester.tap(find.text('البرمجة (CS1)').last);
      await tester.pumpAndSettle();
      await tap(tester, key('absent-${students[0]}'));
      await tester.pumpAndSettle();
      expect(stat('count-absent', '1'), findsOneWidget);
      expect(stat('count-present', '1'), findsOneWidget);
      expectPercentages('50.00', '50.00');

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

  /// Keeps the database busy until the returned function is called.
  Future<void> Function() holdDatabase() {
    final gate = Completer<void>();
    final holding = db.transaction((_) => gate.future);
    return () {
      if (!gate.isCompleted) gate.complete();
      return holding;
    };
  }

  test('logging out before a waiting save starts writes nothing', () async {
    for (final loginAgain in [false, true]) {
      final auth = AuthProvider(db);
      await auth.login('instructor', _password);
      final release = holdDatabase();
      final saving = expectLater(
        AttendanceService(auth.service)
            .save(lecture, all(AttendanceStatus.present)),
        throwsA(isA<AttendanceException>()),
      );
      auth.logout();
      // Even the same instructor signing in again is a new session.
      final login = loginAgain ? auth.login('instructor', _password) : null;
      await release();
      await login;
      await saving;
      expect(await saved(lecture), isEmpty);
    }
  }, timeout: _slow);

  test('a session that ends while rows are written undoes them all', () async {
    final auth = AuthProvider(db);
    await auth.login('instructor', _password);
    await AttendanceService(auth.service)
        .save(lecture, all(AttendanceStatus.present));
    final user = auth.currentUser;
    // The session is there for the first two checks, then it is gone.
    var checks = 0;
    final ending = AuthService(db, () => ++checks <= 2 ? user : null);
    await expectLater(
      AttendanceService(ending).save(lecture, all(AttendanceStatus.absent)),
      throwsA(isA<AttendanceException>()),
    );
    expect(checks, 3);
    expect((await saved(lecture)).values, everyElement('present'));
  }, timeout: _slow);

  testWidgets('states cannot be changed while they are being saved', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await open(tester, 'instructor');
      await go(tester, 'attendance');
      await tap(tester, key('lecture-$lecture'));
      await waitFor(tester, key('attendance-save'));
      for (final student in students) {
        await tap(tester, key('status-$student-present'));
      }
      final absent = key('status-${students[0]}-absent');
      final release = holdDatabase();
      addTearDown(release);
      await tap(tester, key('attendance-save'));
      await waitFor(tester, find.text('جارٍ الحفظ…'));
      await tap(tester, absent);
      await tester.pumpAndSettle();
      expect(tester.widget<ChoiceChip>(absent).selected, isFalse);
      expect(tester.widget<ChoiceChip>(absent).isEnabled, isFalse);
      await release();
      await waitFor(tester, find.text('تم حفظ الحضور بنجاح.'));
      expect((await saved(lecture))[students[0]], 'present');

      // After saving, the state can be changed again.
      await tap(tester, absent);
      await tester.pumpAndSettle();
      expect(tester.widget<ChoiceChip>(absent).selected, isTrue);
    });
  });

  testWidgets('a full student number finds only that student', (tester) async {
    await tester.runAsync(() async {
      final longer = await db.insert('students', {
        'student_number': '10010',
        'full_name': 'أحمد سالم',
      });
      for (final student in [students[0], longer]) {
        await db.insert('attendance', {
          'lecture_id': lecture,
          'student_id': student,
          'attendance_status': 'present',
        });
      }
      await open(tester, 'instructor');
      await go(tester, 'attendance-history');
      await waitFor(tester, key('history-search'));
      for (final (query, count) in [
        ('1001', 1),
        ('10010', 1),
        ('١٠٠١', 1), // Arabic digits mean the same number.
        ('1002', 0), // A real student with nothing saved.
        ('أحم', 2), // Part of a name still works.
        ('سالم', 1),
        ('', 2),
      ]) {
        await tester.enterText(key('history-search'), query);
        await tester.pumpAndSettle();
        expect(find.text('السجلات ($count)'), findsOneWidget, reason: query);
        if (query == '1001') {
          expect(find.text('الرقم الجامعي: 1001'), findsOneWidget);
          expect(find.text('الرقم الجامعي: 10010'), findsNothing);
        }
      }
    });
  });

  testWidgets('a subject with no records can be chosen and shows as empty', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await db.insert('subjects', {
        'subject_code': 'CS2',
        'subject_name': 'البرمجة',
      });
      await db.insert('attendance', {
        'lecture_id': lecture,
        'student_id': students[0],
        'attendance_status': 'absent',
      });
      Future<void> choose(String current, String subject) async {
        await tap(tester, key('report-subject-$current'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(subject).last);
        await tester.pumpAndSettle();
      }

      await open(tester, 'supervisor');
      await go(tester, 'reports');
      final subject = (await db.query(
        'subjects',
        where: "subject_code = 'CS1'",
      )).single['id'];
      await choose('null', 'البرمجة (CS1)');
      expect(stat('count-absent', '1'), findsOneWidget);
      expect(key('absent-${students[0]}'), findsOneWidget);
      await choose('$subject', 'البرمجة (CS2)');
      expect(find.text('لا توجد سجلات حضور مطابقة.'), findsOneWidget);
      expect(find.text('لا يوجد غياب مسجل.'), findsOneWidget);
      expect(key('count-absent'), findsNothing);
      expect(key('absent-${students[0]}'), findsNothing);
    });
  });

  testWidgets('the date filter reaches every date a lecture can have', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final admin = AuthProvider(db);
      await admin.login('admin', _password);
      final section =
          (await db.query(
                'lectures',
                where: 'id = ?',
                whereArgs: [earlier],
              )).single['section_id']
              as int;
      // The first and last dates are saved by the real lecture code.
      for (final date in ['0001-01-01', '9999-12-31']) {
        await LectureDao(admin.service).create(
          sectionId: section,
          date: date,
          start: '09:00',
          end: '10:30',
          topic: '',
        );
      }
      for (final row in await db.query(
        'lectures',
        where: "lecture_date IN ('0001-01-01', '2026-01-10', '9999-12-31')",
      )) {
        await db.insert('attendance', {
          'lecture_id': row['id'],
          'student_id': students[0],
          'attendance_status': 'present',
        });
      }

      final dialog = find.byType(DatePickerDialog);
      Future<void> pickRejected(String button, DateTime date) async {
        await pick(tester, button, date);
        final words = MaterialLocalizations.of(tester.element(dialog));
        expect(find.text(words.dateOutOfRangeLabel), findsOneWidget);
        await tester.tap(find.text(words.cancelButtonLabel));
        await tester.pumpAndSettle();
      }

      Future<void> clear() async {
        await tap(tester, find.text('كل التواريخ'));
        await tester.pumpAndSettle();
      }

      await open(tester, 'admin');
      for (final page in ['attendance-history', 'reports']) {
        await go(tester, page);

        await waitFor(tester, key('period-from'));
        expectRecords(page, 3);

        await pick(tester, 'period-from', DateTime(9999, 12, 31));
        expectRecords(page, 1);
        await clear();
        await pick(tester, 'period-to', DateTime(1));
        expectRecords(page, 1);
        await clear();

        // A period that ends before it starts is refused from both sides.
        await pick(tester, 'period-from', DateTime(2026, 1, 10));
        expectRecords(page, 2);
        await pickRejected('period-to', DateTime(2026, 1, 9));
        expectRecords(page, 2);
        await clear();
        await pick(tester, 'period-to', DateTime(2026, 1, 10));
        expectRecords(page, 2);
        await pickRejected('period-from', DateTime(2026, 1, 11));
        expectRecords(page, 2);
        await clear();
        expectRecords(page, 3);
      }
    });
  });

  testWidgets('each lecture keeps its own states when switching', (
    tester,
  ) async {
    await tester.runAsync(() async {
      bool chosen(int student, String status) =>
          tester.widget<ChoiceChip>(key('status-$student-$status')).selected;
      Future<void> openLecture(int id) async {
        await tap(tester, key('lecture-$id'));
        await waitFor(tester, key('attendance-save'));
      }

      await open(tester, 'instructor');
      await go(tester, 'attendance');
      await openLecture(lecture);
      await tap(tester, key('status-${students[0]}-late'));
      await tester.pumpAndSettle();
      expect(chosen(students[0], 'late'), isTrue);
      await tap(tester, find.text('كل المحاضرات'));

      // The unsaved choice does not follow to another lecture.
      await openLecture(earlier);
      expect(chosen(students[0], 'late'), isFalse);
      for (final student in students) {
        await tap(tester, key('status-$student-absent'));
      }
      await tap(tester, key('attendance-save'));
      await waitFor(tester, find.text('تم حفظ الحضور بنجاح.'));
      await tap(tester, find.text('كل المحاضرات'));

      await openLecture(lecture);
      expect(chosen(students[0], 'absent'), isFalse);
      await tap(tester, find.text('كل المحاضرات'));
      await openLecture(earlier);
      expect(chosen(students[0], 'absent'), isTrue);
      expect(await saved(lecture), isEmpty);
      expect((await saved(earlier)).values, everyElement('absent'));
    });
  });

  testWidgets('a failed correction keeps the saved state', (tester) async {
    await tester.runAsync(() async {
      await db.insert('attendance', {
        'lecture_id': lecture,
        'student_id': students[0],
        'attendance_status': 'absent',
      });
      await db.execute('''
        CREATE TRIGGER refuse_update BEFORE UPDATE ON attendance
        BEGIN SELECT RAISE(ABORT, 'refused'); END
      ''');
      Future<void> correct() async {
        await tap(tester, key('correct-$lecture-${students[0]}'));
        await tester.pumpAndSettle();
        await tap(tester, key('correct-present'));
        await tester.pumpAndSettle();
        await tap(tester, key('confirm-yes'));
      }

      Finder chip(String label) => find.descendant(
        of: find.byType(AttendanceStatusChip),
        matching: find.text(label),
      );

      await open(tester, 'instructor');
      await go(tester, 'attendance-history');
      await correct();
      await waitFor(tester, find.text('تعذر تعديل الحضور. حاول مرة أخرى.'));
      expect(await saved(lecture), {students[0]: 'absent'});
      expect(chip('غائب'), findsOneWidget);

      await db.execute('DROP TRIGGER refuse_update');
      await correct();
      await waitFor(tester, chip('حاضر'));
      expect(await saved(lecture), {students[0]: 'present'});
    });
  });

  testWidgets('history and reports combine the subject and date filters', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final teacher = (await db.query(
        'sections',
        where: "section_number = '1'",
      )).single['instructor_id'];
      final networks = await db.insert('subjects', {
        'subject_code': 'CS2',
        'subject_name': 'الشبكات',
      });
      final section = await db.insert('sections', {
        'subject_id': networks,
        'instructor_id': teacher,
        'section_number': '1',
        'semester': 'الأول',
        'academic_year': '2026-2027',
      });
      final lectures = [
        lecture,
        earlier,
        for (final date in ['2026-01-10', '2026-02-10'])
          await db.insert('lectures', {
            'section_id': section,
            'lecture_date': date,
            'start_time': '11:00',
            'end_time': '12:00',
          }),
      ];
      for (final id in lectures) {
        await db.insert('attendance', {
          'lecture_id': id,
          'student_id': students[0],
          'attendance_status': 'present',
        });
      }

      await open(tester, 'admin');
      for (final (page, field) in [
        ('attendance-history', 'history-subject'),
        ('reports', 'report-subject'),
      ]) {
        await go(tester, page);
        await waitFor(tester, key('period-to'));

        expectRecords(page, 4);
        await tap(tester, key('$field-null'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('الشبكات (CS2)').last);
        await tester.pumpAndSettle();
        expectRecords(page, 2);

        await pick(tester, 'period-to', DateTime(2026, 1, 31));
        expectRecords(page, 1);
        await tap(tester, find.text('كل التواريخ'));
        await tester.pumpAndSettle();
        expectRecords(page, 2);
      }
    });
  });

  testWidgets('home and reports refresh after attendance without a restart', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await open(tester, 'admin');
      await waitFor(tester, key('stat-records'));
      expect(stat('stat-records', '0'), findsOneWidget);
      await go(tester, 'reports');
      await waitFor(tester, find.text('لا توجد سجلات حضور مطابقة.'));

      await go(tester, 'attendance');
      await tap(tester, key('lecture-$lecture'));
      await waitFor(tester, key('attendance-save'));
      for (final student in students) {
        await tap(tester, key('status-$student-absent'));
      }
      await tap(tester, key('attendance-save'));
      await waitFor(tester, find.text('تم حفظ الحضور بنجاح.'));

      await go(tester, 'home');
      await waitFor(tester, stat('stat-records', '3'));
      await go(tester, 'reports');
      await waitFor(tester, stat('count-absent', '3'));

      await go(tester, 'attendance-history');
      await tap(tester, key('correct-$lecture-${students[0]}'));
      await tester.pumpAndSettle();
      await tap(tester, key('correct-present'));
      await tester.pumpAndSettle();
      await tap(tester, key('confirm-yes'));
      await waitFor(tester, find.text('تم تعديل الحضور.'));
      await go(tester, 'reports');
      await waitFor(tester, stat('count-absent', '2'));
      expect(stat('count-present', '1'), findsOneWidget);
      await go(tester, 'home');
      await waitFor(tester, stat('stat-records', '3'));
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
  }, timeout: _slow);
}
