import 'dart:io';

import 'package:aiu_lecture_attendance/database/database_helper.dart';
import 'package:aiu_lecture_attendance/main.dart';
import 'package:aiu_lecture_attendance/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'auth_flow.dart';

const _password = String.fromEnvironment('DEMO_PASSWORD');
void lectureFlowTests() {
  testWidgets(
    'schedule lectures, validate input, filter live and reopen only own lectures',
    (tester) async {
      await tester.runAsync(() async {
        final dir = await Directory.systemTemp.createTemp('aiu-lecture-');
        final path = p.join(dir.path, 'test.db');
        var db = await DatabaseHelper.open(path: path);
        addTearDown(() => db.close());
        final own =
            (await db.query(
                  'users',
                  where: "username='instructor'",
                )).single['id']
                as int;
        final other = await db.rawInsert(
          """
 INSERT INTO users (username,full_name,password_hash,user_type)
 SELECT 'teacher2',full_name,password_hash,user_type FROM users WHERE id=?
 """,
          [own],
        );
        Future<int> section(int user, String code, String name) async {
          final subject = await db.insert('subjects', {
            'subject_code': code,
            'subject_name': name,
          });
          final teacher = await db.insert('instructors', {'user_id': user});
          return db.insert('sections', {
            'section_number': '1',
            'semester': 'الأول',
            'academic_year': '2026-2027',
            'instructor_id': teacher,
            'subject_id': subject,
          });
        }

        final first = await section(own, 'CS1', 'البرمجة');
        final second = await section(other, 'CS2', 'الشبكات');
        await db.insert('lectures', {
          'section_id': second,
          'lecture_date': '2027-03-02',
          'start_time': '14:00',
          'end_time': '15:00',
          'topic': 'بروتوكولات الاتصال',
        });
        Finder key(String k) => find.byKey(Key(k));
        Future<void> tap(Finder f) async {
          FocusManager.instance.primaryFocus?.unfocus();
          await tester.pumpAndSettle();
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
          await tap(key('menu/lectures'));
          expect(key('lecture-schedule'), findsOneWidget);
          await waitFor(tester, key('filter-day'));
          expect(
            Directionality.of(tester.element(key('filter-day'))),
            TextDirection.rtl,
          );
        }

        Future<void> choose(String k, String label) async {
          await tap(key(k));
          await tap(find.textContaining(label).last);
        }

        Future<void> enter(String k, String value) async {
          await tap(key(k));
          await tester.enterText(key(k), value);
          await tester.pumpAndSettle();
        }

        final mine = find.text('مقدمة في البرمجة');
        final theirs = find.text('بروتوكولات الاتصال');
        await open('registrar');
        expect(theirs, findsOneWidget);
        await tap(key('add-lecture'));
        final semantics = tester.ensureSemantics();
        try {
          for (final (name, label, dialog) in [
            ('date', 'تاريخ المحاضرة', DatePickerDialog),
            ('start', 'وقت البداية', TimePickerDialog),
            ('end', 'وقت النهاية', TimePickerDialog),
          ]) {
            final picker = find.byTooltip('اختر $label');
            await Scrollable.ensureVisible(
              tester.element(picker),
              alignment: 0.5,
            );
            await tester.pumpAndSettle();
            final input = tester.getSemantics(key('lecture-$name'));
            final button = tester.getSemantics(picker);
            expect(button.id, isNot(input.id), reason: label);
            expect(input.label, contains(label));
            expect(input.flagsCollection.isTextField, isTrue);
            expect(button.flagsCollection.isButton, isTrue);
            tester.semantics.tap(
              find.semantics.byPredicate((node) => node.id == button.id),
            );
            await tester.pumpAndSettle();
            expect(find.byType(dialog), findsOneWidget);
            Navigator.pop(tester.element(find.byType(dialog)));
            await tester.pumpAndSettle();
          }
        } finally {
          semantics.dispose();
        }
        await tap(key('save-lecture'));
        expect(find.text('اختر الشعبة'), findsWidgets);
        expect(find.text('أدخل تاريخ المحاضرة'), findsOneWidget);
        expect(find.text('أدخل وقت البداية'), findsOneWidget);
        expect(find.text('أدخل وقت النهاية'), findsOneWidget);
        await choose('lecture-section', 'CS1');
        await enter('lecture-date', '2027-02-29');
        await enter('lecture-start', '09:00');
        await enter('lecture-end', '08:30');
        await tap(key('save-lecture'));
        expect(find.text('أدخل تاريخاً صحيحاً'), findsOneWidget);
        expect(find.text('يجب أن تكون النهاية بعد البداية'), findsOneWidget);
        expect(await db.query('lectures'), hasLength(1));
        await enter('lecture-date', '٢٠٢٧-٠٣-٠١');
        await enter('lecture-end', '10:30');
        await enter('lecture-topic', 'مقدمة في البرمجة');
        await tap(key('save-lecture'));
        await waitFor(tester, key('filter-day'));
        expect(mine, findsOneWidget);
        expect(theirs, findsOneWidget);
        final row = (await db.query(
          'lectures',
          where: 'section_id=?',
          whereArgs: [first],
        )).single;
        expect(row['lecture_date'], '2027-03-01');
        expect(row['start_time'], '09:00');
        expect(row['end_time'], '10:30');
        expect(row['status'], 'scheduled');
        final count = (await db.query('lectures')).length;
        await tap(key('add-lecture'));
        await choose('lecture-section', 'CS1');
        await enter('lecture-date', '2027-03-01');
        await enter('lecture-start', '09:00');
        await enter('lecture-end', '10:30');
        await enter('lecture-topic', 'مقدمة في البرمجة');
        await tap(key('save-lecture'));
        await waitFor(tester, find.text('هذه المحاضرة مسجلة مسبقاً.'));
        expect(await db.query('lectures'), hasLength(count));
        await tap(find.byType(BackButton));
        expect(mine, findsOneWidget);
        await choose('filter-day', '2027-03-01');
        expect(mine, findsOneWidget);
        expect(theirs, findsNothing);
        await choose('filter-subject', 'CS2');
        expect(find.text('لا توجد محاضرات مطابقة.'), findsOneWidget);
        expect(mine, findsNothing);
        await choose('filter-day', 'كل الأيام');
        expect(theirs, findsOneWidget);
        expect(mine, findsNothing);
        await choose('filter-subject', 'كل المواد');
        await choose('filter-instructor', '(instructor)');
        expect(theirs, findsNothing);
        expect(mine, findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
        await db.close();
        db = await DatabaseHelper.open(path: path, demoPassword: '');
        await open('instructor');
        expect(key('add-lecture'), findsNothing);
        expect(theirs, findsNothing);
        expect(mine, findsOneWidget);
        await tap(mine);
        final dialog = find.byType(AlertDialog);
        expect(dialog, findsOneWidget);
        for (final detail in [
          'تفاصيل المحاضرة',
          'البرمجة (CS1) · الشعبة 1',
          '2027-03-01',
          '09:00',
          '10:30',
          'الموضوع: مقدمة في البرمجة',
          'الحالة: مجدولة',
        ]) {
          expect(
            find.descendant(of: dialog, matching: find.textContaining(detail)),
            findsOneWidget,
          );
        }
      });
    },
  );
}
