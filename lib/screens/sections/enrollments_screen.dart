import 'package:flutter/material.dart';

import '../../database/section_dao.dart';
import '../../models/enrollment.dart';
import '../../models/student.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';

class EnrollmentsScreen extends StatefulWidget {
  const EnrollmentsScreen({super.key, required this.auth});
  final AuthService auth;

  @override
  State<EnrollmentsScreen> createState() => _EnrollmentsScreenState();
}

class _EnrollmentsScreenState extends State<EnrollmentsScreen> {
  late final _dao = EnrollmentDao(widget.auth);
  EnrollmentData? _data;
  int? _section, _student;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _select(null);
  }

  Future<void> _select(int? id) async {
    if (_busy) return;
    setState(() {
      _section = id;
      _student = null;
      _data = null;
      _error = null;
      _busy = true;
    });
    try {
      final data = await _dao.load(id);
      if (!mounted) return;
      setState(() {
        _data = data;
        if (!data.sections.any((s) => s.id == id)) _section = null;
      });
    } catch (_) {
      if (mounted) setState(() => _error = 'تعذر تحميل بيانات التسجيل.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save({Enrollment? withdrawal}) async {
    final id = _section;
    if (_busy || id == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final data = withdrawal == null
          ? await _dao.enroll(id, _student!)
          : await _dao.withdraw(id, withdrawal.studentId);
      if (!mounted) return;
      setState(() {
        _data = data;
        _student = null;
      });
    } on EnrollmentException catch (e) {
      // Refresh options that may have become invalid since selection.
      final data = await _reloadAfterFailure(id);
      if (!mounted) return;
      setState(() {
        _error = e.message;
        if (data != null) {
          _data = data;
          if (!data.students.containsKey(_student)) _student = null;
          if (!data.sections.any((s) => s.id == id)) _section = null;
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'تعذر حفظ التغييرات. حاول مرة أخرى.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<EnrollmentData?> _reloadAfterFailure(int id) async {
    try {
      return await _dao.load(id);
    } catch (_) {
      return null;
    }
  }

  String _label(Student student) => '${student.name} (${student.number})';

  Future<void> _confirm(Enrollment entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إلغاء التسجيل'),
        content: Text(
          'هل تريد إلغاء تسجيل ${_label(entry.student)} في هذه الشعبة؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('تراجع'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('تأكيد الإلغاء'),
          ),
        ],
      ),
    );
    if (mounted && confirmed == true) await _save(withdrawal: entry);
  }

  Widget _choice(
    String key,
    String label,
    int? value,
    Map<int, String> items,
    ValueChanged<int?> onChanged,
  ) => LabeledField(
    label: label,
    field: DropdownButtonFormField<int>(
      key: Key(key),
      initialValue: value,
      isExpanded: true,
      isDense: false,
      itemHeight: null,
      hint: Text('اختر $label'),
      items: [
        for (final item in items.entries)
          DropdownMenuItem(value: item.key, child: Text(item.value)),
      ],
      onChanged: _busy ? null : onChanged,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final data = _data;
    if (data == null) {
      return _busy
          ? const Text('جارٍ تحميل بيانات التسجيل…')
          : TextButton(
              onPressed: () => _select(_section),
              child: Text('$_error اضغط لإعادة المحاولة.'),
            );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PageHeading('التسجيل في شعبة'),
        const SizedBox(height: 16),
        if (data.sections.isEmpty)
          const Text('لا توجد شعب مسجلة.')
        else
          _choice('enrollment-section', 'الشعبة', _section, {
            for (final s in data.sections)
              s.id:
                  '${s.subject.label} · الشعبة ${s.number}\n${s.semester} · \u2066${s.academicYear}\u2069',
          }, _select),
        if (_section != null) ...[
          const SizedBox(height: 16),
          if (data.students.isEmpty)
            const Text('لا يوجد طلاب متاحون للتسجيل.')
          else ...[
            _choice(
              'enrollment-student',
              'الطالب',
              _student,
              {for (final e in data.students.entries) e.key: _label(e.value)},
              (id) => setState(() {
                _student = id;
                _error = null;
              }),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('enroll'),
              onPressed: _busy || _student == null ? null : () => _save(),
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: const Text('تسجيل الطالب'),
            ),
          ],
        ],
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
        if (_section != null) ...[
          const Divider(height: 36),
          const PageHeading('الطلاب المسجلون'),
          const SizedBox(height: 12),
          Column(
            key: const Key('roster'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (data.roster.isEmpty)
                const Text('لا يوجد طلاب مسجلون في هذه الشعبة.'),
              for (final entry in data.roster) ...[
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      _label(entry.student),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    TextButton.icon(
                      onPressed: _busy ? null : () => _confirm(entry),
                      icon: const Icon(Icons.person_remove_outlined),
                      label: const Text('إلغاء التسجيل'),
                    ),
                  ],
                ),
                const Divider(),
              ],
            ],
          ),
        ],
      ],
    );
  }
}
