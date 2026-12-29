import 'package:flutter/material.dart';

import '../../database/subject_dao.dart';
import '../../models/lecture.dart';
import '../../models/subject.dart';
import '../../services/auth_service.dart';
import '../../widgets/search_field.dart';
import 'add_subject_screen.dart';

/// Lists and searches subjects, and opens the add and edit form (FR13).
class SubjectsListScreen extends StatefulWidget {
  const SubjectsListScreen({super.key, required this.auth});
  final AuthService auth;

  @override
  State<SubjectsListScreen> createState() => _SubjectsListScreenState();
}

class _SubjectsListScreenState extends State<SubjectsListScreen> {
  late final _dao = SubjectDao(widget.auth);
  final _search = TextEditingController();
  List<Subject>? _subjects;
  bool _failed = false;

  // The form replaces the list inside the same page.
  bool _editing = false;
  Subject? _selected;
  String? _message;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final subjects = await _dao.list();
      if (mounted) setState(() => _subjects = subjects);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  void _open(Subject? subject) => setState(() {
    _selected = subject;
    _editing = true;
    _message = null;
  });

  void _close() => setState(() => _editing = false);

  bool _matches(Subject subject) {
    final query = _search.text.trim().toLowerCase();
    return subject.name.toLowerCase().contains(query) ||
        subject.code.toLowerCase().contains(LectureInput.normalize(query));
  }

  @override
  Widget build(BuildContext context) => _editing
      ? AddSubjectScreen(
          dao: _dao,
          subject: _selected,
          onCancel: _close,
          onSaved: (subjects) => setState(() {
            _subjects = subjects;
            _editing = false;
            _message = 'تم حفظ المادة بنجاح.';
          }),
        )
      : _list();

  Widget _list() {
    if (_failed) {
      return TextButton(
        onPressed: _load,
        child: const Text('تعذر تحميل المواد. اضغط لإعادة المحاولة.'),
      );
    }
    final subjects = _subjects;
    if (subjects == null) {
      return const Center(
        child: CircularProgressIndicator(semanticsLabel: 'جارٍ تحميل المواد'),
      );
    }
    final shown = subjects.where(_matches).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          key: const Key('subject-add'),
          onPressed: () => _open(null),
          icon: const Icon(Icons.add_rounded),
          label: const Text('إضافة مادة'),
        ),
        if (_message case final message?)
          Semantics(liveRegion: true, child: Text(message)),
        const SizedBox(height: 16),
        SearchField(
          fieldKey: const Key('subject-search'),
          label: 'البحث باسم المادة أو رمزها',
          controller: _search,
          onChanged: (_) => setState(() => _message = null),
        ),
        const SizedBox(height: 16),
        if (subjects.isEmpty)
          const Text('لا توجد مواد مسجلة بعد.')
        else if (shown.isEmpty)
          const Text('لا توجد نتائج مطابقة.'),
        for (final subject in shown)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(subject.name),
            // Keep a Latin code readable inside right-to-left text.
            subtitle: Text(
              'الرمز: \u2066${subject.code}\u2069 · عدد الساعات: ${subject.creditHours}'
              '${subject.department == null ? '' : '\nالقسم: ${subject.department}'}',
            ),
            trailing: IconButton(
              key: Key('subject-edit-${subject.code}'),
              tooltip: 'تعديل ${subject.name}',
              onPressed: () => _open(subject),
              icon: const Icon(Icons.edit_outlined),
            ),
          ),
      ],
    );
  }
}
