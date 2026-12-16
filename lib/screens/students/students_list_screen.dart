import 'package:flutter/material.dart';

import '../../models/student.dart';
import '../../services/student_service.dart';
import '../../widgets/form_parts.dart';
import 'add_student_form.dart';

class StudentsListScreen extends StatefulWidget {
  const StudentsListScreen({super.key, required this.service});
  final StudentService service;
  @override
  State<StudentsListScreen> createState() => _StudentsListScreenState();
}

class _StudentsListScreenState extends State<StudentsListScreen> {
  final _search = TextEditingController();
  late Future<List<Student>> _students = widget.service.list();
  bool _adding = false;
  bool _saved = false;
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_adding) {
      return AddStudentForm(
        service: widget.service,
        onDone: (saved) => setState(() {
          _adding = false;
          _saved = saved;
          if (saved) _students = widget.service.list();
        }),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: () => setState(() => _adding = true),
          icon: const Icon(Icons.person_add_outlined),
          label: const Text('إضافة طالب'),
        ),
        if (_saved)
          Semantics(
            liveRegion: true,
            child: const Text('تم حفظ الطالب بنجاح.'),
          ),
        const SizedBox(height: 16),
        LabeledField(
          label: 'البحث بالاسم أو الرقم الجامعي',
          field: TextField(
            key: const Key('student-search'),
            controller: _search,
            onChanged: (_) => setState(() => _saved = false),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'مسح البحث',
                      onPressed: () => setState(() {
                        _search.clear();
                        _saved = false;
                      }),
                      icon: const Icon(Icons.clear),
                    ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        FutureBuilder(
          future: _students,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(
                child: CircularProgressIndicator(
                  semanticsLabel: 'جارٍ تحميل الطلاب',
                ),
              );
            }
            if (snapshot.hasError) {
              return Column(
                children: [
                  const Text('تعذر تحميل الطلاب.'),
                  TextButton(
                    onPressed: () =>
                        setState(() => _students = widget.service.list()),
                    child: const Text('إعادة المحاولة'),
                  ),
                ],
              );
            }
            final students = snapshot.requireData;
            if (students.isEmpty) return const Text('لا يوجد طلاب مسجلون بعد.');
            final query = _search.text.trim().toLowerCase();
            final matches = students.where(
              (s) =>
                  s.name.toLowerCase().contains(query) ||
                  s.number.toLowerCase().contains(query),
            );
            if (matches.isEmpty) return const Text('لا توجد نتائج مطابقة.');
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final s in matches) ...[
                  const Divider(height: 24),
                  Text(s.name, style: Theme.of(context).textTheme.titleMedium),
                  Text('الرقم الجامعي: ${s.number}'),
                  if (s.department != null) Text('القسم: ${s.department}'),
                  if (s.year != null) Text('سنة الالتحاق: ${s.year}'),
                  if (s.email != null)
                    Text('البريد الإلكتروني: \u2066${s.email}\u2069'),
                  if (s.phone != null) Text('الهاتف: \u2066${s.phone}\u2069'),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}
