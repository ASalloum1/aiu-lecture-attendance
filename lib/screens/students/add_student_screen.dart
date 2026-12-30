import 'package:flutter/material.dart';

import '../../models/lecture.dart';
import '../../models/student.dart';
import '../../providers/student_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/validators.dart';

/// Adds a student, or edits [student] when one is given (FR6, FR8).
class AddStudentScreen extends StatefulWidget {
  const AddStudentScreen({
    super.key,
    required this.provider,
    required this.onDone,
    this.student,
  });
  final StudentProvider provider;
  final Student? student;
  final ValueChanged<bool> onDone;

  @override
  State<AddStudentScreen> createState() => _AddStudentScreenState();
}

class _AddStudentScreenState extends State<AddStudentScreen> {
  final _form = GlobalKey<FormState>();
  late final _values = <String, String>{
    if (widget.student case final student?) ...{
      'number': student.number,
      'name': student.name,
      'email': ?student.email,
      'phone': ?student.phone,
      'department': ?student.department,
      'year': ?student.year?.toString(),
    },
  };
  bool _busy = false;
  String? _error;

  /// A year is four digits; Arabic digits are accepted too.
  int? _parseYear(String? value) {
    final text = LectureInput.normalize(value ?? '');
    return RegExp(r'^[1-9][0-9]{3}$').hasMatch(text) ? int.parse(text) : null;
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() => _error = null);
    final invalid = _form.currentState!.validateGranularly();
    if (invalid.isNotEmpty) {
      await Scrollable.ensureVisible(invalid.first.context);
      return;
    }
    _form.currentState!.save();
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      await widget.provider.save(
        Student(
          id: widget.student?.id,
          number: _values['number']!,
          name: _values['name']!,
          email: _values['email'],
          phone: _values['phone'],
          department: _values['department'],
          year: _parseYear(_values['year']),
        ),
      );
      if (mounted) widget.onDone(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e is StudentException
              ? e.message
              : 'تعذر حفظ الطالب. يرجى المحاولة مرة أخرى.';
        });
      }
    }
  }

  Widget _field(
    String key,
    String label, {
    TextInputType? keyboard,
    FormFieldValidator<String>? validate,
  }) => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: LabeledField(
      label: label,
      field: TextFormField(
        key: Key('student-$key'),
        initialValue: _values[key],
        enabled: !_busy,
        keyboardType: keyboard,
        textDirection: keyboard == null ? null : TextDirection.ltr,
        errorBuilder: (context, error) => Text(
          error,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
        validator: validate,
        autovalidateMode: AutovalidateMode.onUserInteractionIfError,
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
        onSaved: (value) {
          final text = value?.trim() ?? '';
          if (text.isEmpty) {
            _values.remove(key);
          } else {
            _values[key] = text;
          }
        },
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => PopScope(
    // The phone's Back button closes this view, but never in mid-save.
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop && !_busy) widget.onDone(false);
    },
    child: Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeading(
            widget.student == null ? 'إضافة طالب' : 'تعديل بيانات الطالب',
          ),
          const Text('الرقم الجامعي والاسم الكامل مطلوبان.'),
          _field('number', 'الرقم الجامعي', validate: StudentProvider.number),
          _field('name', 'الاسم الكامل', validate: Validators.fullName),
          _field(
            'email',
            'البريد الإلكتروني',
            keyboard: TextInputType.emailAddress,
            validate: Validators.email,
          ),
          _field(
            'phone',
            'رقم الهاتف',
            keyboard: TextInputType.phone,
            validate: Validators.phone,
          ),
          _field('department', 'القسم'),
          _field(
            'year',
            'سنة الالتحاق',
            keyboard: TextInputType.number,
            validate: (v) =>
                v != null && v.trim().isNotEmpty && _parseYear(v) == null
                ? 'أدخل سنة الالتحاق من أربعة أرقام'
                : null,
          ),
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
            onPressed: _busy ? null : _save,
            child: _busy
                ? const CircularProgressIndicator(semanticsLabel: 'جارٍ الحفظ')
                : const Text('حفظ الطالب'),
          ),
          TextButton(
            onPressed: _busy ? null : () => widget.onDone(false),
            child: const Text('إلغاء'),
          ),
        ],
      ),
    ),
  );
}
