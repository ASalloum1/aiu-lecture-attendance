import 'package:flutter/material.dart';

import '../../database/subject_dao.dart';
import '../../models/subject.dart';
import '../../theme/app_theme.dart';
import '../../utils/validators.dart';

/// Adds a subject, or edits [subject] when one is given (FR13).
class AddSubjectScreen extends StatefulWidget {
  const AddSubjectScreen({
    super.key,
    required this.dao,
    required this.onSaved,
    required this.onCancel,
    this.subject,
  });
  final SubjectDao dao;
  final Subject? subject;
  final ValueChanged<List<Subject>> onSaved;
  final VoidCallback onCancel;

  @override
  State<AddSubjectScreen> createState() => _AddSubjectScreenState();
}

class _AddSubjectScreenState extends State<AddSubjectScreen> {
  final _form = GlobalKey<FormState>();
  late final _code = TextEditingController(text: widget.subject?.code);
  late final _name = TextEditingController(text: widget.subject?.name);
  late final _hours = TextEditingController(
    // One hour is the default in the database too.
    text: '${widget.subject?.creditHours ?? 1}',
  );
  late final _department = TextEditingController(
    text: widget.subject?.department,
  );
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    _name.dispose();
    _hours.dispose();
    _department.dispose();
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
      final subjects = await widget.dao.save(
        id: widget.subject?.id,
        code: _code.text,
        name: _name.text,
        creditHours: _hours.text,
        department: _department.text,
      );
      if (mounted) widget.onSaved(subjects);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e is SubjectException
            ? e.message
            : 'تعذر حفظ المادة. حاول مرة أخرى.';
      });
    }
  }

  Widget _field(
    String key,
    String label,
    TextEditingController controller,
    FormFieldValidator<String>? validator, {
    TextInputType? keyboard,
  }) => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: LabeledField(
      label: label,
      field: TextFormField(
        key: Key('subject-$key'),
        controller: controller,
        enabled: !_busy,
        keyboardType: keyboard,
        validator: validator,
        autovalidateMode: AutovalidateMode.onUserInteractionIfError,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => PopScope(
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
          PageHeading(widget.subject == null ? 'إضافة مادة' : 'تعديل المادة'),
          _field('code', 'رمز المادة', _code, Validators.subjectCode),
          _field('name', 'اسم المادة', _name, Validators.subjectName),
          _field(
            'hours',
            'عدد الساعات',
            _hours,
            Validators.creditHours,
            keyboard: TextInputType.number,
          ),
          _field('department', 'القسم (اختياري)', _department, null),
          const SizedBox(height: 24),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ),
          FilledButton(
            key: const Key('subject-save'),
            onPressed: _busy ? null : _save,
            child: Text(_busy ? 'جارٍ الحفظ…' : 'حفظ المادة'),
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
