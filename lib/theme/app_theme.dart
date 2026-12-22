import 'package:flutter/material.dart';

import '../config/app_config.dart';

/// «سَكينة» visual identity (docs/adr/0004-visual-identity.md).
///
/// Approved tokens are used as given; the remaining Material 3 roles are
/// derived so that every text/background pair meets WCAG AA
/// (test/visual_identity_test.dart).
class AppTheme {
  static const fontFamily = 'ReadexPro';

  static final light = _build(
    const ColorScheme(
      brightness: Brightness.light,
      primary: Color(0xFF4F46E5),
      onPrimary: Color(0xFFFFFFFF),
      primaryContainer: Color(0xFFEEF0FF),
      onPrimaryContainer: Color(0xFF1E1B4B),
      secondary: Color(0xFF5B5B7A),
      onSecondary: Color(0xFFFFFFFF),
      secondaryContainer: Color(0xFFEEF0FF),
      onSecondaryContainer: Color(0xFF1E1B4B),
      tertiary: Color(0xFF16A34A),
      onTertiary: Color(0xFF052E16),
      tertiaryContainer: Color(0xFFDCFCE7),
      onTertiaryContainer: Color(0xFF14532D),
      error: Color(0xFFDC2626),
      onError: Color(0xFFFFFFFF),
      errorContainer: Color(0xFFFEE2E2),
      onErrorContainer: Color(0xFF7F1D1D),
      surface: Color(0xFFFFFFFF),
      onSurface: Color(0xFF1E1B4B),
      onSurfaceVariant: Color(0xFF5B5B7A),
      surfaceDim: Color(0xFFE6E8F2),
      surfaceBright: Color(0xFFFFFFFF),
      surfaceContainerLowest: Color(0xFFFFFFFF),
      surfaceContainerLow: Color(0xFFFAFAFD),
      surfaceContainer: Color(0xFFF5F6FB),
      surfaceContainerHigh: Color(0xFFF0F1F8),
      surfaceContainerHighest: Color(0xFFEEF0FF),
      outline: Color(0xFF7C7C9C),
      outlineVariant: Color(0xFFD9DBEA),
      shadow: Color(0xFF1E1B4B),
      scrim: Color(0xFF000000),
      inverseSurface: Color(0xFF1E1B4B),
      onInverseSurface: Color(0xFFECECF8),
      inversePrimary: Color(0xFFA5B4FC),
      surfaceTint: Colors.transparent,
    ),
    background: const Color(0xFFF5F6FB),
    inputFill: const Color(0xFFF5F6FB),
    decor: const AppDecor(
      cardRadius: 16,
      cardShadows: [
        BoxShadow(
          color: Color(0x0F1E1B4B),
          offset: Offset(0, 2),
          blurRadius: 4,
        ),
        BoxShadow(
          color: Color(0x141E1B4B),
          offset: Offset(0, 8),
          blurRadius: 24,
        ),
      ],
      headerGradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFE0E3FF), Color(0xFFF5F6FB)],
      ),
    ),
  );

  static final dark = _build(
    const ColorScheme(
      brightness: Brightness.dark,
      primary: Color(0xFFA5B4FC),
      onPrimary: Color(0xFF1E1B4B),
      primaryContainer: Color(0xFF2A2A45),
      onPrimaryContainer: Color(0xFFECECF8),
      secondary: Color(0xFFB4B4CC),
      onSecondary: Color(0xFF1E1B4B),
      secondaryContainer: Color(0xFF2A2A45),
      onSecondaryContainer: Color(0xFFECECF8),
      tertiary: Color(0xFF4ADE80),
      onTertiary: Color(0xFF052E16),
      tertiaryContainer: Color(0xFF14532D),
      onTertiaryContainer: Color(0xFFDCFCE7),
      error: Color(0xFFFCA5A5),
      onError: Color(0xFF7F1D1D),
      errorContainer: Color(0xFF7F1D1D),
      onErrorContainer: Color(0xFFFEE2E2),
      surface: Color(0xFF1C1C2E),
      onSurface: Color(0xFFECECF8),
      onSurfaceVariant: Color(0xFFB4B4CC),
      surfaceDim: Color(0xFF12121F),
      surfaceBright: Color(0xFF2A2A45),
      surfaceContainerLowest: Color(0xFF12121F),
      surfaceContainerLow: Color(0xFF18182A),
      surfaceContainer: Color(0xFF1C1C2E),
      surfaceContainerHigh: Color(0xFF22223A),
      surfaceContainerHighest: Color(0xFF26263D),
      outline: Color(0xFF9494B8),
      outlineVariant: Color(0xFF3A3A55),
      shadow: Color(0xFF000000),
      scrim: Color(0xFF000000),
      inverseSurface: Color(0xFFECECF8),
      onInverseSurface: Color(0xFF1E1B4B),
      inversePrimary: Color(0xFF4F46E5),
      surfaceTint: Colors.transparent,
    ),
    background: const Color(0xFF12121F),
    inputFill: const Color(0xFF26263D),
    decor: const AppDecor(
      cardRadius: 16,
      // Shadows barely show on #12121F, so a lighter edge keeps card depth.
      cardBorder: BorderSide(color: Color(0xFF2E2E48)),
      cardShadows: [
        BoxShadow(
          color: Color(0x4D000000),
          offset: Offset(0, 2),
          blurRadius: 4,
        ),
        BoxShadow(
          color: Color(0x40000000),
          offset: Offset(0, 8),
          blurRadius: 24,
        ),
      ],
      headerGradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF2A2A45), Color(0xFF12121F)],
      ),
    ),
  );

  static ThemeData _build(
    ColorScheme scheme, {
    required Color background,
    required Color inputFill,
    required AppDecor decor,
  }) {
    final light = scheme.brightness == Brightness.light;
    final base = ThemeData(
      colorScheme: scheme,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: background,
    );
    final text = base.textTheme;
    final field = BorderRadius.circular(12);
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: field,
      borderSide: BorderSide(color: color, width: width),
    );
    // The label keeps a readable colour on the tinted fill; errors are shown
    // by the red border and the text under the field.
    final label = WidgetStateTextStyle.resolveWith(
      (states) => TextStyle(
        color: states.contains(WidgetState.focused)
            ? scheme.primary
            : scheme.onSurfaceVariant,
      ),
    );
    return base.copyWith(
      extensions: [decor],
      textTheme: text.copyWith(
        headlineSmall: text.headlineSmall!.copyWith(
          fontWeight: FontWeight.w600,
        ),
        titleLarge: text.titleLarge!.copyWith(fontWeight: FontWeight.w600),
        titleMedium: text.titleMedium!.copyWith(fontWeight: FontWeight.w500),
        labelLarge: text.labelLarge!.copyWith(fontWeight: FontWeight.w600),
      ),
      appBarTheme: AppBarTheme(
        centerTitle: true,
        backgroundColor: light ? scheme.primary : scheme.surface,
        foregroundColor: light ? scheme.onPrimary : scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        titleTextStyle: text.titleLarge!.copyWith(
          fontWeight: FontWeight.w600,
          color: light ? scheme.onPrimary : scheme.onSurface,
        ),
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
      ),
      listTileTheme: ListTileThemeData(
        selectedColor: scheme.primary,
        selectedTileColor: scheme.secondaryContainer,
        iconColor: scheme.onSurfaceVariant,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        minTileHeight: 48,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFill,
        labelStyle: label,
        floatingLabelStyle: label,
        prefixIconColor: scheme.onSurfaceVariant,
        errorStyle: TextStyle(color: scheme.error),
        border: border(scheme.outline, 1),
        enabledBorder: border(scheme.outline, 1),
        focusedBorder: border(scheme.primary, 2),
        errorBorder: border(scheme.error, 1),
        focusedErrorBorder: border(scheme.error, 2),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 52),
          shape: RoundedRectangleBorder(borderRadius: field),
          textStyle: text.labelLarge!.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant),
    );
  }
}

