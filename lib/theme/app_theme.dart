import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'page_turn_transition.dart';
import 'paper_palette.dart';

export 'paper_palette.dart';

/// Central theme: palette, type and component styling.
///
/// Playfair Display sets headlines, Crimson Pro sets everything you read, and
/// Special Elite (a typewriter face) is kept for stamps.
abstract final class AppTheme {
  static final ThemeData light = _build(PaperPalette.light, Brightness.light);
  static final ThemeData aged = _build(PaperPalette.aged, Brightness.dark);

  static const double cornerRadius = 4;

  /// Special Elite sits high on its line; this centres it beside icons.
  static const stampInset = EdgeInsets.only(top: 3);

  /// Rubber-stamp lettering.
  static TextStyle stamp(Color color, {double size = 13}) =>
      GoogleFonts.specialElite(
        color: color,
        fontSize: size,
        height: 1.2,
        letterSpacing: 0.6,
      );

  /// Two shadows: a tight contact shadow and a soft one, like card on a desk.
  static List<BoxShadow> cardShadow(PaperPalette p) => [
    BoxShadow(color: p.shadow, blurRadius: 1.5, offset: const Offset(0, 1)),
    BoxShadow(
      color: p.shadow.withValues(alpha: p.shadow.a * 0.6),
      blurRadius: 9,
      offset: const Offset(0, 4),
    ),
  ];

