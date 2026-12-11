import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:aiu_lecture_attendance/config/app_destination.dart';
import 'package:aiu_lecture_attendance/database/database_helper.dart';
import 'package:aiu_lecture_attendance/main.dart';
import 'package:aiu_lecture_attendance/services/auth_service.dart';
import 'package:aiu_lecture_attendance/theme/app_theme.dart';
import 'package:aiu_lecture_attendance/widgets/soft_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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

  // Host tests otherwise lay out text in the test font; large-text layout
  // and icon glyph checks need the real bundled fonts.
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final manifest =
        jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
    for (final family in manifest.cast<Map>()) {
      final loader = FontLoader(family['family'] as String);
      for (final font in family['fonts'] as List) {
        loader.addFont(rootBundle.load((font as Map)['asset'] as String));
      }
      await loader.load();
    }
  });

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

    testWidgets('platform text scale is clamped to 1.0–1.5× in every route', (
      tester,
    ) async {
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      double scaleOf(Finder finder) =>
          MediaQuery.textScalerOf(tester.element(finder)).scale(10);
      await tester.runAsync(() async {
        for (final (platform, expected) in [
          (3.2, 15.0),
          (1.2, 12.0),
          (0.8, 10.0),
        ]) {
          tester.platformDispatcher.textScaleFactorTestValue = platform;
          await start(tester);
          expect(
            scaleOf(find.byKey(const Key('username'))),
            expected,
            reason: 'login at platform $platform×',
          );
        }
        tester.platformDispatcher.textScaleFactorTestValue = 3.2;
        await start(tester);
        await signIn(tester, 'admin', _password);
        await waitFor(tester, find.byKey(const Key('staff-home')));
        expect(scaleOf(find.byKey(const Key('staff-home'))), 15);
        await tester.tap(find.byKey(const Key('drawer-open')));
        await tester.pumpAndSettle();
        expect(scaleOf(find.byKey(const Key('menu/users'))), 15);
        await tester.tap(find.byKey(const Key('menu/users')));
        await tester.pumpAndSettle();
        // The dropdown menu is a separate route above the form.
        await tester.ensureVisible(find.byKey(const Key('staff-role')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('staff-role')));
        await tester.pumpAndSettle();
        expect(scaleOf(find.text('المدرس').last), 15);
      });
    });

    testWidgets(
      'labels sit above every field and never truncate at the 1.5× cap',
      (tester) async {
        _phone(tester);
        final semantics = tester.ensureSemantics();
        Future<void> expectLabels(Map<String, String> fields) async {
          for (final MapEntry(key: key, value: label) in fields.entries) {
            final field = find.byKey(Key(key));
            for (final typed in [false, true]) {
              if (typed && key != 'staff-role') {
                await tester.ensureVisible(field);
                await tester.enterText(field, 'x');
              }
              await tester.ensureVisible(field);
              await tester.pumpAndSettle();
              final why = '$key typed=$typed';
              final decorator = find.descendant(
                of: field,
                matching: find.byType(InputDecorator),
              );
              final decoration = tester.widget<InputDecorator>(decorator);
              expect(decoration.decoration.filled, isTrue, reason: why);
              // Not a floating label or placeholder inside the field.
              expect(
                find.descendant(of: field, matching: find.text(label)),
                findsNothing,
                reason: why,
              );
              final shown = find.text(label);
              expect(shown, findsOneWidget, reason: why);
              expect(
                tester.getBottomLeft(shown).dy,
                lessThanOrEqualTo(tester.getTopLeft(field).dy),
                reason: '$why: label above its field',
              );
              expect(
                tester.getTopLeft(shown).dx,
                greaterThanOrEqualTo(tester.getTopLeft(field).dx - 0.5),
                reason: why,
              );
              expect(
                tester.getTopRight(shown).dx,
                lessThanOrEqualTo(tester.getTopRight(field).dx + 0.5),
                reason: why,
              );
              final paragraph = tester.renderObject<RenderParagraph>(shown);
              expect(paragraph.maxLines, isNull, reason: why);
              expect(paragraph.overflow, isNot(TextOverflow.ellipsis));
              expect(paragraph.didExceedMaxLines, isFalse, reason: why);
              expect(paragraph.textScaler.scale(10), 15, reason: why);
              expect(tester.getSize(shown).height, greaterThan(0));
              // One accessible node announces the label, on the field itself.
              expect(
                tester.getSemantics(field),
                isSemantics(label: label),
                reason: why,
              );
              expect(_nodesLabelled(tester, label), 1, reason: why);
            }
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
            // The validation error stays under its own field.
            final username = find.byKey(const Key('staff-username'));
            await tester.ensureVisible(username);
            await tester.enterText(username, '');
            await saveAccount(tester);
            await tester.ensureVisible(username);
            await tester.pumpAndSettle();
            final error = find.descendant(
              of: username,
              matching: find.text('أدخل اسم المستخدم'),
            );
            expect(error, findsOneWidget);
            expect(
              tester.getTopLeft(error).dy,
              greaterThanOrEqualTo(
                tester
                    .getBottomLeft(
                      find.descendant(
                        of: username,
                        matching: find.byType(EditableText),
                      ),
                    )
                    .dy,
              ),
            );
            expect(
              tester.getBottomLeft(find.text('اسم المستخدم')).dy,
              lessThanOrEqualTo(tester.getTopLeft(username).dy),
            );
            expect(
              tester.renderObject<RenderParagraph>(error).didExceedMaxLines,
              isFalse,
            );
            await tester.tap(find.byKey(const Key('drawer-open')));
            await tester.pumpAndSettle();
            await tester.tap(find.byKey(const Key('menu/home')));
            await tester.pumpAndSettle();
            await openPassword(tester);
            await expectLabels({'new-password': 'كلمة المرور الجديدة'});
            await tester.tap(find.byKey(const Key('logout')));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          }
        });
        semantics.dispose();
      },
    );

    testWidgets('page headings fit a 360dp phone at the 1.5× cap', (
      tester,
    ) async {
      _phone(tester);
      void expectFits(String heading, {required int maxLines}) {
        // The page body, not the AppBar title.
        final text = find.descendant(
          of: find.byType(SingleChildScrollView),
          matching: find.text(heading),
        );
        expect(text, findsOneWidget, reason: heading);
        final lines = _lines(tester, text);
        expect(lines, lessThanOrEqualTo(maxLines), reason: heading);
        // Never one word per line.
        expect(lines, lessThan(heading.split(' ').length), reason: heading);
        final paragraph = tester.renderObject<RenderParagraph>(text);
        expect(paragraph.didExceedMaxLines, isFalse, reason: heading);
        expect(tester.takeException(), isNull);
      }

      await tester.runAsync(() async {
        await start(tester);
        expectFits('إدارة المحاضرات والحضور', maxLines: 2);
        await signIn(tester, 'admin', _password);
        await waitFor(tester, find.byKey(const Key('staff-home')));
        expectFits('مرحباً، المدير التجريبي', maxLines: 2);
        await openAccounts(tester);
        expectFits('إنشاء حساب موظف', maxLines: 1);
        await tester.tap(find.byKey(const Key('drawer-open')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('menu/home')));
        await tester.pumpAndSettle();
        await openPassword(tester);
        expectFits('تغيير كلمة المرور', maxLines: 1);
      });
    });

    testWidgets('login button says تسجيل الدخول without a repeated heading', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await start(tester);
        expect(
          find.descendant(
            of: find.byKey(const Key('login')),
            matching: find.text('تسجيل الدخول'),
          ),
          findsOneWidget,
        );
        expect(find.text('تسجيل الدخول'), findsOneWidget);
      });
    });

    testWidgets('role dropdown matches the other fields', (tester) async {
      await tester.runAsync(() async {
        await start(tester);
        await signIn(tester, 'admin', _password);
        await waitFor(tester, find.byKey(const Key('staff-home')));
        await openAccounts(tester);
        final role = find.byKey(const Key('staff-role'));
        await tester.ensureVisible(role);
        await tester.pumpAndSettle();
        final decoration = tester
            .widget<InputDecorator>(
              find.descendant(of: role, matching: find.byType(InputDecorator)),
            )
            .decoration;
        expect(decoration.prefixIcon, isA<Icon>());
        expect(
          find.descendant(
            of: role,
            matching: find.byIcon(Icons.expand_more_rounded),
          ),
          findsOneWidget,
        );
        // Same leading inset as the text fields.
        final roleIcon = find.descendant(
          of: role,
          matching: find.byIcon((decoration.prefixIcon! as Icon).icon!),
        );
        final usernameIcon = find.descendant(
          of: find.byKey(const Key('staff-username')),
          matching: find.byIcon(Icons.person_outline_rounded),
        );
        expect(
          tester.getCenter(roleIcon).dx,
          moreOrLessEquals(tester.getCenter(usernameIcon).dx, epsilon: 0.5),
        );
      });
    });

    testWidgets(
      'dark cards keep a lighter 1px edge; light cards rely on shadow',
      (tester) async {
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        await tester.runAsync(() async {
          for (final brightness in Brightness.values) {
            tester.platformDispatcher.platformBrightnessTestValue = brightness;
            await start(tester);
            final card = find.byType(SoftCard);
            final material = tester.widget<Material>(
              find.descendant(of: card, matching: find.byType(Material)).first,
            );
            final side =
                (material.shape as RoundedRectangleBorder?)?.side ??
                BorderSide.none;
            final scheme = Theme.of(tester.element(card)).colorScheme;
            if (brightness == Brightness.dark) {
              expect(side.width, 1);
              expect(
                side.color.computeLuminance(),
                greaterThan(scheme.surface.computeLuminance()),
              );
            } else {
              expect(side, BorderSide.none);
            }
          }
        });
      },
    );
  });

  test('Drawer icons are all outlined, with no solid filled glyph', () async {
    for (final destination in AppDestination.values) {
      expect(
        await _solidArea(destination.icon),
        0,
        reason: '${destination.name} renders a filled shape',
      );
    }
  });
}