/// Soft-UI surfaces that ThemeData has no slot for: layered card shadows, the
/// dark-mode card edge and the indigo-tinted login header gradient.
@immutable
class AppDecor extends ThemeExtension<AppDecor> {
  const AppDecor({
    required this.cardShadows,
    required this.cardRadius,
    required this.headerGradient,
    this.cardBorder = BorderSide.none,
  });

  final List<BoxShadow> cardShadows;
  final double cardRadius;
  final BorderSide cardBorder;
  final LinearGradient headerGradient;

  static AppDecor of(BuildContext context) =>
      Theme.of(context).extension<AppDecor>()!;

  @override
  AppDecor copyWith({
    List<BoxShadow>? cardShadows,
    double? cardRadius,
    LinearGradient? headerGradient,
    BorderSide? cardBorder,
  }) => AppDecor(
    cardShadows: cardShadows ?? this.cardShadows,
    cardRadius: cardRadius ?? this.cardRadius,
    headerGradient: headerGradient ?? this.headerGradient,
    cardBorder: cardBorder ?? this.cardBorder,
  );

  @override
  AppDecor lerp(AppDecor? other, double t) => other == null
      ? this
      : AppDecor(
          cardShadows: BoxShadow.lerpList(cardShadows, other.cardShadows, t)!,
          cardRadius: cardRadius + (other.cardRadius - cardRadius) * t,
          headerGradient: LinearGradient.lerp(
            headerGradient,
            other.headerGradient,
            t,
          )!,
          cardBorder: BorderSide.lerp(cardBorder, other.cardBorder, t),
        );
}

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
      maxScaleFactor: AppConfig.maxHeadingScale,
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
