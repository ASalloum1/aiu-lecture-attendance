import 'package:flutter/material.dart';

import '../screens/auth/login_screen.dart';
import '../services/auth_service.dart';
import '../widgets/app_shell.dart';
import 'app_destination.dart';

class AppRoutes {
  static Route<void> generate(RouteSettings settings, AuthService auth) =>
      MaterialPageRoute(
        settings: settings,
        builder: (_) => ListenableBuilder(
          listenable: auth,
          builder: (context, child) {
            final user = auth.currentUser;
            if (user == null) return LoginScreen(auth: auth);
            final path = settings.name == '/' ? '/home' : settings.name;
            final destination = AppDestination.values
                .where((d) => d.path == path)
                .firstOrNull;
            return AppShell(
              auth: auth,
              destination: destination != null && destination.allows(user.role)
                  ? destination
                  : null,
            );
          },
        ),
      );
}