void _phone(WidgetTester tester) {
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  // Android's largest settings report more than the 1.5× cap.
  tester.platformDispatcher.textScaleFactorTestValue = 3.2;
}

int _lines(WidgetTester tester, Finder text) {
  final paragraph = tester.renderObject<RenderParagraph>(text);
  final length = paragraph.text.toPlainText().length;
  return paragraph
      .getBoxesForSelection(TextSelection(baseOffset: 0, extentOffset: length))
      .map((box) => box.top.round())
      .toSet()
      .length;
}

int _nodesLabelled(WidgetTester tester, String label) {
  var root = tester.getSemantics(find.byType(Scaffold).first);
  while (root.parent != null) {
    root = root.parent!;
  }
  var count = 0;
  void visit(SemanticsNode node) {
    if (!node.isMergedIntoParent && node.label.split('\n').contains(label)) {
      count++;
    }
    node.visitChildren((child) {
      visit(child);
      return true;
    });
  }

  visit(root);
  return count;
}

/// Pixels of [icon] at 96px that sit inside a solid 13×13 block of ink. An
/// outlined glyph (2px strokes at 24px, 8px at 96px) has none.
Future<int> _solidArea(IconData icon) async {
  const size = 96;
  final recorder = ui.PictureRecorder();
  final painter = TextPainter(
    text: TextSpan(
      text: String.fromCharCode(icon.codePoint),
      style: TextStyle(
        fontFamily: icon.fontFamily,
        package: icon.fontPackage,
        fontSize: size.toDouble(),
        height: 1,
        color: const Color(0xFF000000),
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  painter.paint(Canvas(recorder), Offset.zero);
  final image = await recorder.endRecording().toImage(size, size);
  final bytes = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  bool ink(int x, int y) =>
      x >= 0 &&
      y >= 0 &&
      x < size &&
      y < size &&
      bytes.getUint8((y * size + x) * 4 + 3) > 127;
  const radius = 6;
  var solid = 0;
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      var all = true;
      for (var dy = -radius; dy <= radius && all; dy++) {
        for (var dx = -radius; dx <= radius; dx++) {
          if (!ink(x + dx, y + dy)) {
            all = false;
            break;
          }
        }
      }
      if (all) solid++;
    }
  }
  return solid;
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
