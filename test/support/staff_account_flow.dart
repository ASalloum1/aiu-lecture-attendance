import 'dart:io';

import 'package:aiu_lecture_attendance/database/database_helper.dart';
import 'package:aiu_lecture_attendance/main.dart';
import 'package:aiu_lecture_attendance/models/user.dart';
import 'package:aiu_lecture_attendance/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'auth_flow.dart';

const _password = String.fromEnvironment('DEMO_PASSWORD');

void staffAccountFlowTests({bool checkResponsiveLayout = false}) {
  late Database db;
  late String path;

  setUp(() async {
    expect(_password, isNotEmpty);
    final directory = await Directory.systemTemp.createTemp('aiu-staff-');
    path = p.join(directory.path, 'test.db');
    db = await DatabaseHelper.open(path: path);
  });
  tearDown(() => db.close());

  Future<void> start(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(AttendanceApp(auth: AuthProvider(db)));
    await tester.pumpAndSettle();
  }

  if (checkResponsiveLayout) {
    testWidgets(
      'staff form remains usable in RTL at large text and small or landscape sizes',
      (tester) async {
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        await tester.runAsync(() async {
          await start(tester);
          await signIn(tester, 'admin', _password);
          await openAccounts(tester);
          tester.view.devicePixelRatio = 1;
          tester.platformDispatcher.accessibilityFeaturesTestValue =
              const FakeAccessibilityFeatures(disableAnimations: true);
          tester.platformDispatcher.textScaleFactorTestValue = 3.2;
          for (final size in [
            const Size(375, 812),
            const Size(812, 375),
            const Size(1024, 768),
          ]) {
            tester.view.physicalSize = size;
            for (final brightness in Brightness.values) {
              tester.platformDispatcher.platformBrightnessTestValue =
                  brightness;
              await tester.pumpAndSettle();
              await tester.ensureVisible(find.byKey(const Key('staff-email')));
              await tester.enterText(
                find.byKey(const Key('staff-email')),
                'invalid',
              );
              await selectRole(tester, 'موظف شؤون الطلاب');
              await saveAccount(tester);
              expect(find.text('أدخل اسم المستخدم'), findsOneWidget);
              expect(find.text('أدخل الاسم الكامل'), findsOneWidget);
              expect(find.text('أدخل كلمة المرور'), findsOneWidget);
              expect(
                tester
                    .renderObject<RenderParagraph>(
                      find.text(
                        'أدخل بريداً إلكترونياً يحتوي على @ ونقطة دون مسافات',
                      ),
                    )
                    .didExceedMaxLines,
                isFalse,
                reason:
                    'The full Arabic validation message must remain readable',
              );
              expect(tester.takeException(), isNull);
              expect(
                Theme.of(tester.element(find.byKey(const Key('staff-save'))))
                    .brightness,
                brightness,
              );
            }
          }
        });
      },
    );
  }

  testWidgets('admin creates all staff roles and accounts survive reopening', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await start(tester);
      for (final (role, label, allowed, denied) in [
        ('admin', 'المدير', '/users', null),
        ('registrar', 'موظف شؤون الطلاب', '/students', '/reports'),
        ('instructor', 'المدرس', '/attendance', '/students'),
        ('supervisor', 'المشرف', '/reports', '/attendance'),
      ]) {
        await signIn(tester, 'admin', _password);
        await openAccounts(tester);
        expect(
          Directionality.of(
            tester.element(find.byKey(const Key('staff-username'))),
          ),
          TextDirection.rtl,
        );
        await fillAccount(
          tester,
          username: 'new-$role',
          fullName: 'حساب $label',
        );
        await selectRole(tester, label);
        await saveAccount(tester);
        await waitFor(tester, find.text('تم إنشاء الحساب بنجاح.'));
        await tester.tap(find.byKey(const Key('logout')));
        await tester.pumpAndSettle();
        await tester.pumpWidget(const SizedBox.shrink());
        await db.close();
        db = await DatabaseHelper.open(path: path, demoPassword: '');
        await start(tester);
        await signIn(tester, 'new-$role', _password);
        await waitFor(tester, find.text('مرحباً، حساب $label'));
        await tester.tap(find.byKey(const Key('drawer-open')));
        await tester.pumpAndSettle();
        expect(find.byKey(Key('menu$allowed')), findsOneWidget);
        if (denied != null) {
          expect(find.byKey(Key('menu$denied')), findsNothing);
        }
        Navigator.of(tester.element(find.byType(Drawer))).pop();
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('logout')));
        await tester.pumpAndSettle();
      }
    });
  });

  testWidgets(
    'required account details and malformed emails show Arabic errors',
    (tester) async {
      await tester.runAsync(() async {
        await start(tester);
        await signIn(tester, 'admin', _password);
        await openAccounts(tester);
        await saveAccount(tester);
        for (final message in [
          'أدخل اسم المستخدم',
          'أدخل الاسم الكامل',
          'أدخل كلمة المرور',
          'اختر نوع المستخدم',
        ]) {
          expect(find.text(message), findsOneWidget);
        }
        for (final email in [
          'no-at.example.test',
          'no-dot@example',
          'staff @example.test',
          ' staff@example.test',
          'staff@example.test ',
        ]) {
          await fillAccount(tester, email: email);
          await selectRole(tester, 'المدرس');
          await saveAccount(tester);
          expect(
            find.text('أدخل بريداً إلكترونياً يحتوي على @ ونقطة دون مسافات'),
            findsOneWidget,
          );
          expect(find.text('تم إنشاء الحساب بنجاح.'), findsNothing);
        }
        await tester.tap(find.byKey(const Key('logout')));
        await tester.pumpAndSettle();
        await signIn(tester, 'new-staff', _password);
        expect(find.byKey(const Key('login-error')), findsOneWidget);
      });
    },
  );

  testWidgets(
    'duplicate usernames and users emails fail but student-only email is allowed',
    (tester) async {
      await tester.runAsync(() async {
        await db.insert('students', {
          'student_number': 'STAFF-STUDENT',
          'full_name': 'طالب وموظف',
          'email': 'shared@example.test',
        });
        await start(tester);
        await signIn(tester, 'admin', _password);
        await openAccounts(tester);
        await fillAccount(tester, username: 'admin');
        await selectRole(tester, 'المدرس');
        await saveAccount(tester);
        expect(find.text('اسم المستخدم مستخدم بالفعل'), findsOneWidget);
        await fillAccount(tester, email: 'shared@example.test');
        await saveAccount(tester);
        expect(find.text('تم إنشاء الحساب بنجاح.'), findsOneWidget);
        await fillAccount(
          tester,
          username: 'duplicate-email',
          email: 'shared@example.test',
        );
        await selectRole(tester, 'المشرف');
        await saveAccount(tester);
        expect(find.text('البريد الإلكتروني مستخدم بالفعل'), findsOneWidget);
        // Rejection must not replace the first account or save the second one.
        await tester.tap(find.byKey(const Key('logout')));
        await tester.pumpAndSettle();
        await signIn(tester, 'duplicate-email', _password);
        expect(find.byKey(const Key('login-error')), findsOneWidget);
        await signIn(tester, 'new-staff', _password);
        await waitFor(tester, find.text('مرحباً، مستخدم جديد'));
        expect(find.text('المدرس'), findsOneWidget);
      });
    },
  );

  testWidgets('users email duplicates are detected regardless of letter case', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await start(tester);
      await signIn(tester, 'admin', _password);
      await openAccounts(tester);
      await fillAccount(tester, email: 'Case@Example.test');
      await selectRole(tester, 'المدرس');
      await saveAccount(tester);
      expect(find.text('تم إنشاء الحساب بنجاح.'), findsOneWidget);
      await fillAccount(
        tester,
        username: 'case-duplicate',
        email: 'case@example.TEST',
      );
      await selectRole(tester, 'المشرف');
      await saveAccount(tester);
      expect(find.text('البريد الإلكتروني مستخدم بالفعل'), findsOneWidget);
      expect(
        await db.query(
          'users',
          columns: ['username', 'email'],
          where: 'username IN (?, ?)',
          whereArgs: ['new-staff', 'case-duplicate'],
        ),
        [
          {'username': 'new-staff', 'email': 'Case@Example.test'},
        ],
        reason: 'Only the first account exists, with its email as entered',
      );
    });
  });

  testWidgets(
    'anonymous and non-admin users cannot create through UI or service',
    (tester) async {
      await tester.runAsync(() async {
        for (final actor in [null, 'registrar', 'instructor', 'supervisor']) {
          final auth = AuthProvider(db);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpWidget(AttendanceApp(auth: auth));
          await tester.pumpAndSettle();
          if (actor != null) await signIn(tester, actor, _password);
          final navigator = Navigator.of(
            tester.element(find.byType(Scaffold).first),
          );
          navigator.pushNamed('/users');
          await tester.pumpAndSettle();
          expect(find.byKey(const Key('staff-save')), findsNothing);
          expect(
            find.byKey(Key(actor == null ? 'username' : 'access-denied')),
            findsOneWidget,
          );
          await expectLater(
            auth.service.createAccount(
              username: 'forbidden-$actor',
              fullName: 'غير مسموح',
              password: _password,
              role: UserRole.admin,
            ),
            throwsA(
              isA<AccountCreationException>().having(
                (e) => e.message,
                'message',
                'ليس لديك صلاحية لإنشاء حساب.',
              ),
            ),
          );
          if (actor != null) {
            await tester.tap(find.byKey(const Key('logout')));
            await tester.pumpAndSettle();
          }
          await signIn(tester, 'forbidden-$actor', _password);
          expect(find.byKey(const Key('login-error')), findsOneWidget);
        }
        await start(tester);
        await signIn(tester, 'admin', _password);
        await openAccounts(tester);
      });
    },
  );

  testWidgets(
    'successful creation resets inputs and replaces feedback on the next save',
    (tester) async {
      await tester.runAsync(() async {
        await start(tester);
        await signIn(tester, 'admin', _password);
        await openAccounts(tester);
        await fillAccount(tester);
        await selectRole(tester, 'المدرس');
        await saveAccount(tester);
        expect(find.text('تم إنشاء الحساب بنجاح.'), findsOneWidget);
        await saveAccount(tester);
        expect(find.text('تم إنشاء الحساب بنجاح.'), findsNothing);
        for (final message in [
          'أدخل اسم المستخدم',
          'أدخل الاسم الكامل',
          'أدخل كلمة المرور',
          'اختر نوع المستخدم',
        ]) {
          expect(find.text(message), findsOneWidget);
        }
      });
    },
  );
}

