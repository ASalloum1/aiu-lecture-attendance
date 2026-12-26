import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/date_helpers.dart';

class SearchField extends StatelessWidget {
  const SearchField({
    super.key,
    required this.fieldKey,
    required this.label,
    required this.controller,
    required this.onChanged,
  });
  final Key fieldKey;
  final String label;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Expanded(
        child: LabeledField(
          label: label,
          field: TextField(
            key: fieldKey,
            controller: controller,
            onChanged: onChanged,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
        ),
      ),
      if (controller.text.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: IconButton(
            tooltip: 'مسح البحث',
            onPressed: () {
              controller.clear();
              onChanged('');
            },
            icon: const Icon(Icons.clear_rounded),
          ),
        ),
    ],
  );
}

/// Labelled drop-down filter whose first choice means "all".
class OptionField extends StatelessWidget {
  const OptionField({
    super.key,
    required this.name,
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
  });
  final String name, label;
  final Map<int, String> options;
  final int? value;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) => LabeledField(
    label: label,
    field: DropdownButtonFormField<int?>(
      // A new key rebuilds the field when the value is changed from outside.
      key: ValueKey('$name-$value'),
      initialValue: options.containsKey(value) ? value : null,
      isExpanded: true,
      itemHeight: null,
      items: [
        const DropdownMenuItem<int?>(value: null, child: Text('الكل')),
        for (final option in options.entries)
          DropdownMenuItem<int?>(value: option.key, child: Text(option.value)),
      ],
      onChanged: onChanged,
    ),
  );
}

/// "From" and "to" date buttons. The end can never be before the start.
class PeriodFilter extends StatelessWidget {
  const PeriodFilter({
    super.key,
    required this.period,
    required this.onChanged,
  });
  final Period period;
  final ValueChanged<Period> onChanged;

  Future<void> _pick(BuildContext context, {required bool start}) async {
    final (:from, :to) = period;
    final picked = await showDatePicker(
      context: context,
      initialDate: (start ? from ?? to : to ?? from) ?? DateTime.now(),
      firstDate: (start ? null : from) ?? firstLectureDate,
      lastDate: (start ? to : null) ?? lastLectureDate,
    );
    if (picked == null) return;
    onChanged(start ? (from: picked, to: to) : (from: from, to: picked));
  }

  Widget _button(BuildContext context, String label, {required bool start}) {
    final date = start ? period.from : period.to;
    return OutlinedButton.icon(
      key: Key(start ? 'period-from' : 'period-to'),
      onPressed: () => _pick(context, start: start),
      // Same rounded corners as the app's other buttons and fields.
      style: OutlinedButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      icon: const Icon(Icons.calendar_today_outlined),
      label: Text(
        date == null ? label : '$label: \u2066${isoDate(date)}\u2069',
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      _button(context, 'من تاريخ', start: true),
      _button(context, 'إلى تاريخ', start: false),
      if (period != allDates)
        TextButton(
          onPressed: () => onChanged(allDates),
          child: const Text('كل التواريخ'),
        ),
    ],
  );
}
