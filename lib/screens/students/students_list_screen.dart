import 'package:flutter/material.dart';

import '../../providers/student_provider.dart';
import '../../services/auth_service.dart';
import '../../widgets/search_field.dart';
import '../../widgets/student_card.dart';
import 'add_student_screen.dart';
import 'student_details_screen.dart';

class StudentsListScreen extends StatefulWidget {
  const StudentsListScreen({super.key, required this.auth});
  final AuthService auth;

  @override
  State<StudentsListScreen> createState() => _StudentsListScreenState();
}

class _StudentsListScreenState extends State<StudentsListScreen> {
  final _search = TextEditingController();
  late final StudentProvider _students;

  // The form and the details replace the list inside the same page.
  bool _editing = false;
  int? _openedId;
  String? _message;

  @override
  void initState() {
    super.initState();
    _students = StudentProvider(widget.auth)..load();
  }

  @override
  void dispose() {
    _students.dispose();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_editing) {
      return AddStudentScreen(
        provider: _students,
        student: _students.byId(_openedId),
        onDone: (saved) => setState(() {
          _editing = false;
          _message = saved ? 'تم حفظ الطالب بنجاح.' : null;
        }),
      );
    }
    return ListenableBuilder(
      listenable: _students,
      builder: (context, _) {
        final opened = _students.byId(_openedId);
        if (opened == null || _students.failed) return _list();
        return StudentDetailsScreen(
          provider: _students,
          student: opened,
          message: _message,
          onEdit: () => setState(() => _editing = true),
          onBack: () => setState(() {
            _openedId = null;
            _message = null;
          }),
          onDeleted: () {
            if (!mounted) return;
            setState(() {
              _openedId = null;
              _message = 'تم حذف الطالب.';
            });
          },
        );
      },
    );
  }

  Widget _list() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FilledButton.icon(
        onPressed: _students.loading
            ? null
            : () => setState(() {
                _openedId = null;
                _editing = true;
              }),
        icon: const Icon(Icons.person_add_outlined),
        label: const Text('إضافة طالب'),
      ),
      if (_message case final message?)
        Semantics(liveRegion: true, child: Text(message)),
      const SizedBox(height: 16),
      SearchField(
        fieldKey: const Key('student-search'),
        label: 'البحث بالاسم أو الرقم الجامعي',
        controller: _search,
        onChanged: (value) {
          _message = null;
          _students.search(value);
        },
      ),
      const SizedBox(height: 16),
      if (_students.loading)
        const Center(
          child: CircularProgressIndicator(semanticsLabel: 'جارٍ تحميل الطلاب'),
        )
      else if (_students.failed) ...[
        const Text('تعذر تحميل الطلاب.'),
        TextButton(
          onPressed: _students.load,
          child: const Text('إعادة المحاولة'),
        ),
      ] else if (_students.empty)
        const Text('لا يوجد طلاب مسجلون بعد.')
      else if (_students.matches.isEmpty)
        const Text('لا توجد نتائج مطابقة.')
      else
        for (final student in _students.matches)
          StudentCard(
            student: student,
            onOpen: () => setState(() {
              _openedId = student.id;
              _message = null;
            }),
          ),
    ],
  );
}
