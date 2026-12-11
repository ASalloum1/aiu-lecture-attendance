import 'package:flutter/material.dart';

/// Page heading. Headings are already large, so they grow less than body
/// text (at most 1.15×) and stay within a phone's width at the 1.5× app cap.
class PageHeading extends StatelessWidget {
  const PageHeading(this.text, {super.key, this.textAlign});
  final String text;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.15,
      child: Text(
        text,
        textAlign: textAlign,
        style: Theme.of(context).textTheme.headlineSmall,
      ),
    ),
  );
}

/// A persistent label above [field]. The label wraps instead of truncating,
/// and is merged into the field's semantics node so it is announced there.
class LabeledField extends StatelessWidget {
  const LabeledField({super.key, required this.label, required this.field});
  final String label;
  final Widget field;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 4, bottom: 8),
            child: Text(
              label,
              style: theme.textTheme.titleSmall!.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
          field,
        ],
      ),
    );
  }
}
