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

void passwordChangeFlowTests({bool checkResponsiveLayout = false}) {
  late Database db;
  late String path;

  setUp(() async {
    expect(_password, isNotEmpty);
    final directory = await Directory.systemTemp.createTemp('aiu-password-');
    path = p.join(directory.path, 'test.db');
    db = await DatabaseHelper.open(path: path);
  });
  tearDown(() => db.close());

  Future<AuthProvider> start(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    final auth = AuthProvider(db);
    await tester.pumpWidget(AttendanceApp(auth: auth));
    await tester.pumpAndSettle();
    return auth;
  }

  if (checkResponsiveLayout) {
    testWidgets(
      'password form and Arabic errors fit large text in both themes and orientations',
      (tester) async {
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        await tester.runAsync(() async {
          await start(tester);
          await signIn(tester, 'admin', _password);
          await openPassword(tester);
          tester.view.devicePixelRatio = 1;
          tester.platformDispatcher.textScaleFactorTestValue = 3.2;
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
              await tester.pumpAndSettle();
              await savePassword(tester);
              expect(find.text('أدخل كلمة المرور'), findsOneWidget);
              expect(
                tester
                    .renderObject<RenderParagraph>(
                      find.text('أدخل كلمة المرور'),
                    )
                    .didExceedMaxLines,
                isFalse,
                reason: 'The full Arabic field error must wrap',
              );
              expect(
                Directionality.of(
                  tester.element(find.byKey(const Key('new-password'))),
                ),
                TextDirection.rtl,
              );
              expect(
                Theme.of(tester.element(find.byKey(const Key('password-save'))))
                    .brightness,
                brightness,
              );
              await tester.ensureVisible(
                find.byKey(const Key('password-save')),
              );
              expect(
                tester.getSize(find.byKey(const Key('password-save'))).height,
                greaterThanOrEqualTo(48),
              );
              expect(tester.takeException(), isNull);
            }
          }
        });
      },
    );
  }

  testWidgets('empty password is rejected and feedback resets after success', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final auth = await start(tester);
      await signIn(tester, 'supervisor', _password);
      await openPassword(tester);
      await savePassword(tester);
      expect(find.text('أدخل كلمة المرور'), findsOneWidget);
      expect(find.text('تم تغيير كلمة المرور بنجاح.'), findsNothing);
      await expectLater(
        auth.service.changePassword(''),
        throwsA(isA<PasswordChangeException>()),
      );
      await tester.enterText(find.byKey(const Key('new-password')), 'x');
      await savePassword(tester);
      expect(find.text('تم تغيير كلمة المرور بنجاح.'), findsOneWidget);
      await savePassword(tester);
      expect(find.text('أدخل كلمة المرور'), findsOneWidget);
      expect(find.text('تم تغيير كلمة المرور بنجاح.'), findsNothing);
      await tester.tap(find.byKey(const Key('logout')));
      await tester.pumpAndSettle();
      await signIn(tester, 'supervisor', 'x');
      await waitFor(tester, find.byKey(const Key('staff-home')));
    });
  });

  testWidgets(
    'anonymous and previously logged-out users cannot change passwords',
    (tester) async {
      await tester.runAsync(() async {
        for (final loggedOut in [false, true]) {
          final auth = await start(tester);
          if (loggedOut) {
            await signIn(tester, 'admin', _password);
            await tester.tap(find.byKey(const Key('logout')));
            await tester.pumpAndSettle();
          }
          Navigator.of(tester.element(find.byKey(const Key('username'))))
              .pushNamed('/password');
          await tester.pumpAndSettle();
          expect(find.byKey(const Key('new-password')), findsNothing);
          expect(find.byKey(const Key('username')), findsOneWidget);
          await expectLater(
            auth.service.changePassword('x'),
            throwsA(
              isA<PasswordChangeException>().having(
                (e) => e.message,
                'message',
                'يرجى تسجيل الدخول لتغيير كلمة المرور.',
              ),
            ),
          );
          await signIn(tester, 'admin', _password);
          await waitFor(tester, find.byKey(const Key('staff-home')));
        }
      });
    },
  );

  testWidgets(
    'all four roles change only their own password across reopening',
    (tester) async {
      await tester.runAsync(() async {
        await start(tester);
        for (final role in ['admin', 'registrar', 'instructor', 'supervisor']) {
          await signIn(tester, role, _password);
          await openPassword(tester);
          expect(
            Directionality.of(
              tester.element(find.byKey(const Key('new-password'))),
            ),
            TextDirection.rtl,
          );
          expect(
            tester
                .widget<EditableText>(
                  find.descendant(
                    of: find.byKey(const Key('new-password')),
                    matching: find.byType(EditableText),
                  ),
                )
                .obscureText,
            isTrue,
          );
          final before = await db.query(
            'users',
            where: 'username = ?',
            whereArgs: [role],
          );
          // A single character is valid: FR5 adds no password-length policy.
          final replacement = role.substring(0, 1);
          await tester.enterText(
            find.byKey(const Key('new-password')),
            replacement,
          );
          await savePassword(tester);
          await waitFor(tester, find.text('تم تغيير كلمة المرور بنجاح.'));
          expect(
            tester
                .widget<TextFormField>(find.byKey(const Key('new-password')))
                .controller!
                .text,
            isEmpty,
          );
          final after = await db.query(
            'users',
            where: 'username = ?',
            whereArgs: [role],
          );
          final hash = after.single['password_hash'] as String;
          expect(hash, isNot(replacement));
          expect(hash.split(r'$').first, 'pbkdf2-sha256');
          expect(
            hash.split(r'$')[2],
            isNot((before.single['password_hash'] as String).split(r'$')[2]),
            reason: 'Fresh random salt',
          );
          await tester.pumpWidget(const SizedBox.shrink());
          await db.close();
          db = await DatabaseHelper.open(path: path, demoPassword: '');
          await start(tester);
          await signIn(tester, role, _password);
          await waitFor(tester, find.byKey(const Key('login-error')));
          expect(find.byKey(const Key('staff-home')), findsNothing);
          await signIn(tester, role, replacement);
          await waitFor(tester, find.byKey(const Key('staff-home')));
          await tester.tap(find.byKey(const Key('logout')));
          await tester.pumpAndSettle();
        }
      });
    },
  );
  testWidgets(
    'logout or session switch during hashing cancels the password change',
    (tester) async {
      await tester.runAsync(() async {
        final auth = await start(tester);
        for (final switchUser in [false, true]) {
          await signIn(tester, 'admin', _password);
          await openPassword(tester);
          final pending = auth.service.changePassword('x');
          final rejected = expectLater(
            pending,
            throwsA(
              isA<PasswordChangeException>().having(
                (e) => e.message,
                'message',
                'انتهت الجلسة. يرجى تسجيل الدخول والمحاولة مرة أخرى.',
              ),
            ),
          );
          if (switchUser) {
            expect(await auth.login('registrar', _password), isTrue);
          } else {
            auth.logout();
          }
          await rejected;
          auth.logout();
          await tester.pumpAndSettle();
          for (final role in ['admin', 'registrar']) {
            await signIn(tester, role, 'x');
            await waitFor(tester, find.byKey(const Key('login-error')));
            await signIn(tester, role, _password);
            await waitFor(tester, find.byKey(const Key('staff-home')));
            await tester.tap(find.byKey(const Key('logout')));
            await tester.pumpAndSettle();
          }
        }
      });
    },
  );
  testWidgets(
    'password form clears unfinished input when the signed-in user changes',
    (tester) async {
      await tester.runAsync(() async {
        final auth = await start(tester);
        await signIn(tester, 'admin', _password);
        await openPassword(tester);
        await tester.enterText(
          find.byKey(const Key('new-password')),
          'unfinished-secret',
        );
        expect(await auth.login('registrar', _password), isTrue);
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<TextFormField>(find.byKey(const Key('new-password')))
              .controller!
              .text,
          isEmpty,
        );
        await savePassword(tester);
        expect(find.text('أدخل كلمة المرور'), findsOneWidget);
        expect(find.text('تم تغيير كلمة المرور بنجاح.'), findsNothing);
      });
    },
  );
}

Future<void> openPassword(WidgetTester tester) async {
  await waitFor(tester, find.byKey(const Key('staff-home')));
  await tester.tap(find.byKey(const Key('drawer-open')));
  await tester.pumpAndSettle();
  final link = find.byKey(const Key('menu/password'));
  await tester.ensureVisible(link);
  await tester.tap(link);
  await tester.pumpAndSettle();
  expect(find.byKey(const Key('new-password')), findsOneWidget);
}

Future<void> savePassword(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(const Key('password-save')));
  await tester.tap(find.byKey(const Key('password-save')));
  await tester.pump();
  await waitFor(tester, find.byType(CircularProgressIndicator), absent: true);
}
