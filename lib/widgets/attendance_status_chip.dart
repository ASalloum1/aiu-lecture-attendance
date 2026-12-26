import 'package:flutter/material.dart';

import '../models/attendance.dart';

/// Four buttons to choose one student's state. They are disabled when
/// [onChanged] is null.
class AttendanceStatusPicker extends StatelessWidget {
  const AttendanceStatusPicker({
    super.key,
    required this.studentId,
    required this.value,
    required this.onChanged,
  });
  final int studentId;
  final AttendanceStatus? value;
  final ValueChanged<AttendanceStatus>? onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final onChanged = this.onChanged;
    // No check mark, so the four buttons fit on one line of a phone. The
    // chosen one is filled with the app's main colour instead. Very large
    // text still wraps rather than being cut off.
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: [
        for (final status in AttendanceStatus.values)
          ChoiceChip(
            key: Key('status-$studentId-${status.name}'),
            label: Text(
              status.label,
              style: TextStyle(
                color: value == status ? scheme.onPrimary : scheme.onSurface,
              ),
            ),
            showCheckmark: false,
            selectedColor: scheme.primary,
            selected: value == status,
            onSelected: onChanged == null ? null : (_) => onChanged(status),
          ),
      ],
    );
  }
}

/// Shows a saved state; absences stand out in the error colour.
class AttendanceStatusChip extends StatelessWidget {
  const AttendanceStatusChip({super.key, required this.status});
  final AttendanceStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final absent = status == AttendanceStatus.absent;
    return Chip(
      label: Text(
        status.label,
        style: TextStyle(
          color: absent ? scheme.onErrorContainer : scheme.onSurface,
        ),
      ),
      backgroundColor: absent ? scheme.errorContainer : null,
    );
  }
}
