import 'package:flutter/material.dart';

import '../../providers/student_provider.dart';
import '../../services/auth_service.dart';
import '../../widgets/search_field.dart';
import '../../widgets/student_card.dart';
import 'add_student_screen.dart';

class StudentsListScreen extends StatefulWidget {
  const StudentsListScreen({super.key, required this.auth});
  final AuthService auth;

  @override
  State<StudentsListScreen> createState() => _StudentsListScreenState();
}

class _StudentsListScreenState extends State<StudentsListScreen> {
  final _search = TextEditingController();
  late final StudentProvider _students;

  bool _adding = false;
  bool _saved = false;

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
    if (_adding) {
      return AddStudentScreen(
        provider: _students,
        onDone: (saved) => setState(() {
          _adding = false;
          _saved = saved;
        }),
      );
    }
    return ListenableBuilder(
      listenable: _students,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
            onPressed: _students.loading
                ? null
                : () => setState(() => _adding = true),
            icon: const Icon(Icons.person_add_outlined),
            label: const Text('إضافة طالب'),
          ),
          if (_saved)
            Semantics(
              liveRegion: true,
              child: const Text('تم حفظ الطالب بنجاح.'),
            ),
          const SizedBox(height: 16),
          SearchField(
            fieldKey: const Key('student-search'),
            label: 'البحث بالاسم أو الرقم الجامعي',
            controller: _search,
            onChanged: (value) {
              _saved = false;
              _students.search(value);
            },
          ),
          const SizedBox(height: 16),
          if (_students.loading)
            const Center(
              child: CircularProgressIndicator(
                semanticsLabel: 'جارٍ تحميل الطلاب',
              ),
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
              StudentCard(student: student),
        ],
      ),
    );
  }
}
