import 'package:flutter/material.dart';

import '../../models/user.dart';
import '../../services/account_validation.dart';
import '../../services/auth_service.dart';
import '../../widgets/form_parts.dart';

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
            validator: AccountValidation.username,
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
            validator: AccountValidation.fullName,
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
            validator: AccountValidation.password,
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
            validator: AccountValidation.email,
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
            validator: AccountValidation.role,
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
