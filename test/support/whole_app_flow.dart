import 'dart:io';

import 'package:aiu_lecture_attendance/database/database_helper.dart';
import 'package:aiu_lecture_attendance/main.dart';
import 'package:aiu_lecture_attendance/providers/auth_provider.dart';
import 'package:aiu_lecture_attendance/utils/date_helpers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'auth_flow.dart';

const _password = String.fromEnvironment('DEMO_PASSWORD');

/// Issue #19: the four parts working together. Every record is created through
/// the app's own pages, in one run without a restart. The test only reads the
/// database, to find ids and to check what was stored.
void wholeAppFlowTests() {
  testWidgets(
    'records flow from accounts and subjects to attendance and reports',
    (tester) async {
      await tester.runAsync(() async {
        final dir = await Directory.systemTemp.createTemp('aiu-whole-');
        final path = p.join(dir.path, 'test.db');
        var db = await DatabaseHelper.open(path: path);
        addTearDown(() => db.close());
        final spinner = find.byType(CircularProgressIndicator);
        Finder key(String name) => find.byKey(Key(name));

        /// Waits until no page is loading. A loading circle may appear a moment
        /// after a tap, so it must stay away for a few frames.
        Future<void> idle() async {
          final deadline = DateTime.now().add(const Duration(seconds: 45));
          for (var quiet = 0; quiet < 4;) {
            await Future<void>.delayed(const Duration(milliseconds: 20));
            await tester.pump(const Duration(milliseconds: 100));
            quiet = spinner.evaluate().isEmpty ? quiet + 1 : 0;
            expect(DateTime.now().isBefore(deadline), isTrue);
          }
          await tester.pumpAndSettle();
        }

        Future<void> tap(Finder target) async {
          FocusManager.instance.primaryFocus?.unfocus();
          await idle();
          await waitFor(tester, target);
          await Scrollable.ensureVisible(
            tester.element(target),
            alignment: 0.5,
          );
          await tester.pumpAndSettle();
          await waitFor(tester, target.hitTestable());
          await tester.tap(target);
          await idle();
        }

        Future<void> enter(Map<String, String> values) async {
          for (final MapEntry(key: name, :value) in values.entries) {
            await tap(key(name));
            await tester.enterText(key(name), value);
            await tester.pumpAndSettle();
          }
        }

        /// Opens the list [field] and takes the option containing [label].
        Future<void> choose(Finder field, String label) async {
          await tap(field);
          await tester.tap(find.textContaining(label).last);
          await tester.pumpAndSettle();
        }

        Future<void> go(String page) async {
          await tap(key('drawer-open'));
          await tap(key('menu/$page'));
        }

        Future<int> id(String table, String column, String value) async =>
            (await db.query(
                  table,
                  where: '$column = ?',
                  whereArgs: [value],
                )).single['id']
                as int;

        Finder inside(String card, String text) =>
            find.descendant(of: key(card), matching: find.textContaining(text));

        await tester.pumpWidget(AttendanceApp(auth: AuthProvider(db)));
        await tester.pumpAndSettle();
        await signIn(tester, 'admin', _password);
        await waitFor(tester, inside('stat-students', '0'));

        // Account -> instructor, and subject -> section.
        await go('users');
        await enter({
          'staff-username': 'huda',
          'staff-full-name': 'هدى سالم',
          'staff-password': _password,
        });
        await choose(key('staff-role'), 'المدرس');
        await tap(key('staff-save'));
        await waitFor(tester, find.text('تم إنشاء الحساب بنجاح.'));
        await go('instructors');
        await tap(key('instructor-add'));
        await choose(key('instructor-account'), '(huda)');
        await enter({'instructor-number': 'E7'});
        await tap(key('instructor-save'));
        await waitFor(tester, find.text('هدى سالم (huda)'));
        await go('subjects');
        await tap(key('subject-add'));
        await enter({
          'subject-code': 'DB201',
          'subject-name': 'قواعد',
          'subject-hours': '3',
        });
        await tap(key('subject-save'));
        await waitFor(tester, find.text('قواعد'));
        await go('sections');
        await choose(key('section-subject'), 'DB201');
        await choose(key('section-instructor'), '(huda)');
        await enter({
          'section-semester': 'الأول',
          'section-year': '2026-2027',
          'section-number': '1',
        });
        await tap(key('section-save'));
        await waitFor(tester, find.text('قواعد (DB201) · الشعبة 1'));

        // Students -> section roster.
        await go('students');
        for (final (number, name) in [('3001', 'ليلى'), ('3002', 'سامي')]) {
          await tap(find.text('إضافة طالب'));
          await enter({'student-number': number, 'student-name': name});
          await tap(find.text('حفظ الطالب'));
          await waitFor(tester, key('student-open-$number'));
        }
        await go('enrollments');
        await choose(key('enrollment-section'), 'DB201');
        for (final number in ['3001', '3002']) {
          await choose(key('enrollment-student'), number);
          await tap(key('enroll'));
          await waitFor(
            tester,
            find.descendant(
              of: key('roster'),
              matching: find.textContaining(number),
            ),
          );
        }

        // Two lectures today, one hour each.
        await go('lectures');
        final today = isoDate(DateTime.now());
        for (final (topic, start, end) in [
          ('المحاضرة الأولى', '09:00', '10:00'),
          ('المحاضرة الثانية', '10:00', '11:00'),
        ]) {
          await tap(key('add-lecture'));
          await choose(key('lecture-section'), 'DB201');
          await enter({
            'lecture-date': today,
            'lecture-start': start,
            'lecture-end': end,
            'lecture-topic': topic,
          });
          await tap(key('save-lecture'));
          await waitFor(tester, find.text(topic));
        }
        final first = await id('lectures', 'topic', 'المحاضرة الأولى');
        final second = await id('lectures', 'topic', 'المحاضرة الثانية');
        final layla = await id('students', 'student_number', '3001');
        final sami = await id('students', 'student_number', '3002');

        // Attendance: Layla comes to the first lecture only.
        for (final (lecture, state) in [
          (first, 'present'),
          (second, 'absent'),
        ]) {
          await go('attendance');
          await tap(key('lecture-$lecture'));
          await tap(key('status-$layla-$state'));
          await tap(key('status-$sami-absent'));
          await tap(key('attendance-save'));
          await waitFor(tester, find.text('تم حفظ الحضور بنجاح.'));
        }

        Future<void> report(String number, String attendance) async {
          await go('reports');
          await choose(key('report-subject-null'), 'DB201');
          await choose(key('report-student-null'), number);
          await waitFor(tester, inside('percent-attendance', attendance));
        }

        await report('3001', '50.00%');
        await report('3002', '0.00%');

        // Student details show the subject and both records.
        await go('students');
        await tap(key('student-open-3001'));
        await waitFor(tester, find.text('المواد المسجل فيها'));
        // One registered subject and two attendance rows carry this name.
        expect(find.text('قواعد (DB201) · الشعبة 1'), findsNWidgets(3));
        expect(find.text('حاضر'), findsOneWidget);
        expect(find.text('غائب'), findsOneWidget);

        // A correction reaches the reports.
        await go('attendance-history');
        await tap(key('correct-$first-$sami'));
        await tap(key('correct-late'));
        await tap(key('confirm-yes'));
        await waitFor(tester, find.text('تم تعديل الحضور.'));
        await report('3002', '50.00%');

        // A longer first lecture changes the weights: 2 of 3 hours.
        await go('lectures');
        await tap(find.text('المحاضرة الأولى'));
        await tap(find.text('تعديل المحاضرة'));
        await enter({'lecture-start': '08:00'});
        await tap(key('save-lecture'));
        await waitFor(tester, find.textContaining('08:00').last);
        await tap(find.text('إغلاق'));
        await report('3001', '66.67%');

        // A cancelled lecture leaves the reports, and takes no attendance.
        await go('lectures');
        await tap(find.text('المحاضرة الثانية'));
        await tap(find.text('إلغاء المحاضرة'));
        await tap(find.text('تأكيد الإلغاء'));
        await waitFor(tester, find.text('الحالة: ملغاة'));
        await tap(find.text('إغلاق'));
        await report('3001', '100.00%');
        await go('attendance');
        await waitFor(tester, key('lecture-$second'));
        expect(
          tester.widget<ListTile>(key('lecture-$second')).enabled,
          isFalse,
        );

        // Changed academic records appear everywhere they are used.
        await go('subjects');
        await tap(key('subject-edit-DB201'));
        await enter({'subject-name': 'قواعد البيانات'});
        await tap(key('subject-save'));
        await waitFor(tester, find.text('قواعد البيانات'));
        await go('sections');
        await waitFor(tester, find.text('قواعد البيانات (DB201) · الشعبة 1'));
        await go('students');
        await tap(key('student-open-3002'));
        await tap(key('student-active'));
        await tap(key('confirm-yes'));
        await waitFor(tester, find.text('الحالة: معطّل'));
        await go('enrollments');
        await choose(key('enrollment-section'), 'DB201');
        await tap(key('enrollment-student'));
        await tester.pumpAndSettle();
        // Sami stays on the roster, but can no longer be chosen.
        expect(find.textContaining('(3001)'), findsWidgets);
        expect(find.textContaining('(3002)'), findsOneWidget);
        await tester.tap(find.textContaining('(3001)').last);
        await tester.pumpAndSettle();

        await go('home');
        for (final (card, total) in [
          ('students', '2'),
          ('subjects', '1'),
          ('sections', '1'),
          ('lectures', '2'),
          ('records', '4'),
        ]) {
          await waitFor(tester, inside('stat-$card', total));
        }

        // Everything is still there after closing, and the new instructor
        // reaches the lecture with the account made at the start.
        await tester.pumpWidget(const SizedBox.shrink());
        await db.close();
        db = await DatabaseHelper.open(path: path, demoPassword: '');
        await tester.pumpWidget(AttendanceApp(auth: AuthProvider(db)));
        await tester.pumpAndSettle();
        await signIn(tester, 'huda', _password);
        await go('attendance');
        await tap(key('lecture-$first'));
        await waitFor(tester, find.textContaining('الحضور محفوظ'));
        final saved = await db.query('attendance', orderBy: 'id');
        expect(
          [for (final row in saved) row['attendance_status']],
          ['present', 'late', 'absent', 'absent'],
        );
      });
    },
    timeout: const Timeout(Duration(minutes: 8)),
  );
}
