import 'package:flutter/material.dart';

import '../../models/user.dart';
import '../../services/account_validation.dart';
import '../../services/auth_service.dart';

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
        Semantics(
          header: true,
          child: Text(
            'تغيير كلمة المرور',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'أدخل كلمة مرور جديدة لحسابك.',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 24),
        TextFormField(
          key: const Key('new-password'),
          controller: _password,
          decoration: const InputDecoration(
            labelText: 'كلمة المرور الجديدة',
            prefixIcon: Icon(Icons.lock_outline_rounded),
          ),
          validator: AccountValidation.password,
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
