import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/app_destination.dart';
import '../models/user.dart';
import '../screens/auth/create_account_form.dart';
import '../screens/auth/change_password_form.dart';
import '../services/auth_service.dart';
import 'soft_card.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.auth, required this.destination});
  final AuthService auth;
  final AppDestination? destination;

  @override
  Widget build(BuildContext context) {
    final user = auth.currentUser!;
    final title = destination?.title ?? 'غير مسموح';
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        leading: Builder(
          builder: (context) => IconButton(
            key: const Key('drawer-open'),
            tooltip: 'فتح قائمة التنقل',
            onPressed: () => Scaffold.of(context).openDrawer(),
            icon: const Icon(Icons.menu_rounded),
          ),
        ),
        actions: [
          IconButton(
            key: const Key('logout'),
            tooltip: 'تسجيل الخروج',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () {
              auth.logout();
              Navigator.of(context).pushNamedAndRemoveUntil('/', (_) => false);
            },
          ),
        ],
      ),
      // The Drawer covers the AppBar's status bar region, so it sets status
      // bar icons that contrast with its own background.
      drawer: AnnotatedRegion<SystemUiOverlayStyle>(
        value: _statusBarOver(
          Theme.of(context).drawerTheme.backgroundColor ??
              Theme.of(context).colorScheme.surface,
        ),
        child: Drawer(
          child: SafeArea(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Row(
                      children: [
                        const IconChip(icon: Icons.person_rounded, size: 24),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.fullName,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                user.role.label,
                                style: TextStyle(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(indent: 16, endIndent: 16),
                  const SizedBox(height: 8),
                  for (final item in AppDestination.values.where(
                    (d) => d.allows(user.role),
                  ))
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 2,
                      ),
                      child: ListTile(
                        key: Key('menu${item.path}'),
                        leading: Icon(item.icon),
                        title: Text(item.title),
                        selected: item == destination,
                        onTap: () {
                          Navigator.of(context).pop();
                          Navigator.of(context).pushReplacementNamed(item.path);
                        },
                      ),
                    ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Align(
            alignment: AlignmentDirectional.topStart,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: SizedBox(
                width: double.infinity,
                child: SoftCard(
                  child: destination == null
                      ? const Text(
                          'ليس لديك صلاحية لفتح هذه الصفحة.',
                          key: Key('access-denied'),
                        )
                      : destination == AppDestination.users
                      ? CreateAccountForm(auth: auth)
                      : destination == AppDestination.password
                      ? ChangePasswordForm(key: ObjectKey(user), auth: auth)
                      : destination == AppDestination.home
                      ? Column(
                          key: const Key('staff-home'),
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(
                                'مرحباً، ${user.fullName}',
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineSmall,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              user.role.label,
                              style: TextStyle(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 24),
                            const Text(
                              'اختر الوحدة المطلوبة من القائمة الجانبية.',
                            ),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            IconChip(icon: destination!.icon),
                            const SizedBox(height: 16),
                            Text(
                              destination!.title,
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            const SizedBox(height: 16),
                            const Text('ستتوفر هذه الوحدة بعد اكتمال تنفيذها.'),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

SystemUiOverlayStyle _statusBarOver(Color background) =>
    ThemeData.estimateBrightnessForColor(background) == Brightness.light
    ? const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      )
    : const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      );
