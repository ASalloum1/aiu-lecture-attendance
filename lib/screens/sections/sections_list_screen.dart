import 'package:flutter/material.dart';

import '../../database/section_dao.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/validators.dart';

class SectionsListScreen extends StatefulWidget {
  const SectionsListScreen({super.key, required this.auth});
  final AuthService auth;
  @override
  State<SectionsListScreen> createState() => _SectionsListScreenState();
}

class _SectionsListScreenState extends State<SectionsListScreen> {
  final _form = GlobalKey<FormState>();
  late final _dao = SectionDao(widget.auth);
  final _number = TextEditingController();
  final _semester = TextEditingController();
  final _year = TextEditingController();
  SectionData? _data;
  int? _subject, _instructor;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _number.dispose();
    _semester.dispose();
    _year.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final data = await _dao.load();
      if (!mounted) return;
      setState(() {
        _data = data;
        _error = null;
        if (!data.subjects.containsKey(_subject)) _subject = null;
        if (!data.instructors.containsKey(_instructor)) _instructor = null;
      });
    } catch (_) {
      if (mounted) setState(() => _error = 'تعذر تحميل بيانات الشعب.');
    }
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final data = await _dao.create(
        subject: _subject!,
        instructor: _instructor!,
        number: _number.text,
        semester: _semester.text,
        year: _year.text,
      );
      if (!mounted) return;
      setState(() {
        _data = data;
        _number.clear();
      });
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('تم حفظ الشعبة.')));
    } on SectionException catch (e) {
      if (!mounted) return;
      await _load();
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'تعذر حفظ الشعبة. حاول مرة أخرى.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _choice(
    String key,
    String label,
    Map<int, String> options,
    int? value,
    ValueChanged<int?> change,
  ) => LabeledField(
    label: label,
    field: DropdownButtonFormField<int>(
      key: ValueKey(key),
      initialValue: value,
      isExpanded: true,
      itemHeight: null,
      items: [
        for (final option in options.entries)
          DropdownMenuItem(value: option.key, child: Text(option.value)),
      ],
      onChanged: change,
      validator: (id) => options.containsKey(id) ? null : 'اختر $label',
    ),
  );

  Widget _input(
    String key,
    String label,
    TextEditingController controller, {
    FormFieldValidator<String>? validator,
  }) => LabeledField(
    label: label,
    field: TextFormField(
      key: Key(key),
      controller: controller,
      textInputAction: controller == _number
          ? TextInputAction.done
          : TextInputAction.next,
      validator: validator ?? (value) => Validators.requiredText(value, label),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final data = _data;
    if (data == null) {
      return _error == null
          ? const Center(child: CircularProgressIndicator())
          : TextButton(
              onPressed: _load,
              child: Text('$_error اضغط لإعادة المحاولة.'),
            );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PageHeading('إنشاء شعبة'),
        const SizedBox(height: 16),
        if (data.subjects.isEmpty || data.instructors.isEmpty)
          const Text('لإنشاء شعبة، يجب توفر مادة ومدرس مرتبط بحساب نشط.')
        else
          AbsorbPointer(
            absorbing: _busy,
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _choice(
                    'section-subject',
                    'المادة',
                    data.subjects,
                    _subject,
                    (id) => _subject = id,
                  ),
                  const SizedBox(height: 16),
                  _choice(
                    'section-instructor',
                    'المدرس',
                    data.instructors,
                    _instructor,
                    (id) => _instructor = id,
                  ),
                  const SizedBox(height: 16),
                  _input('section-semester', 'الفصل الدراسي', _semester),
                  const SizedBox(height: 16),
                  _input(
                    'section-year',
                    'العام الدراسي',
                    _year,
                    validator: Validators.academicYear,
                  ),
                  const SizedBox(height: 16),
                  _input('section-number', 'رقم الشعبة', _number),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    key: const Key('section-save'),
                    onPressed: _busy ? null : _save,
                    icon: const Icon(Icons.add_rounded),
                    label: Text(_busy ? 'جارٍ الحفظ…' : 'حفظ الشعبة'),
                  ),
                ],
              ),
            ),
          ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Semantics(
              liveRegion: true,
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          ),
        const Divider(height: 40),
        const PageHeading('الشعب المسجلة'),
        if (data.sections.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text('لا توجد شعب مسجلة.'),
          ),
        for (final section in data.sections)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('${section.subject.label} · الشعبة ${section.number}'),
            // Isolate year ranges so RTL text does not reverse their endpoints.
            subtitle: Text(
              '${section.instructor.label} · ${section.semester} · \u2066${section.academicYear}\u2069',
            ),
          ),
      ],
    );
  }
}
