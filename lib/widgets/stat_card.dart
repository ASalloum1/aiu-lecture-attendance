import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// One number with its name, used on the home page and in reports.
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    this.icon,
  });
  final String label, value;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: SoftCard(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 90),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) Icon(icon, color: theme.colorScheme.primary),
              Text(value, style: theme.textTheme.headlineSmall),
              Text(label, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}
