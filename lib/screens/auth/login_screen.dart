import 'package:flutter/material.dart';

import '../../models/user.dart';
import '../../providers/auth_provider.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/constants.dart';
import '../../utils/validators.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.auth});
  final AuthProvider auth;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_busy || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final success = await widget.auth.login(
        _username.text.trim(),
        _password.text,
      );
      if (!mounted) return;
      if (success) {
        _password.clear();
        Navigator.of(context).pushNamedAndRemoveUntil('/home', (_) => false);
      } else {
        setState(
          () => _error =
              'اسم المستخدم أو كلمة المرور غير صحيحة، أو الحساب غير نشط.',
        );
      }
    } catch (_) {
      debugPrint('LoginScreen._login: local authentication failed');
      if (mounted) {
        setState(() => _error = 'تعذر تسجيل الدخول. يرجى المحاولة مرة أخرى.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    Widget constrained(Widget child) => Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: child,
      ),
    );
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: AppDecor.of(context).headerGradient,
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
                  child: constrained(
                    Column(
                      children: [
                        const IconChip(icon: Icons.school_rounded, size: 40),
                        const SizedBox(height: 16),
                        const PageHeading(
                          appTitle,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'الجامعة العربية الدولية',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyLarge!.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                child: constrained(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SoftCard(
                        child: AutofillGroup(
                          child: Form(
                            key: _form,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                LabeledField(
                                  label: 'اسم المستخدم',
                                  field: TextFormField(
                                    key: const Key('username'),
                                    controller: _username,
                                    decoration: const InputDecoration(
                                      prefixIcon: Icon(
                                        Icons.person_outline_rounded,
                                      ),
                                    ),
                                    autofillHints: const [
                                      AutofillHints.username,
                                    ],
                                    textInputAction: TextInputAction.next,
                                    autocorrect: false,
                                    validator: Validators.username,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                LabeledField(
                                  label: 'كلمة المرور',
                                  field: TextFormField(
                                    key: const Key('password'),
                                    controller: _password,
                                    decoration: const InputDecoration(
                                      prefixIcon: Icon(
                                        Icons.lock_outline_rounded,
                                      ),
                                    ),
                                    obscureText: true,
                                    enableSuggestions: false,
                                    autocorrect: false,
                                    autofillHints: const [
                                      AutofillHints.password,
                                    ],
                                    onFieldSubmitted: (_) => _login(),
                                    validator: Validators.password,
                                  ),
                                ),
                                if (_error != null)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 16),
                                    child: Semantics(
                                      liveRegion: true,
                                      child: Text(
                                        _error!,
                                        key: const Key('login-error'),
                                        style: TextStyle(color: scheme.error),
                                      ),
                                    ),
                                  ),
                                const SizedBox(height: 24),
                                FilledButton(
                                  key: const Key('login'),
                                  onPressed: _busy ? null : _login,
                                  child: _busy
                                      ? const SizedBox(
                                          width: 24,
                                          height: 24,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            semanticsLabel: 'جارٍ تسجيل الدخول',
                                          ),
                                        )
                                      : const Text('تسجيل الدخول'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'تعمل البيانات محلياً دون اتصال بالإنترنت.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium!.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CreateAccountForm extends StatefulWidget {
  const CreateAccountForm({super.key, required this.auth});
  final AuthService auth;

  @override
  State<CreateAccountForm> createState() => _CreateAccountFormState();
}

class _CreateAccountFormState extends State<CreateAccountForm> {
  final _form = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _fullName = TextEditingController();
  final _password = TextEditingController();
  final _email = TextEditingController();
  UserRole? _role;
  bool _busy = false;
  String? _message;
  bool _failed = false;

  @override
  void dispose() {
    _username.dispose();
    _fullName.dispose();
    _password.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() => _message = null);
    final invalid = _form.currentState!.validateGranularly();
    if (invalid.isNotEmpty) {
      await Scrollable.ensureVisible(invalid.first.context);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await widget.auth.createAccount(
        username: _username.text,
        fullName: _fullName.text,
        password: _password.text,
        email: _email.text,
        role: _role,
      );
      if (!mounted) return;
      _form.currentState!.reset();
      _username.clear();
      _fullName.clear();
      _password.clear();
      _email.clear();
      setState(() {
        _role = null;
        _failed = false;
        _message = 'تم إنشاء الحساب بنجاح.';
      });
    } on AccountCreationException catch (error) {
      if (mounted) {
        setState(() {
          _failed = true;
          _message = error.message;
        });
      }
    } catch (_) {
      debugPrint('CreateAccountForm._save: local account creation failed');
      if (mounted) {
        setState(() {
          _failed = true;
          _message = 'تعذر إنشاء الحساب. يرجى المحاولة مرة أخرى.';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PageHeading('إنشاء حساب موظف'),
        const SizedBox(height: 8),
        Text(
          'جميع الحقول مطلوبة باستثناء البريد الإلكتروني.',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 24),
        LabeledField(
          label: 'اسم المستخدم',
          field: TextFormField(
            key: const Key('staff-username'),
            controller: _username,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.person_outline_rounded),
            ),
            textInputAction: TextInputAction.next,
            autocorrect: false,
            validator: Validators.username,
          ),
        ),
        const SizedBox(height: 16),
        LabeledField(
          label: 'الاسم الكامل',
          field: TextFormField(
            key: const Key('staff-full-name'),
            controller: _fullName,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.badge_outlined),
            ),
            textInputAction: TextInputAction.next,
            validator: Validators.fullName,
          ),
        ),
        const SizedBox(height: 16),
        LabeledField(
          label: 'كلمة المرور',
          field: TextFormField(
            key: const Key('staff-password'),
            controller: _password,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.lock_outline_rounded),
            ),
            textInputAction: TextInputAction.next,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            autofillHints: const [AutofillHints.newPassword],
            validator: Validators.password,
          ),
        ),
        const SizedBox(height: 16),
        LabeledField(
          label: 'البريد الإلكتروني (اختياري)',
          field: TextFormField(
            key: const Key('staff-email'),
            controller: _email,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.mail_outline_rounded),
            ),
            errorBuilder: (context, error) => Text(
              error,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            textDirection: TextDirection.ltr,
            autocorrect: false,
            validator: Validators.email,
          ),
        ),
        const SizedBox(height: 16),
        LabeledField(
          label: 'نوع المستخدم',
          field: DropdownButtonFormField<UserRole>(
            key: const Key('staff-role'),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.work_outline_rounded),
            ),
            icon: const Icon(Icons.expand_more_rounded),
            isExpanded: true,
            validator: Validators.role,
            items: [
              for (final role in UserRole.values)
                DropdownMenuItem(value: role, child: Text(role.label)),
            ],
            onChanged: (role) => setState(() => _role = role),
          ),
        ),
        if (_message != null) ...[
          const SizedBox(height: 16),
          Semantics(
            liveRegion: true,
            child: Text(
              _message!,
              key: const Key('staff-message'),
              style: TextStyle(
                color: _failed ? Theme.of(context).colorScheme.error : null,
              ),
            ),
          ),
        ],
        const SizedBox(height: 24),
        FilledButton.icon(
          key: const Key('staff-save'),
          onPressed: _busy ? null : _save,
          icon: _busy
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    semanticsLabel: 'جارٍ إنشاء الحساب',
                  ),
                )
              : const Icon(Icons.person_add_alt_1_rounded),
          label: const Text('إنشاء الحساب'),
        ),
      ],
    ),
  );
}

