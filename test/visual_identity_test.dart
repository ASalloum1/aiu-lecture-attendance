import 'dart:convert';
import 'dart:io';

import 'package:aiu_lecture_attendance/database/database_helper.dart';
import 'package:aiu_lecture_attendance/main.dart';
import 'package:aiu_lecture_attendance/services/auth_service.dart';
import 'package:aiu_lecture_attendance/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/auth_flow.dart';
import 'support/password_change_flow.dart';
import 'support/staff_account_flow.dart';

const _password = String.fromEnvironment('DEMO_PASSWORD');

// Approved «سَكينة» tokens (user approval 2026-12-11), font from «نبض».
const _tokens = {
  Brightness.light: (
    background: Color(0xFFF5F6FB),
    surface: Color(0xFFFFFFFF),
    primary: Color(0xFF4F46E5),
    onPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFF16A34A),
    tint: Color(0xFFEEF0FF),
    text: Color(0xFF1E1B4B),
    secondaryText: Color(0xFF5B5B7A),
    error: Color(0xFFDC2626),
  ),
  Brightness.dark: (
    background: Color(0xFF12121F),
    surface: Color(0xFF1C1C2E),
    primary: Color(0xFFA5B4FC),
    onPrimary: null,
    accent: Color(0xFF4ADE80),
    tint: null,
    text: Color(0xFFECECF8),
    secondaryText: null,
    error: null,
  ),
};

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (la > lb ? la + 0.05 : lb + 0.05) / (la > lb ? lb + 0.05 : la + 0.05);
}

