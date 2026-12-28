import 'package:material_ui/material_ui.dart';

/// Brand seed taken from the launcher icon gradient (orange -> coral).
const brandSeed = Color(0xFFF0643C);

/// App theme: Material 3 with expressive shapes, emphasized type and
/// tall, rounded touch targets (>= 48 dp everywhere).
ThemeData buildTheme(Brightness brightness) {
  final scheme = ColorScheme.fromSeed(
    seedColor: brandSeed,
    brightness: brightness,
    dynamicSchemeVariant: DynamicSchemeVariant.vibrant,
  );
  final base = ThemeData(colorScheme: scheme, useMaterial3: true);
  final t = base.textTheme;
  TextStyle? em(TextStyle? s, FontWeight w, [double ls = 0]) =>
      s?.copyWith(fontWeight: w, letterSpacing: ls);
  const stadium = StadiumBorder();
  const btnSize = Size(64, 56);
  final btnText = t.titleMedium?.copyWith(fontWeight: FontWeight.w600);
  return base.copyWith(
    scaffoldBackgroundColor: scheme.surface,
    textTheme: t.copyWith(
      displayMedium: em(t.displayMedium, FontWeight.w800, -1),
      headlineMedium: em(t.headlineMedium, FontWeight.w800, -0.5),
      headlineSmall: em(t.headlineSmall, FontWeight.w700, -0.25),
      titleLarge: em(t.titleLarge, FontWeight.w700),
      titleMedium: em(t.titleMedium, FontWeight.w600),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      scrolledUnderElevation: 2,
      titleTextStyle: em(
        t.titleLarge,
        FontWeight.w800,
        -0.25,
      )?.copyWith(color: scheme.onSurface),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      clipBehavior: Clip.antiAlias,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: btnSize,
        shape: stadium,
        textStyle: btnText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: btnSize,
        shape: stadium,
        textStyle: btnText,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
    chipTheme: base.chipTheme.copyWith(
      shape: stadium,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    ),
    listTileTheme: ListTileThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      minVerticalPadding: 12,
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 76,
      backgroundColor: scheme.surfaceContainer,
      indicatorColor: scheme.primaryContainer,
      indicatorShape: const StadiumBorder(),
      labelTextStyle: WidgetStatePropertyAll(
        t.labelMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      linearMinHeight: 8,
      borderRadius: BorderRadius.circular(8),
      linearTrackColor: scheme.surfaceContainerHighest,
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
      },
    ),
  );
}
