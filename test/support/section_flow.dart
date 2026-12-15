import 'dart:io';

import 'package:aiu_lecture_attendance/database/database_helper.dart';
import 'package:aiu_lecture_attendance/main.dart';
import 'package:aiu_lecture_attendance/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'auth_flow.dart';

const _password = String.fromEnvironment('DEMO_PASSWORD');

void sectionFlowTests() {
  testWidgets(
    'create a section, reject stale references and duplicates, reopen as admin',
    (tester) async {
      await tester.runAsync(() async {
        final dir = await Directory.systemTemp.createTemp('aiu-section-');
        final path = p.join(dir.path, 'test.db');
        var db = await DatabaseHelper.open(path: path);
        addTearDown(() => db.close());
        final instructor = await db.insert('instructors', {
          'user_id': (await db.query(
            'users',
            where: "username = 'instructor'",
          )).single['id'],
        });
        final subject = await db.insert('subjects', {
          'subject_code': 'CS1',
          'subject_name': 'البرمجة',
        });
        final stale = await db.insert('subjects', {
          'subject_code': 'CS2',
          'subject_name': 'الشبكات',
        });
        Finder field(String name) => find.byKey(Key(name));
        Future<void> tap(Finder target) async {
          FocusManager.instance.primaryFocus?.unfocus();
          await tester.pumpAndSettle();
          await Scrollable.ensureVisible(
            tester.element(target),
            alignment: 0.5,
          );
          await tester.pumpAndSettle();
          await waitFor(tester, target.hitTestable());
          await tester.tap(target);
          await tester.pumpAndSettle();
        }

        Future<void> open(String role) async {
          await tester.pumpWidget(AttendanceApp(auth: AuthService(db)));
          await tester.pumpAndSettle();
          await signIn(tester, role, _password);
          await tap(field('drawer-open'));
          await tester.ensureVisible(field('menu/sections'));
          await tester.pumpAndSettle();
          await tester.tap(field('menu/sections'));
          await tester.pump();
          await waitFor(tester, field('section-save'));
          expect(
            find.text('ستتوفر هذه الوحدة بعد اكتمال تنفيذها.'),
            findsNothing,
          );
          expect(
            Directionality.of(tester.element(field('section-save'))),
            TextDirection.rtl,
          );
        }

        Future<void> choose(String key, String label) async {
          await tap(field(key));
          await tap(find.text(label).last);
        }

        await open('registrar');
        await tap(field('section-save'));
        expect(find.text('اختر المادة'), findsOneWidget);
        expect(find.text('اختر المدرس'), findsOneWidget);
        await choose('section-subject', 'الشبكات (CS2)');
        await choose('section-instructor', 'المدرس التجريبي');
        await tester.enterText(field('section-semester'), 'الأول');
        await tester.enterText(field('section-year'), '2026-2027');
        await tap(field('section-save'));
        expect(find.text('أدخل رقم الشعبة'), findsOneWidget);
        await tester.enterText(field('section-number'), ' 3 ');
        await waitFor(tester, find.text(' 3 '));
        await db.delete('subjects', where: 'id = ?', whereArgs: [stale]);
        await tap(field('section-save'));
        await waitFor(
          tester,
          find.text('تحقق من المادة والمدرس ثم أعد المحاولة.'),
        );
        expect(await db.query('sections'), isEmpty);
        await choose('section-subject', 'البرمجة (CS1)');
        await tap(field('section-save'));
        final saved = find.text('البرمجة (CS1) · الشعبة 3');
        await waitFor(tester, saved);
        expect(
          (await db.query('sections')).single,
          containsPair('instructor_id', instructor),
        );
        expect(
          (await db.query('sections')).single,
          containsPair('subject_id', subject),
        );
        await tap(field('section-number'));
        await tester.enterText(field('section-number'), '3');
        await tester.pumpAndSettle();
        expect(find.text('3'), findsOneWidget);
        await tap(field('section-save'));
        await waitFor(
          tester,
          find.text('هذه الشعبة مسجلة مسبقاً لهذه المادة والفترة الدراسية.'),
        );
        expect(saved, findsOneWidget);
        expect(await db.query('sections'), hasLength(1));
        await tester.pumpWidget(const SizedBox.shrink());
        await db.close();
        db = await DatabaseHelper.open(path: path, demoPassword: '');
        await open('admin');
        expect(saved, findsOneWidget);
        expect(
          find.text('المدرس التجريبي · الأول · \u20662026-2027\u2069'),
          findsOneWidget,
        );
      });
    },
  );
}