ThemeData _theme(Brightness b) =>
    b == Brightness.light ? AppTheme.light : AppTheme.dark;

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  for (final brightness in Brightness.values) {
    group('${brightness.name} theme', () {
      final theme = _theme(brightness);
      final scheme = theme.colorScheme;
      final t = _tokens[brightness]!;

      test('uses the exact approved tokens and Readex Pro', () {
        expect(scheme.brightness, brightness);
        expect(theme.scaffoldBackgroundColor, t.background);
        expect(scheme.surface, t.surface);
        expect(scheme.primary, t.primary);
        expect(scheme.tertiary, t.accent);
        expect(scheme.onSurface, t.text);
        if (t.onPrimary != null) expect(scheme.onPrimary, t.onPrimary);
        if (t.tint != null) expect(scheme.secondaryContainer, t.tint);
        if (t.secondaryText != null) {
          expect(scheme.onSurfaceVariant, t.secondaryText);
        }
        if (t.error != null) expect(scheme.error, t.error);
        for (final style in [
          ...theme.textTheme.toStyles(),
          ...theme.primaryTextTheme.toStyles(),
        ]) {
          expect(style.fontFamily, AppTheme.fontFamily);
        }
        expect(AppTheme.fontFamily, 'ReadexPro');
      });

      test('soft filled inputs, 2px primary focus and tinted selection', () {
        final input = theme.inputDecorationTheme;
        expect(input.filled, isTrue);
        expect(input.focusedBorder!.borderSide.width, 2);
        expect(input.focusedBorder!.borderSide.color, scheme.primary);
        expect(
          theme.listTileTheme.selectedTileColor,
          scheme.secondaryContainer,
        );
        expect(theme.listTileTheme.shape, isA<RoundedRectangleBorder>());
        final decor = theme.extension<AppDecor>()!;
        expect(decor.cardShadows, hasLength(2));
        expect(decor.cardRadius, inInclusiveRange(12, 16));
      });

      test('every text and background pair meets WCAG AA', () {
        final input = theme.inputDecorationTheme;
        final decor = theme.extension<AppDecor>()!;
        final appBar = theme.appBarTheme;
        final text = <String, (Color, Color)>{
          'onPrimary/primary': (scheme.onPrimary, scheme.primary),
          'onSurface/surface': (scheme.onSurface, scheme.surface),
          'onSurface/background': (
            scheme.onSurface,
            theme.scaffoldBackgroundColor,
          ),
          'onSurfaceVariant/surface': (scheme.onSurfaceVariant, scheme.surface),
          'onSurfaceVariant/background': (
            scheme.onSurfaceVariant,
            theme.scaffoldBackgroundColor,
          ),
          'onSurface/inputFill': (scheme.onSurface, input.fillColor!),
          'onSurfaceVariant/inputFill': (
            scheme.onSurfaceVariant,
            input.fillColor!,
          ),
          'primary/inputFill (focused label)': (
            scheme.primary,
            input.fillColor!,
          ),
          'error/surface (field errors)': (scheme.error, scheme.surface),
          'onError/error': (scheme.onError, scheme.error),
          'primary/surface': (scheme.primary, scheme.surface),
          'onPrimaryContainer/primaryContainer': (
            scheme.onPrimaryContainer,
            scheme.primaryContainer,
          ),
          'onSecondaryContainer/secondaryContainer': (
            scheme.onSecondaryContainer,
            scheme.secondaryContainer,
          ),
          'selected item/secondaryContainer': (
            theme.listTileTheme.selectedColor!,
            scheme.secondaryContainer,
          ),
          'onTertiary/tertiary': (scheme.onTertiary, scheme.tertiary),
          'appBar foreground/background': (
            appBar.foregroundColor!,
            appBar.backgroundColor!,
          ),
          'onSurface/drawer': (
            scheme.onSurface,
            theme.drawerTheme.backgroundColor!,
          ),
          for (final role in [
            scheme.surfaceContainerLowest,
            scheme.surfaceContainerLow,
            scheme.surfaceContainer,
            scheme.surfaceContainerHigh,
            scheme.surfaceContainerHighest,
          ])
            'onSurface/container ${role.toARGB32().toRadixString(16)}': (
              scheme.onSurface,
              role,
            ),
          for (final stop in decor.headerGradient.colors) ...{
            'onSurface/header ${stop.toARGB32().toRadixString(16)}': (
              scheme.onSurface,
              stop,
            ),
            'onSurfaceVariant/header ${stop.toARGB32().toRadixString(16)}': (
              scheme.onSurfaceVariant,
              stop,
            ),
          },
        };
        for (final MapEntry(key: name, value: (fg, bg)) in text.entries) {
          expect(_contrast(fg, bg), greaterThanOrEqualTo(4.5), reason: name);
        }
        // WCAG 1.4.11 non-text contrast for field boundaries.
        for (final MapEntry(key: name, value: (fg, bg)) in {
          'outline/surface': (scheme.outline, scheme.surface),
          'outline/inputFill': (scheme.outline, input.fillColor!),
          'error border/inputFill': (scheme.error, input.fillColor!),
          'focus border/inputFill': (scheme.primary, input.fillColor!),
        }.entries) {
          expect(_contrast(fg, bg), greaterThanOrEqualTo(3), reason: name);
        }
      });
    });
  }

  test('Readex Pro is bundled as an offline font asset', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final manifest =
        jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
    final family = manifest.cast<Map>().singleWhere(
      (f) => f['family'] == 'ReadexPro',
    );
    final asset = (family['fonts'] as List).single['asset'] as String;
    final bytes = await rootBundle.load(asset);
    expect(bytes.lengthInBytes, greaterThan(100000));
  });

  test('theme weights drive the variable font wght axis', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final loader = FontLoader(AppTheme.fontFamily)
      ..addFont(
        rootBundle.load('assets/fonts/readex_pro/ReadexPro-Variable.ttf'),
      );
    await loader.load();
    double width(TextStyle style) {
      final painter = TextPainter(
        text: TextSpan(text: 'إدارة المحاضرات والحضور', style: style),
        textDirection: TextDirection.rtl,
      )..layout();
      return painter.width;
    }

    final theme = AppTheme.light.textTheme;
    final regular = width(theme.bodyLarge!.copyWith(fontSize: 20));
    final medium = width(theme.titleMedium!.copyWith(fontSize: 20));
    final semiBold = width(theme.headlineSmall!.copyWith(fontSize: 20));
    // Readex Pro widens as wght grows, so a heavier weight is wider.
    expect(medium, greaterThan(regular));
    expect(semiBold, greaterThan(medium));
    expect(
      semiBold,
      width(
        theme.bodyLarge!.copyWith(
          fontSize: 20,
          fontVariations: const [FontVariation.weight(600)],
        ),
      ),
    );
  });

  group('screens', () {
    late Database db;
    setUp(() async {
      expect(_password, isNotEmpty, reason: 'Supply external demo credentials');
      final directory = await Directory.systemTemp.createTemp('aiu-visual-');
      db = await DatabaseHelper.open(path: p.join(directory.path, 'test.db'));
    });
    tearDown(() => db.close());

    Future<void> start(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(AttendanceApp(auth: AuthService(db)));
      await tester.pumpAndSettle();
    }

    testWidgets('login shows the app title above the university subtitle', (
      tester,
    ) async {
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await tester.runAsync(() async {
        for (final brightness in Brightness.values) {
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          await start(tester);
          final title = find.text('إدارة المحاضرات والحضور');
          final subtitle = find.text('الجامعة العربية الدولية');
          expect(title, findsOneWidget);
          expect(subtitle, findsOneWidget);
          expect(
            tester.getTopLeft(title).dy,
            lessThan(tester.getTopLeft(subtitle).dy),
          );
          final theme = Theme.of(tester.element(title));
          expect(theme.brightness, brightness);
          final style = tester.widget<Text>(title).style!;
          expect(style.fontWeight!.value, greaterThanOrEqualTo(600));
          expect(find.byIcon(Icons.school_rounded), findsOneWidget);
        }
      });
    });

    testWidgets('status bar icons contrast with the open Drawer', (
      tester,
    ) async {
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      addTearDown(tester.view.reset);
      // Phone size: the status bar is sampled at the top centre, which the
      // 304dp Drawer covers on a phone.
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      await tester.runAsync(() async {
        for (final brightness in Brightness.values) {
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          await start(tester);
          await signIn(tester, 'admin', _password);
          await waitFor(tester, find.byKey(const Key('staff-home')));
          await tester.tap(find.byKey(const Key('drawer-open')));
          await tester.pumpAndSettle();
          await Future<void>.delayed(Duration.zero);
          final drawer = Theme.of(tester.element(find.byType(Drawer)));
          final background = drawer.drawerTheme.backgroundColor!;
          expect(
            SystemChrome.latestStyle?.statusBarIconBrightness,
            ThemeData.estimateBrightnessForColor(background) == Brightness.light
                ? Brightness.dark
                : Brightness.light,
            reason: brightness.name,
          );
          Navigator.of(tester.element(find.byType(Drawer))).pop();
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const Key('logout')));
          await tester.pumpAndSettle();
        }
      });
    });

    testWidgets('login, staff and password fields keep visible labels', (
      tester,
    ) async {
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      Future<void> expectLabels(Map<String, String> fields) async {
        for (final MapEntry(key: key, value: label) in fields.entries) {
          final field = find.byKey(Key(key));
          await tester.ensureVisible(field);
          if (key != 'staff-role') await tester.enterText(field, 'x');
          await tester.pumpAndSettle();
          final decorator = find.descendant(
            of: field,
            matching: find.byType(InputDecorator),
          );
          final decoration = tester.widget<InputDecorator>(decorator);
          expect(decoration.decoration.labelText, label, reason: key);
          expect(decoration.decoration.filled, isTrue, reason: key);
          final shown = find.descendant(of: field, matching: find.text(label));
          expect(shown, findsOneWidget, reason: key);
          expect(tester.getSize(shown).height, greaterThan(0), reason: key);
        }
      }

      await tester.runAsync(() async {
        for (final brightness in Brightness.values) {
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          await start(tester);
          await expectLabels({
            'username': 'اسم المستخدم',
            'password': 'كلمة المرور',
          });
          await signIn(tester, 'admin', _password);
          await waitFor(tester, find.byKey(const Key('staff-home')));
          await openAccounts(tester);
          await expectLabels({
            'staff-username': 'اسم المستخدم',
            'staff-full-name': 'الاسم الكامل',
            'staff-password': 'كلمة المرور',
            'staff-email': 'البريد الإلكتروني (اختياري)',
            'staff-role': 'نوع المستخدم',
          });
          await tester.tap(find.byKey(const Key('drawer-open')));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const Key('menu/home')));
          await tester.pumpAndSettle();
          await openPassword(tester);
          await expectLabels({'new-password': 'كلمة المرور الجديدة'});
          await tester.tap(find.byKey(const Key('logout')));
          await tester.pumpAndSettle();
        }
      });
    });
  });
}

extension on TextTheme {
  List<TextStyle> toStyles() => [
    displayLarge!,
    displayMedium!,
    displaySmall!,
    headlineLarge!,
    headlineMedium!,
    headlineSmall!,
    titleLarge!,
    titleMedium!,
    titleSmall!,
    bodyLarge!,
    bodyMedium!,
    bodySmall!,
    labelLarge!,
    labelMedium!,
    labelSmall!,
  ];
}
