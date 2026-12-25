import 'dart:io';

import 'package:aiu_lecture_attendance/database/database_helper.dart';
import 'package:aiu_lecture_attendance/main.dart';
import 'package:aiu_lecture_attendance/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

const _password = String.fromEnvironment('DEMO_PASSWORD');

// Approved application UI → actual SQLite seam, shared by host and native runs.
void authFlowTests({bool checkResponsiveLayout = false}) {
  late Database db;
  late String path;
  setUpAll(() async {
    expect(_password, isNotEmpty, reason: 'Supply external demo credentials');
    final directory = await Directory.systemTemp.createTemp('aiu-auth-');
    path = p.join(directory.path, 'test.db');
    db = await DatabaseHelper.open(path: path);
  });
  tearDownAll(() => db.close());

  test(
    'AuthProvider notifies listeners and logout invalidates pending login',
    () async {
      final auth = AuthProvider(db);
      addTearDown(auth.dispose);
      final sessions = <String?>[];
      auth.addListener(() => sessions.add(auth.currentUser?.username));
      expect(await auth.login('admin', _password), isTrue);
      expect(sessions, ['admin']);

      final pending = auth.login('registrar', _password);
      auth.logout();
      expect(await pending, isFalse);
      expect(auth.currentUser, isNull);
      expect(sessions, ['admin', null]);
    },
  );

  Future<void> start(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(AttendanceApp(auth: AuthProvider(db)));
    await tester.pumpAndSettle();
  }

  if (checkResponsiveLayout) {
    testWidgets(
      'Arabic login adapts to small, landscape, large-text and dark settings',
      (tester) async {
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        await tester.runAsync(() async {
          tester.view.devicePixelRatio = 1;
          tester.platformDispatcher.accessibilityFeaturesTestValue =
              const FakeAccessibilityFeatures(disableAnimations: true);
          for (final size in [
            const Size(375, 812),
            const Size(812, 375),
            const Size(1024, 768),
          ]) {
            tester.view.physicalSize = size;
            for (final brightness in Brightness.values) {
              tester.platformDispatcher.platformBrightnessTestValue =
                  brightness;
              tester.platformDispatcher.textScaleFactorTestValue = 3.2;
              await start(tester);
              await tester.ensureVisible(find.byKey(const Key('login')));
              await tester.tap(find.byKey(const Key('login')));
              await tester.pumpAndSettle();
              expect(find.text('أدخل اسم المستخدم'), findsOneWidget);
              expect(find.text('أدخل كلمة المرور'), findsOneWidget);
              expect(tester.takeException(), isNull);
              expect(
                Theme.of(tester.element(find.byKey(const Key('login'))))
                    .brightness,
                brightness,
              );
            }
          }
        });
      },
    );
  }

  testWidgets(
    'demo credentials open an Arabic RTL staff session through SQLite',
    (tester) async {
      await tester.runAsync(() async {
        final directory = await Directory.systemTemp.createTemp(
          'aiu-bootstrap-',
        );
        final startupPath = p.join(directory.path, 'app.db');
        final opening = launchApp(databasePath: startupPath);
        addTearDown(() async {
          await opening;
          await (await DatabaseHelper.open(path: startupPath)).close();
        });
        await waitFor(
          tester,
          find.byType(CircularProgressIndicator),
          settle: false,
        );
        await opening;
        await tester.pumpAndSettle();
        expect(
          Directionality.of(tester.element(find.byKey(const Key('username')))),
          TextDirection.rtl,
        );
        await signIn(tester, 'admin', _password);
        await waitFor(tester, find.byKey(const Key('staff-home')));
        expect(find.text('المدير'), findsOneWidget);
      });
    },
  );

  testWidgets(
    'empty, incorrect, unknown, inactive and malformed credentials are rejected',
    (tester) async {
      await tester.runAsync(() async {
        await start(tester);
        await tester.tap(find.byKey(const Key('login')));
        await tester.pumpAndSettle();
        expect(find.text('أدخل اسم المستخدم'), findsOneWidget);
        expect(find.text('أدخل كلمة المرور'), findsOneWidget);
        for (final (username, password) in [
          ('admin', 'deliberately-invalid'),
          ('unknown', _password),
          ("' OR 1=1 --", _password),
        ]) {
          await signIn(tester, username, password);
          await waitFor(tester, find.byKey(const Key('login-error')));
          expect(find.byKey(const Key('staff-home')), findsNothing);
        }
        final original = (await db.query(
          'users',
          where: 'username = ?',
          whereArgs: ['registrar'],
        )).single;
        try {
          await db.update(
            'users',
            {'is_active': 0},
            where: 'id = ?',
            whereArgs: [original['id']],
          );
          await signIn(tester, 'registrar', _password);
          await waitFor(tester, find.byKey(const Key('login-error')));
          expect(find.byKey(const Key('staff-home')), findsNothing);
          await db.update(
            'users',
            {'is_active': 1, 'password_hash': 'malformed'},
            where: 'id = ?',
            whereArgs: [original['id']],
          );
          await signIn(tester, 'registrar', _password);
          await waitFor(tester, find.byKey(const Key('login-error')));
          expect(find.byKey(const Key('staff-home')), findsNothing);
        } finally {
          await db.update(
            'users',
            {'is_active': 1, 'password_hash': original['password_hash']},
            where: 'id = ?',
            whereArgs: [original['id']],
          );
        }
      });
    },
  );

  // PDF p2 responsibilities. This literal matrix is independent of route code.
  const permissions = {
    'admin': [
      '/home',
      '/users',
      '/password',
      '/students',
      '/instructors',
      '/subjects',
      '/sections',
      '/enrollments',
      '/lectures',
      '/attendance',
      '/attendance-history',
      '/reports',
    ],
    'registrar': [
      '/home',
      '/password',
      '/students',
      '/subjects',
      '/sections',
      '/enrollments',
      '/lectures',
    ],
    'instructor': [
      '/home',
      '/password',
      '/lectures',
      '/attendance',
      '/attendance-history',
    ],
    'supervisor': ['/home', '/password', '/reports'],
  };
  for (final role in permissions.keys) {
    testWidgets(
      '$role sees only permitted Drawer links, guards direct routes and logs out',
      (tester) async {
        await tester.runAsync(() async {
          await start(tester);
          await signIn(tester, role, _password);
          await waitFor(tester, find.byKey(const Key('staff-home')));
          await tester.tap(find.byKey(const Key('drawer-open')));
          await tester.pumpAndSettle();
          for (final path in permissions['admin']!) {
            expect(
              find.byKey(Key('menu$path')),
              permissions[role]!.contains(path) ? findsOneWidget : findsNothing,
              reason: '$role menu $path',
            );
          }
          final destination = role == 'supervisor' ? '/reports' : '/lectures';
          final link = find.byKey(Key('menu$destination'));
          await tester.ensureVisible(link);
          await tester.tap(link);
          // The reports page loads from the database before it settles.
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          await waitFor(
            tester,
            find.byType(CircularProgressIndicator),
            absent: true,
          );
          expect(
            find.descendant(
              of: find.byType(AppBar),
              matching: find.text(
                role == 'supervisor' ? 'تقارير الحضور' : 'جدول المحاضرات',
              ),
            ),
            findsOneWidget,
          );
          // Reports and the lecture schedule are both built now.
          if (role != 'supervisor') {
            expect(find.byKey(const Key('lecture-schedule')), findsOneWidget);
          }
          expect(
            find.text('ستتوفر هذه الوحدة بعد اكتمال تنفيذها.'),
            findsNothing,
          );
          for (final path in [
            ...permissions['admin']!.where(
              (path) => !permissions[role]!.contains(path),
            ),
            '/unknown',
          ]) {
            final navigator = Navigator.of(
              tester.element(find.byKey(const Key('logout'))),
            );
            navigator.pushNamed(path);
            await tester.pumpAndSettle();
            expect(
              find.byKey(const Key('access-denied')),
              findsOneWidget,
              reason: '$role direct $path',
            );
            navigator.pop();
            await tester.pumpAndSettle();
          }
          await tester.tap(find.byKey(const Key('logout')));
          await tester.pumpAndSettle();
          expect(find.byKey(const Key('username')), findsOneWidget);
          final navigator = Navigator.of(
            tester.element(find.byKey(const Key('username'))),
          );
          expect(
            navigator.canPop(),
            isFalse,
            reason: 'Logout removes authenticated history',
          );
          navigator.pushNamed('/users');
          await tester.pumpAndSettle();
          expect(find.byKey(const Key('username')), findsOneWidget);
          expect(find.byKey(const Key('logout')), findsNothing);
          expect(find.byKey(const Key('staff-home')), findsNothing);
        });
      },
    );
  }

  testWidgets('reopening retains the saved user and requires a fresh login', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await start(tester);
      await signIn(tester, 'supervisor', _password);
      await waitFor(tester, find.byKey(const Key('staff-home')));
      await db.update(
        'users',
        {'full_name': 'مشرف محفوظ'},
        where: 'username = ?',
        whereArgs: ['supervisor'],
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await db.close();
      db = await DatabaseHelper.open(path: path, demoPassword: '');
      await start(tester);
      expect(find.byKey(const Key('staff-home')), findsNothing);
      await signIn(tester, 'supervisor', _password);
      await waitFor(tester, find.text('مرحباً، مشرف محفوظ'));
    });
  });
}

Future<void> signIn(
  WidgetTester tester,
  String username,
  String password,
) async {
  await tester.enterText(find.byKey(const Key('username')), username);
  await tester.enterText(find.byKey(const Key('password')), password);
  await tester.tap(find.byKey(const Key('login')));
  await tester.pump();
  await waitFor(tester, find.byType(CircularProgressIndicator), absent: true);
}

Future<void> waitFor(
  WidgetTester tester,
  Finder finder, {
  bool absent = false,
  bool settle = true,
}) async {
  final deadline = DateTime.now().add(const Duration(seconds: 45));
  while ((finder.evaluate().isEmpty != absent) &&
      DateTime.now().isBefore(deadline)) {
    await Future<void>.delayed(const Duration(milliseconds: 25));
    await tester.pump();
  }
  expect(finder, absent ? findsNothing : findsOneWidget);
  if (settle) await tester.pumpAndSettle();
}
