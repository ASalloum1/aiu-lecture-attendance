import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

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