Future<void> openAccounts(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('drawer-open')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('menu/users')));
  await tester.pumpAndSettle();
  expect(find.byKey(const Key('staff-username')), findsOneWidget);
}

Future<void> fillAccount(
  WidgetTester tester, {
  String username = 'new-staff',
  String fullName = 'مستخدم جديد',
  String password = _password,
  String email = '',
}) async {
  for (final (key, value) in [
    ('staff-username', username),
    ('staff-full-name', fullName),
    ('staff-password', password),
    ('staff-email', email),
  ]) {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.enterText(find.byKey(Key(key)), value);
  }
  // Text entry reveals the caret with an animated scroll
  // (DrivenScrollActivity), which ignores pointers until it finishes.
  await tester.pumpAndSettle();
}

Future<void> selectRole(WidgetTester tester, String label) async {
  final field = find.byKey(const Key('staff-role'));
  await tester.ensureVisible(field);
  // ensureVisible does not pump: lay out the new scroll offset (and the
  // overlay text selection handles that follow it) before tapping.
  await tester.pumpAndSettle();
  await tester.tap(field);
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

Future<void> saveAccount(WidgetTester tester) async {
  final button = find.byKey(const Key('staff-save'));
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pump();
  await waitFor(tester, find.byType(CircularProgressIndicator), absent: true);
}
