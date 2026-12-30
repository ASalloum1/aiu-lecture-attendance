import 'package:flutter/material.dart';

import '../../database/user_dao.dart';
import '../../models/instructor.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';

/// Lists instructors, and adds or edits their details (FR12).
class InstructorsListScreen extends StatefulWidget {
  const InstructorsListScreen({super.key, required this.auth});
  final AuthService auth;

  @override
  State<InstructorsListScreen> createState() => _InstructorsListScreenState();
}

class _InstructorsListScreenState extends State<InstructorsListScreen> {
  late final _dao = InstructorDao(widget.auth);
  InstructorData? _data;
  bool _failed = false;

  // The form replaces the list inside the same page.
  bool _editing = false;
  Instructor? _selected;
  String? _message;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final data = await _dao.load();
      if (mounted) setState(() => _data = data);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  void _open(Instructor? instructor) => setState(() {
    _selected = instructor;
    _editing = true;
    _message = null;
  });

  void _close() => setState(() => _editing = false);

  @override
  Widget build(BuildContext context) => _editing
      ? _InstructorForm(
          dao: _dao,
          accounts: _data!.accounts,
          instructor: _selected,
          onCancel: _close,
          onSaved: (data) => setState(() {
            _data = data;
            _editing = false;
            _message = 'تم حفظ المدرس بنجاح.';
          }),
        )
      : _list();

  Widget _list() {
    if (_failed) {
      return TextButton(
        onPressed: _load,
        child: const Text('تعذر تحميل المدرسين. اضغط لإعادة المحاولة.'),
      );
    }
    final data = _data;
    if (data == null) {
      return const Center(
        child: CircularProgressIndicator(semanticsLabel: 'جارٍ تحميل المدرسين'),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (data.accounts.isEmpty)
          const Text(
            'لإضافة مدرس، أنشئ أولاً حساباً من نوع «المدرس» في صفحة المستخدمون.',
          )
        else
          FilledButton.icon(
            key: const Key('instructor-add'),
            onPressed: () => _open(null),
            icon: const Icon(Icons.person_add_outlined),
            label: const Text('إضافة مدرس'),
          ),
        if (_message case final message?)
          Semantics(liveRegion: true, child: Text(message)),
        const SizedBox(height: 16),
        if (data.instructors.isEmpty) const Text('لا يوجد مدرسون مسجلون بعد.'),
        for (final instructor in data.instructors)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(instructor.label),
            subtitle: Text(
              'الرقم الوظيفي: ${instructor.employeeNumber ?? 'غير محدد'}\n'
              'التخصص: ${instructor.specialization ?? 'غير محدد'}',
            ),
            trailing: IconButton(
              key: Key('instructor-edit-${instructor.username}'),
              tooltip: 'تعديل ${instructor.fullName}',
              onPressed: () => _open(instructor),
              icon: const Icon(Icons.edit_outlined),
            ),
          ),
      ],
    );
  }
}

/// Adds an instructor to an existing account, or edits [instructor].
class _InstructorForm extends StatefulWidget {
  const _InstructorForm({
    required this.dao,
    required this.accounts,
    required this.instructor,
    required this.onSaved,
    required this.onCancel,
  });
  final InstructorDao dao;
  final Map<int, String> accounts;
  final Instructor? instructor;
  final ValueChanged<InstructorData> onSaved;
  final VoidCallback onCancel;

  @override
  State<_InstructorForm> createState() => _InstructorFormState();
}

class _InstructorFormState extends State<_InstructorForm> {
  final _form = GlobalKey<FormState>();
  late final _number = TextEditingController(
    text: widget.instructor?.employeeNumber,
  );
  late final _specialization = TextEditingController(
    text: widget.instructor?.specialization,
  );
  int? _account;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _number.dispose();
    _specialization.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() => _error = null);
    final invalid = _form.currentState!.validateGranularly();
    if (invalid.isNotEmpty) {
      await Scrollable.ensureVisible(invalid.first.context);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      final instructor = widget.instructor;
      final data = instructor == null
          ? await widget.dao.add(
              userId: _account!,
              employeeNumber: _number.text,
              specialization: _specialization.text,
            )
          : await widget.dao.update(
              id: instructor.id,
              employeeNumber: _number.text,
              specialization: _specialization.text,
            );
      if (mounted) widget.onSaved(data);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e is InstructorException
            ? e.message
            : 'تعذر حفظ المدرس. حاول مرة أخرى.';
      });
    }
  }

  Widget _field(String key, String label, TextEditingController controller) =>
      Padding(
        padding: const EdgeInsets.only(top: 16),
        child: LabeledField(
          label: label,
          field: TextFormField(
            key: Key('instructor-$key'),
            controller: controller,
            enabled: !_busy,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final instructor = widget.instructor;
    return PopScope(
      // The phone's Back button closes this view, but never in mid-save.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_busy) widget.onCancel();
      },
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeading(instructor == null ? 'إضافة مدرس' : 'تعديل المدرس'),
            const SizedBox(height: 16),
            if (instructor == null)
              LabeledField(
                label: 'حساب المدرس',
                field: DropdownButtonFormField<int>(
                  key: const Key('instructor-account'),
                  isExpanded: true,
                  itemHeight: null,
                  items: [
                    for (final account in widget.accounts.entries)
                      DropdownMenuItem(
                        value: account.key,
                        child: Text(account.value),
                      ),
                  ],
                  onChanged: _busy ? null : (id) => _account = id,
                  validator: (id) => id == null ? 'اختر حساب المدرس' : null,
                ),
              )
            else
              Text('الحساب: ${instructor.label}'),
            _field('number', 'الرقم الوظيفي (اختياري)', _number),
            _field('specialization', 'التخصص (اختياري)', _specialization),
            const SizedBox(height: 24),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              ),
            FilledButton(
              key: const Key('instructor-save'),
              onPressed: _busy ? null : _save,
              child: Text(_busy ? 'جارٍ الحفظ…' : 'حفظ المدرس'),
            ),
            TextButton(
              onPressed: _busy ? null : widget.onCancel,
              child: const Text('إلغاء'),
            ),
          ],
        ),
      ),
    );
  }
}
