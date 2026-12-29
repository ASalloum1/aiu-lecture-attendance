import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/user.dart';
import '../../providers/auth_provider.dart';
import '../../services/auth_service.dart';
import '../../services/report_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/constants.dart';
import '../../utils/date_helpers.dart';
import '../../widgets/stat_card.dart';

/// Opens [page] from the menu or the shortcuts. Home stays below every other
/// page, so the phone's Back button returns to it instead of closing the app.
void _openPage(BuildContext context, AppDestination page) {
  final navigator = Navigator.of(context);
  if (page == AppDestination.home) {
    navigator.pushNamedAndRemoveUntil(page.path, (_) => false);
  } else if (navigator.canPop()) {
    navigator.pushReplacementNamed(page.path);
  } else {
    navigator.pushNamed(page.path);
  }
}

/// Home page: totals, today's lectures and shortcuts (FR36).
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.auth, required this.user});

  final AuthService auth;
  final User user;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  DashboardData? _data;
  bool _failed = false;
  bool _visible = false;

  /// Runs when the page opens, and when the user comes back to it, so the
  /// totals include what was changed on the other pages.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = ModalRoute.of(context)?.isCurrent ?? true;
    if (visible && !_visible) _load();
    _visible = visible;
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final data = await ReportService(widget.auth)
          .dashboard(isoDate(DateTime.now()));
      if (mounted) setState(() => _data = data);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final data = _data;
    return Column(
      key: const Key('staff-home'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeading('مرحباً، ${user.fullName}'),
        const SizedBox(height: 8),
        Text(
          user.role.label,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        if (_failed)
          TextButton(
            onPressed: _load,
            child: const Text('تعذر تحميل الإحصائيات. اضغط لإعادة المحاولة.'),
          )
        else if (data == null)
          const Text('جارٍ تحميل الإحصائيات…')
        else ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (name, label, value, icon) in [
                ('students', 'الطلاب', data.students, Icons.people_outline),
                ('subjects', 'المواد', data.subjects, Icons.book_outlined),
                ('sections', 'الشعب', data.sections, Icons.layers_outlined),
                (
                  'lectures',
                  'المحاضرات',
                  data.lectures,
                  Icons.calendar_month_outlined,
                ),
                (
                  'records',
                  'سجلات الحضور',
                  data.records,
                  Icons.fact_check_outlined,
                ),
              ])
                StatCard(
                  key: Key('stat-$name'),
                  label: label,
                  value: '$value',
                  icon: icon,
                ),
            ],
          ),
          const SizedBox(height: 24),
          const PageHeading('محاضرات اليوم'),
          if (data.today.isEmpty) const Text('لا توجد محاضرات اليوم.'),
          for (final lecture in data.today)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(lecture.title),
              subtitle: Text(lecture.when),
            ),
        ],
        const SizedBox(height: 24),
        const PageHeading('انتقال سريع'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final item in AppDestination.values.where(
              (d) => d != AppDestination.home && d.allows(user.role),
            ))
              ActionChip(
                key: Key('quick${item.path}'),
                avatar: Icon(item.icon),
                label: Text(item.title),
                onPressed: () => _openPage(context, item),
              ),
          ],
        ),
      ],
    );
  }
}

/// Shared navigation and layout for authenticated screens.
class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.auth,
    required this.destination,
    required this.child,
  });
  final AuthProvider auth;
  final Widget child;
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
                          _openPage(context, item);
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
                child: SoftCard(child: child),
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
