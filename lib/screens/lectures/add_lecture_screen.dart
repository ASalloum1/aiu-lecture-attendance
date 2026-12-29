import 'package:flutter/material.dart';

import '../../models/lecture.dart';
import '../../providers/lecture_provider.dart';
import '../../theme/app_theme.dart';

class AddLectureScreen extends StatefulWidget {
  const AddLectureScreen({super.key, required this.provider, this.lecture});
  final Lecture? lecture;
  final LectureProvider provider;
  @override
  State<AddLectureScreen> createState() => _AddLectureScreenState();
}

class _AddLectureScreenState extends State<AddLectureScreen> {
  final form = GlobalKey<FormState>();
  final date = TextEditingController(),
      start = TextEditingController(),
      end = TextEditingController(),
      topic = TextEditingController();
  int? section;
  bool busy = false;
  String? error;

  @override
  void initState() {
    super.initState();
    final lecture = widget.lecture;
    if (lecture == null) return;
    section = lecture.section.id;
    date.text = lecture.date;
    start.text = lecture.start;
    end.text = lecture.end;
    topic.text = lecture.topic ?? '';
  }

  @override
  void dispose() {
    for (final c in [date, start, end, topic]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!form.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.provider.save(
        lectureId: widget.lecture?.id,
        sectionId: section!,
        date: date.text,
        start: start.text,
        end: end.text,
        topic: topic.text,
      );
      if (mounted) Navigator.pop(context);
    } on LectureException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) setState(() => error = 'تعذر حفظ المحاضرة. حاول مرة أخرى.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _pick(TextEditingController c) async {
    if (c == date) {
      final value = await showDatePicker(
        context: context,
        firstDate: DateTime(1),
        lastDate: DateTime(9999, 12, 31),
        initialDate: LectureInput.dateError(date.text) == null
            ? DateTime.parse(LectureInput.normalize(date.text))
            : DateTime.now(),
      );
      if (mounted && value != null) {
        c.text = value.toIso8601String().split('T').first;
      }
    } else {
      final value = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.now(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        ),
      );
      if (mounted && value != null) {
        c.text =
            "${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}";
      }
    }
  }

  Widget _input(
    String key,
    String label,
    TextEditingController c,
    String? Function(String) validate,
  ) => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Expanded(
        child: LabeledField(
          label: label,
          field: TextFormField(
            key: Key('lecture-$key'),
            controller: c,
            textDirection: TextDirection.ltr,
            validator: (v) => validate(v ?? ''),
            decoration: InputDecoration(
              hintText: c == date ? 'YYYY-MM-DD' : 'HH:MM',
              errorMaxLines: 3,
            ),
          ),
        ),
      ),
      const SizedBox(width: 8),
      IconButton(
        tooltip: 'اختر $label',
        onPressed: () => _pick(c),
        icon: Icon(
          c == date ? Icons.calendar_today_outlined : Icons.schedule_rounded,
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => PopScope(
    // Leaving in mid-save would make the save close the page below as well.
    canPop: !busy,
    child: Scaffold(
      appBar: AppBar(
        title: Text(widget.lecture == null ? 'إنشاء محاضرة' : 'تعديل المحاضرة'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: SoftCard(
                child: AbsorbPointer(
                  absorbing: busy,
                  child: Form(
                    key: form,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (widget.lecture case final lecture?)
                          Text(
                            '${lecture.section.subject.label} · الشعبة ${lecture.section.number}',
                          )
                        else
                          LabeledField(
                            label: 'الشعبة',
                            field: DropdownButtonFormField<int>(
                              key: const Key('lecture-section'),
                              isExpanded: true,
                              isDense: false,
                              itemHeight: null,
                              items: [
                                for (final s
                                    in widget.provider.schedule!.sections)
                                  DropdownMenuItem(
                                    value: s.id,
                                    child: Text(
                                      '${s.subject.label} · الشعبة ${s.number}\n${s.instructor.label}\n${s.semester} · \u2066${s.academicYear}\u2069',
                                    ),
                                  ),
                              ],
                              onChanged: (id) => section = id,
                              validator: (id) =>
                                  id == null ? 'اختر الشعبة' : null,
                            ),
                          ),
                        const SizedBox(height: 16),
                        _input(
                          'date',
                          'تاريخ المحاضرة',
                          date,
                          LectureInput.dateError,
                        ),
                        const SizedBox(height: 16),
                        _input(
                          'start',
                          'وقت البداية',
                          start,
                          LectureInput.timeError,
                        ),
                        const SizedBox(height: 16),
                        _input(
                          'end',
                          'وقت النهاية',
                          end,
                          (value) =>
                              LectureInput.timeError(value, start: start.text),
                        ),
                        const SizedBox(height: 16),
                        LabeledField(
                          label: 'موضوع المحاضرة (اختياري)',
                          field: TextFormField(
                            key: const Key('lecture-topic'),
                            controller: topic,
                          ),
                        ),
                        if (error != null)
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              error!,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ),
                        const SizedBox(height: 20),
                        FilledButton.icon(
                          key: const Key('save-lecture'),
                          onPressed: busy ? null : _save,
                          icon: const Icon(Icons.save_outlined),
                          label: Text(busy ? 'جارٍ الحفظ…' : 'حفظ المحاضرة'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
