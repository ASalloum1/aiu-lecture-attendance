import 'package:flutter/material.dart';

import '../models/user.dart';
import '../providers/auth_provider.dart';
import '../screens/attendance/attendance_history_screen.dart';
import '../screens/attendance/select_lecture_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/dashboard/dashboard_screen.dart';
import '../screens/lectures/lectures_list_screen.dart';
import '../screens/reports/attendance_report_screen.dart';
import '../screens/sections/enrollments_screen.dart';
import '../screens/sections/sections_list_screen.dart';
import '../screens/students/students_list_screen.dart';
import '../theme/app_theme.dart';
import '../utils/constants.dart';

class AppRoutes {
  static Route<void> generate(RouteSettings settings, AuthProvider auth) =>
      MaterialPageRoute(
        settings: settings,
        builder: (_) => ListenableBuilder(
          listenable: auth,
          builder: (context, child) {
            final user = auth.currentUser;
            if (user == null) return LoginScreen(auth: auth);
            final path = settings.name == '/'
                ? AppDestination.home.path
                : settings.name;
            final destination = AppDestination.values
                .where((d) => d.path == path && d.allows(user.role))
                .firstOrNull;
            return AppShell(
              auth: auth,
              destination: destination,
              child: _screen(destination, auth, user),
            );
          },
        ),
      );

  static Widget _screen(
    AppDestination? destination,
    AuthProvider auth,
    User user,
  ) => switch (destination) {
    null => const Text(
      'ليس لديك صلاحية لفتح هذه الصفحة.',
      key: Key('access-denied'),
    ),
    AppDestination.home => DashboardScreen(
      key: ObjectKey(user),
      auth: auth.service,
      user: user,
    ),
    AppDestination.attendance => SelectLectureScreen(
      key: ObjectKey(user),
      auth: auth.service,
    ),
    AppDestination.history => AttendanceHistoryScreen(
      key: ObjectKey(user),
      auth: auth.service,
    ),
    AppDestination.reports => AttendanceReportScreen(
      key: ObjectKey(user),
      auth: auth.service,
    ),
    AppDestination.users => CreateAccountForm(
      key: ObjectKey(user),
      auth: auth.service,
    ),
    AppDestination.password => ChangePasswordForm(
      key: ObjectKey(user),
      auth: auth.service,
    ),
    AppDestination.students => StudentsListScreen(
      key: ObjectKey(user),
      auth: auth.service,
    ),
    AppDestination.sections => SectionsListScreen(
      key: ObjectKey(user),
      auth: auth.service,
    ),
    AppDestination.enrollments => EnrollmentsScreen(
      key: ObjectKey(user),
      auth: auth.service,
    ),
    AppDestination.lectures => LecturesListScreen(
      key: ObjectKey(user),
      auth: auth.service,
    ),
    _ => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconChip(icon: destination.icon),
        const SizedBox(height: 16),
        PageHeading(destination.title),
        const SizedBox(height: 16),
        const Text('ستتوفر هذه الوحدة بعد اكتمال تنفيذها.'),
      ],
    ),
  };
}
