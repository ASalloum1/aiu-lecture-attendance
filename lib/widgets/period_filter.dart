import 'package:flutter/material.dart';

import '../utils/date_helpers.dart';

/// "From" and "to" date buttons. The end can never be before the start.
class PeriodFilter extends StatelessWidget {
  const PeriodFilter({
    super.key,
    required this.from,
    required this.to,
    required this.onChanged,
  });
  final DateTime? from, to;
  final void Function(DateTime? from, DateTime? to) onChanged;

  Future<void> _pick(BuildContext context, {required bool start}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: (start ? from ?? to : to ?? from) ?? DateTime.now(),
      firstDate: (start ? null : from) ?? DateTime(2000),
      lastDate: (start ? to : null) ?? DateTime(2100),
    );
    if (picked == null) return;
    start ? onChanged(picked, to) : onChanged(from, picked);
  }

  Widget _button(BuildContext context, String label, {required bool start}) {
    final date = start ? from : to;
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
      if (from != null || to != null)
        TextButton(
          onPressed: () => onChanged(null, null),
          child: const Text('كل التواريخ'),
        ),
    ],
  );
}
