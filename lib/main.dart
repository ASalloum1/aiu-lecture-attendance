import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'database/database_helper.dart';
import 'services/auth_service.dart';
import 'config/app_routes.dart';
import 'theme/app_theme.dart';

Future<void> main() => launchApp();

Future<void> launchApp({String? databasePath}) async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(_startup());
  try {
    final db = await DatabaseHelper.open(path: databasePath);
    runApp(AttendanceApp(auth: AuthService(db)));
  } catch (_) {
    // Do not log database statements or configuration containing credentials.
    debugPrint('main: database initialization failed');
    runApp(_startup(failed: true));
  }
}

/// Shared Arabic RTL locale and «سَكينة» theme for every MaterialApp.
MaterialApp _arabicApp({Widget? home, RouteFactory? onGenerateRoute}) =>
    MaterialApp(
      title: 'إدارة المحاضرات والحضور',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      // Text follows the system size up to 1.5× (docs/adr/0004): larger
      // factors broke the Arabic form layout. Nonlinear platform scaling
      // passes through unchanged below the cap.
      builder: (context, child) => MediaQuery.withClampedTextScaling(
        minScaleFactor: 1.0,
        maxScaleFactor: 1.5,
        child: child!,
      ),
      home: home,
      onGenerateRoute: onGenerateRoute,
    );

Widget _startup({bool failed = false}) => _arabicApp(
  home: Scaffold(
    body: SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: failed
              ? const Text(
                  'تعذر فتح قاعدة البيانات المحلية. يرجى التحقق من إعداد التطبيق ثم إعادة تشغيله.',
                )
              : const CircularProgressIndicator(
                  semanticsLabel: 'جارٍ فتح قاعدة البيانات المحلية',
                ),
        ),
      ),
    ),
  ),
);

class AttendanceApp extends StatelessWidget {
  const AttendanceApp({super.key, required this.auth});
  final AuthService auth;

  @override
  Widget build(BuildContext context) => _arabicApp(
    onGenerateRoute: (settings) => AppRoutes.generate(settings, auth),
  );
}
