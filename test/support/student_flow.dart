import 'dart:async';
import 'dart:io';

import 'package:aiu_lecture_attendance/database/database_helper.dart';
import 'package:aiu_lecture_attendance/main.dart';
import 'package:aiu_lecture_attendance/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'auth_flow.dart';

void studentFlowTests() {
  testWidgets(
    'FR6 FR7 FR11 student permissions, validation, live search and reopening',
    (tester) async {
      await tester.runAsync(() async {
        const password = String.fromEnvironment('DEMO_PASSWORD');
        final path = p.join(
          (await Directory.systemTemp.createTemp('aiu-students-')).path,
          'test.db',
        );
        var db = await DatabaseHelper.open(path: path);
        addTearDown(() => db.close());
        await db.update('users', {
          'email': 'Shared@example.test',
        }, where: "username = 'admin'");
        Future<void> tap(Finder target) async {
          await tester.ensureVisible(target);
          await tester.pumpAndSettle();
          await tester.tap(target);
          await tester.pump();
          await waitFor(
            tester,
            find.byType(CircularProgressIndicator),
            absent: true,
          );
        }

        Future<void> enter(String key, String value) async {
          final field = find.byKey(Key('student-$key'));
          await tester.ensureVisible(field);
          await tester.pumpAndSettle();
          await tester.tap(field);
          await tester.pumpAndSettle();
          await tester.enterText(field, value);
          await tester.pumpAndSettle();
        }

        Future<void> open(String role) async {
          await tester.pumpWidget(AttendanceApp(auth: AuthProvider(db)));
          await tester.pumpAndSettle();
          await signIn(tester, role, password);
          await tap(find.byKey(const Key('drawer-open')));
          final link = find.byKey(const Key('menu/students'));
          await tester.ensureVisible(link);
          await tester.pumpAndSettle();
          await tester.tap(link);
          await waitFor(
            tester,
            find.byKey(const Key('student-search')),
            settle: false,
          );
          await waitFor(
            tester,
            find.byType(CircularProgressIndicator),
            absent: true,
          );
        }

        final add = find.text('إضافة طالب');
        final save = find.text('حفظ الطالب');
        // Simulate an unavailable table in this test's temporary database.
        await db.execute('ALTER TABLE students RENAME TO unavailable_students');
        await open('registrar');
        final error = find.text('تعذر تحميل الطلاب.');
        expect(error, findsOneWidget);
        await db.execute('ALTER TABLE unavailable_students RENAME TO students');
        // Hold the real query until the loading state has been rendered.
        final resume = Completer<void>();
        final pending = db.transaction((_) => resume.future);
        try {
          await tester.tap(find.text('إعادة المحاولة'));
          await tester.pump();
          expect(find.byType(CircularProgressIndicator), findsOneWidget);
          expect(error, findsNothing);
        } finally {
          resume.complete();
          await pending;
        }
        await waitFor(tester, find.text('لا يوجد طلاب مسجلون بعد.'));
        expect(add, findsOneWidget);
        expect(Directionality.of(tester.element(add)), TextDirection.rtl);
        expect(find.text('لا يوجد طلاب مسجلون بعد.'), findsOneWidget);
        await tap(add);
        await tap(save);
        expect(find.text('أدخل الرقم الجامعي'), findsOneWidget);
        expect(find.text('أدخل الاسم الكامل'), findsOneWidget);
        await enter('number', '00123');
        await enter('name', 'ريم علي');
        for (final bad in ['bad.test', 'a@b', ' a@b.test']) {
          await enter('email', bad);
          await tap(save);
          expect(find.textContaining('دون مسافات'), findsOneWidget);
        }
        await enter('email', 'Shared@example.test');
        expect(find.textContaining('دون مسافات'), findsNothing);
        await enter('phone', '0912345678');
        await enter('department', 'المعلوماتية');
        await enter('year', '2026');
        await tap(save);
        expect(find.text('ريم علي'), findsOneWidget);
        await enter('search', 'سامي');
        expect(find.text('لا توجد نتائج مطابقة.'), findsOneWidget);
        await tap(add);
        await enter('number', '00123');
        await enter('name', 'سامي حسن');
        await tap(save);
        expect(find.text('الرقم الجامعي مستخدم بالفعل'), findsOneWidget);
        await enter('number', '00456');
        await enter('email', 'shared@EXAMPLE.test');
        await tap(save);
        expect(find.text('البريد الإلكتروني مستخدم بالفعل'), findsOneWidget);
        expect(await db.query('students'), hasLength(1));
        await tap(find.text('إلغاء'));
        expect(find.text('لا توجد نتائج مطابقة.'), findsOneWidget);
        await tap(add);
        await enter('number', '00456');
        await enter('name', 'سامي حسن');
        await tap(save);
        expect(find.text('سامي حسن'), findsOneWidget);
        expect(find.text('ريم علي'), findsNothing);
        await enter('search', '012');
        expect(
          tester
              .widget<TextField>(find.byKey(const Key('student-search')))
              .controller!
              .text,
          '012',
        );
        expect(find.text('سامي حسن'), findsNothing);
        expect(find.text('ريم علي'), findsOneWidget);
        final clear = find.byTooltip('مسح البحث');
        final semantics = tester.ensureSemantics();
        try {
          final input = find.byKey(const Key('student-search'));
          expect(
            tester.getSemantics(clear).id,
            isNot(tester.getSemantics(input).id),
          );
        } finally {
          semantics.dispose();
        }
        await tap(clear);
        expect(find.text('سامي حسن'), findsOneWidget);
        expect(find.text('ريم علي'), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
        await db.close();
        db = await DatabaseHelper.open(path: path, demoPassword: '');
        await open('admin');
        for (final value in [
          'ريم علي',
          '00123',
          'Shared@example.test',
          '0912345678',
          'المعلوماتية',
          '2026',
          'سامي حسن',
          '00456',
        ]) {
          expect(find.textContaining(value), findsOneWidget);
        }
        expect(await db.query('students'), hasLength(2));
        await tap(add);
        await enter('number', '00789');
        await enter('name', 'ليلى أحمد');
        await enter('email', 'École@example.test');
        await tap(save);
        expect(find.text('ليلى أحمد'), findsOneWidget);
        await tap(add);
        await enter('number', '00790');
        await enter('name', 'علي أحمد');
        await enter('email', 'école@EXAMPLE.test');
        await tap(save);
        expect(find.text('البريد الإلكتروني مستخدم بالفعل'), findsOneWidget);
        expect(await db.query('students'), hasLength(3));
        await tap(find.text('إلغاء'));
        for (final role in ['instructor', 'supervisor']) {
          await tap(find.byKey(const Key('logout')));
          await signIn(tester, role, password);
          Navigator.of(tester.element(find.byKey(const Key('logout'))))
              .pushNamed('/students');
          await tester.pumpAndSettle();
          expect(find.byKey(const Key('access-denied')), findsOneWidget);
          expect(add, findsNothing);
        }
      });
    },
  );
}
