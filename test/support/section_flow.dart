import 'dart:io';

import 'package:aiu_lecture_attendance/database/database_helper.dart';
import 'package:aiu_lecture_attendance/main.dart';
import 'package:aiu_lecture_attendance/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'auth_flow.dart';

const _password = String.fromEnvironment('DEMO_PASSWORD');

void sectionFlowTests() {
  late Database db;
  late String path;
  late int subject;
  late int firstUser;

  setUp(() async {
    final dir = await Directory.systemTemp.createTemp('aiu-section-');
    path = p.join(dir.path, 'test.db');
    db = await DatabaseHelper.open(path: path);

    firstUser =
        (await db.query('users', where: "username = 'instructor'")).single['id']
            as int;
    await db.insert('instructors', {'user_id': firstUser});
    subject = await db.insert('subjects', {
      'subject_code': 'CS1',
      'subject_name': 'البرمجة',
    });
  });
  tearDown(() => db.close());

  Finder field(String name) => find.byKey(Key(name));
  Future<void> tap(WidgetTester tester, Finder target) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await Scrollable.ensureVisible(tester.element(target), alignment: 0.5);
    await tester.pumpAndSettle();
    await waitFor(tester, target.hitTestable());
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> navigateToSections(WidgetTester tester, String role) async {
    await tester.pumpWidget(AttendanceApp(auth: AuthProvider(db)));
    await tester.pumpAndSettle();
    await signIn(tester, role, _password);
    await tap(tester, field('drawer-open'));
    await tester.ensureVisible(field('menu/sections'));
    await tester.pumpAndSettle();
    await tester.tap(field('menu/sections'));
    await tester.pump();
  }

  Future<void> open(WidgetTester tester, String role) async {
    await navigateToSections(tester, role);
    await waitFor(tester, field('section-save'));
    expect(find.text('ستتوفر هذه الوحدة بعد اكتمال تنفيذها.'), findsNothing);
    expect(
      Directionality.of(tester.element(field('section-save'))),
      TextDirection.rtl,
    );
  }

  Future<void> choose(WidgetTester tester, String key, String label) async {
    await tap(tester, field(key));
    await tap(tester, find.text(label).last);
  }

  testWidgets('successful retry clears the sections load error', (
    tester,
  ) async {
    await tester.runAsync(() async {
      // Only the isolated test database is affected. Restore it before retrying.
      await db.execute('ALTER TABLE subjects RENAME TO unavailable_subjects');
      await navigateToSections(tester, 'admin');
      final error = find.textContaining('تعذر تحميل بيانات الشعب.');
      await waitFor(tester, error);
      expect(field('section-save'), findsNothing);
      await db.execute('ALTER TABLE unavailable_subjects RENAME TO subjects');
      await tester.tap(error);
      await tester.pump();
      await waitFor(tester, field('section-save'));
      expect(error, findsNothing);
    });
  });

  testWidgets(
    'create a section, reject stale references and duplicates, reopen as admin',
    (tester) async {
      await tester.runAsync(() async {
        final stale = await db.insert('subjects', {
          'subject_code': 'CS2',
          'subject_name': 'الشبكات',
        });

        final secondUser = await db.rawInsert(
          '''
          INSERT INTO users (username, full_name, password_hash, user_type)
          SELECT 'instructor2', full_name, password_hash, user_type FROM users WHERE id = ?
        ''',
          [firstUser],
        );
        final instructor = await db.insert('instructors', {
          'user_id': secondUser,
        });
        expect(instructor, isNot(subject));
        const firstLabel = 'المدرس التجريبي (instructor)';
        const secondLabel = 'المدرس التجريبي (instructor2)';
        await open(tester, 'registrar');
        await tap(tester, field('section-save'));
        expect(find.text('اختر المادة'), findsOneWidget);
        expect(find.text('اختر المدرس'), findsOneWidget);
        expect(find.text('أدخل الفصل الدراسي'), findsOneWidget);
        expect(find.text('أدخل العام الدراسي'), findsOneWidget);
        await choose(tester, 'section-subject', 'الشبكات (CS2)');
        await tap(tester, field('section-instructor'));
        expect(find.text(firstLabel), findsWidgets);
        expect(find.text(secondLabel), findsWidgets);
        await tap(tester, find.text(firstLabel).last);
        await tester.enterText(field('section-semester'), 'الأول');
        await tester.enterText(field('section-year'), '2026-2027');
        await tap(tester, field('section-save'));
        expect(find.text('أدخل رقم الشعبة'), findsOneWidget);
        await tester.enterText(field('section-number'), ' 3 ');
        await waitFor(tester, find.text(' 3 '));
        await db.delete('subjects', where: 'id = ?', whereArgs: [stale]);
        await tap(tester, field('section-save'));
        await waitFor(
          tester,
          find.text('تحقق من المادة والمدرس ثم أعد المحاولة.'),
        );
        expect(await db.query('sections'), isEmpty);
        await choose(tester, 'section-subject', 'البرمجة (CS1)');
        await db.update(
          'users',
          {'is_active': 0},
          where: 'id = ?',
          whereArgs: [firstUser],
        );
        await tap(tester, field('section-save'));
        await waitFor(tester, find.text(firstLabel), absent: true);
        expect(
          find.text('تحقق من المادة والمدرس ثم أعد المحاولة.'),
          findsOneWidget,
        );
        expect(await db.query('sections'), isEmpty);
        await choose(tester, 'section-instructor', secondLabel);
        await tap(tester, field('section-save'));
        final saved = find.text('البرمجة (CS1) · الشعبة 3');
        final details = find.text(
          '$secondLabel · الأول · \u20662026-2027\u2069',
        );
        await waitFor(tester, saved);
        expect(details, findsOneWidget);
        expect(
          (await db.query('sections')).single,
          containsPair('instructor_id', instructor),
        );
        expect(
          (await db.query('sections')).single,
          containsPair('subject_id', subject),
        );
        await tap(tester, field('section-number'));
        await tester.enterText(field('section-number'), '3');
        await tester.pumpAndSettle();
        expect(find.text('3'), findsOneWidget);
        await tap(tester, field('section-save'));
        await waitFor(
          tester,
          find.text('هذه الشعبة مسجلة مسبقاً لهذه المادة والفترة الدراسية.'),
        );
        expect(saved, findsOneWidget);
        expect(await db.query('sections'), hasLength(1));
        await tester.pumpWidget(const SizedBox.shrink());
        await db.close();
        db = await DatabaseHelper.open(path: path, demoPassword: '');
        await open(tester, 'admin');
        expect(saved, findsOneWidget);
        expect(details, findsOneWidget);
      });
    },
  );
}
