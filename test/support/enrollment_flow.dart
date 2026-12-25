import 'dart:io';

import 'package:aiu_lecture_attendance/database/database_helper.dart';
import 'package:aiu_lecture_attendance/main.dart';
import 'package:aiu_lecture_attendance/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'auth_flow.dart';

const _password = String.fromEnvironment('DEMO_PASSWORD');

void enrollmentFlowTests() {
  testWidgets(
    'register, switch rosters, reject failed writes and persist withdrawal',
    (tester) async {
      await tester.runAsync(() async {
        final dir = await Directory.systemTemp.createTemp('aiu-enrollment-');
        final path = p.join(dir.path, 'test.db');
        var db = await DatabaseHelper.open(path: path);
        addTearDown(() => db.close());
        final teacher = await db.insert('instructors', {
          'user_id': (await db.query(
            'users',
            where: "username='instructor'",
          )).single['id'],
        });
        final subject = await db.insert('subjects', {
          'subject_code': 'CS1',
          'subject_name': 'البرمجة',
        });
        Future<int> section(String number) => db.insert('sections', {
          'section_number': number,
          'semester': 'الأول',
          'academic_year': '2026-2027',
          'instructor_id': teacher,
          'subject_id': subject,
        });
        final a = await section('1');
        final b = await section('2');
        Future<int> student(String number) => db.insert('students', {
          'student_number': number,
          'full_name': 'نور علي',
        });
        final first = await student('1001');
        final second = await student('1002');
        final stale = await student('1003');
        await db.insert('enrollments', {'student_id': first, 'section_id': b});
        Finder key(String k) => find.byKey(Key(k));
        Future<void> tap(Finder f) async {
          await Scrollable.ensureVisible(tester.element(f), alignment: 0.5);
          await tester.pumpAndSettle();
          await waitFor(tester, f.hitTestable());
          await tester.tap(f);
          await tester.pumpAndSettle();
        }

        Future<void> open(String role) async {
          await tester.pumpWidget(AttendanceApp(auth: AuthProvider(db)));
          await tester.pumpAndSettle();
          await signIn(tester, role, _password);
          await tap(key('drawer-open'));
          await tap(key('menu/enrollments'));
          expect(
            find.text('ستتوفر هذه الوحدة بعد اكتمال تنفيذها.'),
            findsNothing,
          );
          await waitFor(tester, key('enrollment-section'));
          expect(
            Directionality.of(tester.element(key('enrollment-section'))),
            TextDirection.rtl,
          );
        }

        Future<void> choose(String field, String label) async {
          await tap(key('enrollment-$field'));
          await tap(find.textContaining(label).last);
        }

        Future<void> select(String number) async {
          await choose('section', 'الشعبة $number');
          await waitFor(tester, key('roster'));
          final selected = find.descendant(
            of: key('enrollment-section'),
            matching: find.textContaining('الشعبة $number'),
          );
          final paragraph = tester.renderObject<RenderParagraph>(selected);
          expect(paragraph.text.toPlainText(), contains('2026-2027'));
          expect(
            paragraph.size.height,
            greaterThanOrEqualTo(
              paragraph.getMaxIntrinsicHeight(paragraph.size.width),
            ),
            reason: 'The selected section must show its semester and year.',
          );
        }

        Future<void> register(String number) async {
          await choose('student', number);
          await tap(key('enroll'));
        }

        Finder member(String number) => find.descendant(
          of: key('roster'),
          matching: find.text('نور علي ($number)'),
        );
        Future<Map<String, Object?>> record() async => (await db.query(
          'enrollments',
          where: 'section_id = ?',
          whereArgs: [a],
        )).single;
        await open('registrar');
        await select('1');
        expect(find.text('لا يوجد طلاب مسجلون في هذه الشعبة.'), findsOneWidget);
        await register('1002');
        await waitFor(tester, member('1002'));
        final saved = await record();
        expect(saved['student_id'], second);
        expect(saved['status'], 'active');
        await register('1002');
        await waitFor(tester, find.text('الطالب مسجل بالفعل في هذه الشعبة.'));
        expect(member('1002'), findsOneWidget);
        expect(await record(), saved);
        await choose('student', '1003');
        await db.update(
          'students',
          {'is_active': 0},
          where: 'id=?',
          whereArgs: [stale],
        );
        await tap(key('enroll'));
        await waitFor(tester, find.text('الطالب غير متاح للتسجيل.'));
        expect(member('1003'), findsNothing);
        expect(member('1002'), findsOneWidget);
        expect(await record(), saved);
        await select('2');
        expect(member('1002'), findsNothing);
        expect(member('1001'), findsOneWidget);
        await select('1');
        expect(member('1001'), findsNothing);
        await tap(find.text('إلغاء التسجيل'));
        await tap(find.text('تأكيد الإلغاء'));
        await waitFor(tester, find.text('لا يوجد طلاب مسجلون في هذه الشعبة.'));
        expect(member('1002'), findsNothing);
        expect((await record())['status'], 'withdrawn');
        await tester.pumpWidget(const SizedBox.shrink());
        await db.close();
        db = await DatabaseHelper.open(path: path, demoPassword: '');
        await open('admin');
        await select('1');
        expect(member('1002'), findsNothing);
        expect((await record())['status'], 'withdrawn');
        await register('1002');
        await waitFor(tester, member('1002'));
        expect((await record())['id'], saved['id']);
        expect((await record())['status'], 'active');
        await select('2');
        expect(member('1001'), findsOneWidget);
        expect(member('1002'), findsNothing);
      });
    },
  );
}