  /// The standard paper cut-out. [shape] swaps in a deckled outline, [flat]
  /// lays it flush with the page.
  static ShapeDecoration cardDecoration(
    PaperPalette p, {
    ShapeBorder? shape,
    bool flat = false,
  }) => ShapeDecoration(
    color: flat ? Color.lerp(p.raised, p.paper, 0.75) : p.raised,
    shadows: flat ? null : cardShadow(p),
    shape:
        shape ??
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cornerRadius),
          side: BorderSide(color: p.rule, width: 0.8),
        ),
  );

  static TextTheme _type(PaperPalette p) {
    TextStyle head(double size, {FontWeight weight = FontWeight.w700}) =>
        GoogleFonts.playfairDisplay(
          fontSize: size,
          height: 1.2,
          letterSpacing: size > 24 ? -0.4 : 0,
          fontWeight: weight,
          color: p.ink,
        );
    TextStyle body(double size, {Color? color, FontWeight? weight}) =>
        GoogleFonts.crimsonPro(
          fontSize: size,
          height: 1.48,
          fontWeight: weight ?? FontWeight.w400,
          color: color ?? p.ink,
        );
    // Crimson Pro runs small, so body sizes sit above the Material defaults.
    return TextTheme(
      displayLarge: head(46, weight: FontWeight.w900),
      displayMedium: head(40, weight: FontWeight.w900),
      displaySmall: head(33, weight: FontWeight.w900),
      headlineLarge: head(31),
      headlineMedium: head(27),
      headlineSmall: head(22.5),
      titleLarge: head(20.5),
      titleMedium: head(17.5),
      titleSmall: head(16),
      bodyLarge: body(19),
      bodyMedium: body(17),
      bodySmall: body(15, color: p.inkFaint),
      labelLarge: body(17, weight: FontWeight.w600),
      labelMedium: body(15, weight: FontWeight.w600),
      labelSmall: body(14, color: p.inkFaint, weight: FontWeight.w600),
    );
  }

  static ThemeData _build(PaperPalette p, Brightness brightness) {
    final type = _type(p);
    final scheme = ColorScheme(
      brightness: brightness,
      primary: p.sepia,
      onPrimary: p.raised,
      primaryContainer: p.sunken,
      onPrimaryContainer: p.ink,
      secondary: p.stampBlue,
      onSecondary: p.raised,
      secondaryContainer: p.sunken,
      onSecondaryContainer: p.ink,
      error: p.stampRed,
      onError: p.raised,
      surface: p.paper,
      onSurface: p.ink,
      onSurfaceVariant: p.inkSoft,
      surfaceContainerLowest: p.raised,
      surfaceContainerLow: p.raised,
      surfaceContainer: p.raised,
      surfaceContainerHigh: p.raised,
      surfaceContainerHighest: p.sunken,
      surfaceTint: Colors.transparent,
      outline: p.rule,
      outlineVariant: p.rule,
      shadow: p.shadow,
      inverseSurface: p.ink,
      onInverseSurface: p.paper,
      inversePrimary: p.rule,
    );
    final corners = BorderRadius.circular(cornerRadius);
    OutlineInputBorder field(Color color, double width) => OutlineInputBorder(
      borderRadius: corners,
      borderSide: BorderSide(color: color, width: width),
    );
    final overlay = brightness == Brightness.light
        ? SystemUiOverlayStyle.dark
        : SystemUiOverlayStyle.light;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      extensions: [p],
      textTheme: type,
      scaffoldBackgroundColor: p.paper,
      canvasColor: p.paper,
      splashFactory: InkRipple.splashFactory,
      splashColor: p.sepia.withValues(alpha: 0.10),
      highlightColor: p.sepia.withValues(alpha: 0.06),
      dividerColor: p.rule,
      dividerTheme: DividerThemeData(color: p.rule, thickness: 0.8, space: 1),
      iconTheme: IconThemeData(color: p.inkSoft, size: 21),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {TargetPlatform.android: PageTurnTransitionsBuilder()},
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: p.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: type.titleLarge,
        systemOverlayStyle: overlay.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: p.sunken,
        ),
      ),
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (_) => const Icon(LucideIcons.arrowLeft),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.raised,
        border: field(p.rule, 1),
        enabledBorder: field(p.rule, 1),
        focusedBorder: field(p.sepia, 1.6),
        errorBorder: field(p.stampRed, 1),
        focusedErrorBorder: field(p.stampRed, 1.6),
        labelStyle: type.bodyMedium!.copyWith(color: p.inkFaint),
        floatingLabelStyle: type.labelLarge!.copyWith(color: p.sepia),
        hintStyle: type.bodyMedium!.copyWith(color: p.inkFaint),
        helperStyle: type.bodySmall,
        errorStyle: type.bodySmall!.copyWith(color: p.stampRed),
        errorMaxLines: 3,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: p.sepia,
        selectionColor: p.sepia.withValues(alpha: 0.25),
        selectionHandleColor: p.sepia,
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.sepia,
          textStyle: type.labelLarge,
          shape: RoundedRectangleBorder(borderRadius: corners),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: p.ink,
        unselectedLabelColor: p.inkFaint,
        labelStyle: type.labelLarge,
        unselectedLabelStyle: type.labelLarge,
        indicatorColor: p.stampRed,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: p.rule,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.raised,
        surfaceTintColor: Colors.transparent,
        textStyle: type.bodyMedium,
        shape: RoundedRectangleBorder(
          borderRadius: corners,
          side: BorderSide(color: p.rule),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.raised,
        titleTextStyle: type.titleLarge,
        contentTextStyle: type.bodyMedium,
        shape: RoundedRectangleBorder(
          borderRadius: corners,
          side: BorderSide(color: p.rule),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.ink,
        contentTextStyle: type.bodyMedium!.copyWith(color: p.paper),
        actionTextColor: brightness == Brightness.light
            ? const Color(0xFFE0B98C)
            : PaperPalette.light.sepia,
        shape: RoundedRectangleBorder(borderRadius: corners),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: p.sepia),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.sepia : p.raised,
        ),
        checkColor: WidgetStatePropertyAll(p.raised),
        side: BorderSide(color: p.inkFaint, width: 1.3),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: p.inkSoft,
        titleTextStyle: type.bodyLarge,
        subtitleTextStyle: type.bodySmall,
      ),
    );
  }
}
