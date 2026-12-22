import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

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
