import 'package:flutter/material.dart';

import '../../models/lecture.dart';
import '../../providers/lecture_provider.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import 'add_lecture_screen.dart';

class LecturesListScreen extends StatefulWidget {
  const LecturesListScreen({super.key, required this.auth});
  final AuthService auth;
  @override
  State<LecturesListScreen> createState() => _LecturesListScreenState();
}

class _LecturesListScreenState extends State<LecturesListScreen> {
  late final LectureProvider provider;
  @override
  void initState() {
    super.initState();
    provider = LectureProvider(widget.auth)..load();
  }

  @override
  void dispose() {
    provider.dispose();
    super.dispose();
  }

  Widget _filter<T>(
    String key,
    String label,
    String all,
    T? value,
    Map<T, String> items,
    ValueChanged<T?> change,
  ) => LabeledField(
    label: label,
    field: DropdownButtonFormField<T>(
      key: Key('filter-$key'),
      initialValue: value,
      isExpanded: true,
      isDense: false,
      itemHeight: null,
      hint: Text(all),
      items: [
        DropdownMenuItem<T>(value: null, child: Text(all)),
        for (final e in items.entries)
          DropdownMenuItem<T>(value: e.key, child: Text(e.value)),
      ],
      onChanged: change,
    ),
  );

  Future<void> _cancel(BuildContext context, Lecture lecture) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('هل تريد إلغاء المحاضرة؟'),
        content: const Text(
          'سيبقى سجل المحاضرة في الجدول، ولن يُسمح بتسجيل الحضور لها.',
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
    if (confirmed != true || !context.mounted) return;
    try {
      await provider.cancel(lecture);
    } catch (error) {
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          content: Text(
            error is LectureException
                ? error.message
                : 'تعذر إلغاء المحاضرة. حاول مرة أخرى.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إغلاق'),
            ),
          ],
        ),
      );
    }
  }

  void _details(int id) {
    showDialog<void>(
      context: context,
      builder: (context) => ListenableBuilder(
        listenable: provider,
        builder: (context, _) {
          final l = provider.schedule!.lectures.firstWhere(
            (item) => item.id == id,
          );
          final s = l.section;
          return AlertDialog(
            title: const Text('تفاصيل المحاضرة'),
            scrollable: true,
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${s.subject.label} · الشعبة ${s.number}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text('${s.semester} · \u2066${s.academicYear}\u2069'),
                Text(s.instructor.label),
                const Divider(height: 24),
                Text('التاريخ: \u2066${l.date}\u2069'),
                Text('الوقت: ${l.timeRange}'),
                Text('الحالة: ${l.statusLabel}'),
                if (l.topic != null) Text('الموضوع: ${l.topic}'),
              ],
            ),
            actions: [
              if (provider.canManage && l.status == 'scheduled') ...[
                FilledButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          AddLectureScreen(provider: provider, lecture: l),
                    ),
                  ),
                  child: const Text('تعديل المحاضرة'),
                ),
                TextButton(
                  onPressed: () => _cancel(context, l),
                  child: const Text('إلغاء المحاضرة'),
                ),
              ],
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('إغلاق'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    key: const Key('lecture-schedule'),
    listenable: provider,
    builder: (context, child) {
      final data = provider.schedule;
      if (provider.loading) return const Text('جارٍ تحميل الجدول…');
      if (data == null) {
        return TextButton(
          onPressed: provider.load,
          child: const Text('تعذر تحميل الجدول. اضغط لإعادة المحاولة.'),
        );
      }
      final lectures = data.lectures;
      final matches = provider.matches.toList();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (provider.canManage) ...[
            if (data.sections.isEmpty)
              const Text('لا توجد شعب متاحة لإنشاء محاضرة.')
            else
              FilledButton.icon(
                key: const Key('add-lecture'),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => AddLectureScreen(provider: provider),
                  ),
                ),
                icon: const Icon(Icons.add_rounded),
                label: const Text('إنشاء محاضرة'),
              ),
            const SizedBox(height: 20),
          ],
          _filter<String>(
            'day',
            'اليوم',
            'كل الأيام',
            provider.day,
            {for (final l in lectures) l.date: l.date},
            (day) => provider.filter(
              day: day,
              subject: provider.subject,
              instructor: provider.instructor,
            ),
          ),
          const SizedBox(height: 12),
          _filter<int>(
            'subject',
            'المادة',
            'كل المواد',
            provider.subject,
            {
              for (final l in lectures)
                l.section.subject.id: l.section.subject.label,
            },
            (subject) => provider.filter(
              day: provider.day,
              subject: subject,
              instructor: provider.instructor,
            ),
          ),
          if (provider.canManage) ...[
            const SizedBox(height: 12),
            _filter<int>(
              'instructor',
              'المدرس',
              'كل المدرسين',
              provider.instructor,
              {
                for (final l in lectures)
                  l.section.instructor.id: l.section.instructor.label,
              },
              (instructor) => provider.filter(
                day: provider.day,
                subject: provider.subject,
                instructor: instructor,
              ),
            ),
          ],
          const Divider(height: 32),
          const PageHeading('المحاضرات'),
          if (matches.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                lectures.isEmpty
                    ? 'لا توجد محاضرات بعد.'
                    : 'لا توجد محاضرات مطابقة.',
              ),
            ),
          for (final l in matches) ...[
            ListTile(
              key: ValueKey(l.id),
              contentPadding: EdgeInsets.zero,
              title: Text(l.topic ?? l.section.subject.label),
              subtitle: Text(
                '${l.section.subject.label} · الشعبة ${l.section.number}\n${l.section.instructor.label}\n\u2066${l.date}\u2069 · ${l.timeRange}\n${l.statusLabel}',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => _details(l.id),
            ),
            const Divider(),
          ],
        ],
      );
    },
  );
}
