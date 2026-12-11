import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// White (surface) card with the theme's layered soft shadows. Forms sit on
/// it so their error text keeps WCAG AA contrast.
class SoftCard extends StatelessWidget {
  const SoftCard({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final decor = AppDecor.of(context);
    final radius = BorderRadius.circular(decor.cardRadius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: decor.cardShadows,
      ),
      child: Material(
        color: Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: decor.cardBorder,
        ),
        child: Padding(padding: const EdgeInsets.all(20), child: child),
      ),
    );
  }
}

/// Material icon inside a rounded primary-tinted container.
class IconChip extends StatelessWidget {
  const IconChip({super.key, required this.icon, this.size = 28});
  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(size * 0.5),
      ),
      child: Padding(
        padding: EdgeInsets.all(size * 0.45),
        child: Icon(icon, size: size, color: scheme.primary),
      ),
    );
  }
}