class ChangePasswordForm extends StatefulWidget {
  const ChangePasswordForm({super.key, required this.auth});
  final AuthService auth;

  @override
  State<ChangePasswordForm> createState() => _ChangePasswordFormState();
}

class _ChangePasswordFormState extends State<ChangePasswordForm> {
  final _form = GlobalKey<FormState>();
  final _password = TextEditingController();
  bool _busy = false;
  bool _failed = false;
  String? _message;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() => _message = null);
    final invalid = _form.currentState!.validateGranularly();
    if (invalid.isNotEmpty) {
      await Scrollable.ensureVisible(invalid.first.context);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await widget.auth.changePassword(_password.text);
      if (!mounted) return;
      _form.currentState!.reset();
      _password.clear();
      setState(() {
        _failed = false;
        _message = 'تم تغيير كلمة المرور بنجاح.';
      });
    } on PasswordChangeException catch (error) {
      if (mounted) {
        setState(() {
          _failed = true;
          _message = error.message;
        });
      }
    } catch (_) {
      debugPrint('ChangePasswordForm._save: local password change failed');
      if (mounted) {
        setState(() {
          _failed = true;
          _message = 'تعذر تغيير كلمة المرور. يرجى المحاولة مرة أخرى.';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PageHeading('تغيير كلمة المرور'),
        const SizedBox(height: 8),
        Text(
          'أدخل كلمة مرور جديدة لحسابك.',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 24),
        LabeledField(
          label: 'كلمة المرور الجديدة',
          field: TextFormField(
            key: const Key('new-password'),
            controller: _password,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.lock_outline_rounded),
            ),
            validator: Validators.password,
            errorBuilder: (context, error) => Text(
              error,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            autofillHints: const [AutofillHints.newPassword],
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _save(),
          ),
        ),
        if (_message != null) ...[
          const SizedBox(height: 16),
          Semantics(
            liveRegion: true,
            child: Text(
              _message!,
              key: const Key('password-message'),
              style: TextStyle(
                color: _failed ? Theme.of(context).colorScheme.error : null,
              ),
            ),
          ),
        ],
        const SizedBox(height: 24),
        FilledButton.icon(
          key: const Key('password-save'),
          onPressed: _busy ? null : _save,
          icon: _busy
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    semanticsLabel: 'جارٍ تغيير كلمة المرور',
                  ),
                )
              : const Icon(Icons.lock_reset_rounded),
          label: const Text('حفظ كلمة المرور'),
        ),
      ],
    ),
  );
}
