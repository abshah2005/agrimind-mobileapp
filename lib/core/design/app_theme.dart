import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_metrics.dart';
import 'app_motion.dart';
import 'app_typography.dart';

/// Builds Material 3 ThemeData from the design tokens, light and dark, so stock widgets
/// (TextField, NavigationBar, SegmentedButton, sheets) already match the design and the
/// token extensions are available through `context.colors` etc.
abstract final class AppTheme {
  static final ThemeData light = _build(Brightness.light, AppColors.light, AppElevation.light);
  static final ThemeData dark = _build(Brightness.dark, AppColors.dark, AppElevation.dark);

  static ThemeData _build(Brightness brightness, AppColors c, AppElevation elevation) {
    const shape = AppShape.standard;
    const space = AppSpacing.standard;
    final type = AppTypography.build(c.textPrimary, c.textSecondary);
    final controlRadius = BorderRadius.circular(shape.radiusMd);

    final scheme = ColorScheme(
      brightness: brightness,
      primary: c.brandSolid,
      onPrimary: c.textInverse,
      primaryContainer: c.brandSubtle,
      onPrimaryContainer: c.brandText,
      secondary: c.textSecondary,
      onSecondary: c.surface,
      error: c.danger.fg,
      onError: c.onDanger,
      errorContainer: c.danger.bg,
      onErrorContainer: c.danger.fg,
      surface: c.surface,
      onSurface: c.textPrimary,
      onSurfaceVariant: c.textSecondary,
      surfaceContainerLowest: c.surface,
      surfaceContainerLow: c.canvas,
      surfaceContainer: c.subtle,
      surfaceContainerHigh: c.subtle,
      surfaceContainerHighest: c.muted,
      outline: c.borderStrong,
      outlineVariant: c.borderDefault,
      shadow: Colors.black,
      scrim: c.overlay,
      inverseSurface: c.textPrimary,
      onInverseSurface: c.surface,
      inversePrimary: c.brandText,
    );

    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(borderRadius: controlRadius, borderSide: BorderSide(color: color, width: width));

    final buttonShape = WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: controlRadius));
    final buttonSize = WidgetStatePropertyAll(Size(shape.minTapTarget, shape.controlHeight));
    final buttonPadding = WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: space.s4));

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.canvas,
      canvasColor: c.canvas,
      dividerColor: c.borderSubtle,
      splashFactory: InkSparkle.splashFactory,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      textTheme: TextTheme(
        headlineSmall: type.display,
        titleLarge: type.pageTitle,
        titleMedium: type.sectionTitle,
        titleSmall: type.cardTitle,
        bodyLarge: type.body,
        bodyMedium: type.body,
        bodySmall: type.bodySm,
        labelLarge: type.buttonSm,
        labelMedium: type.label,
        labelSmall: type.caption,
      ),
      iconTheme: IconThemeData(color: c.textPrimary, size: shape.iconMd),
      dividerTheme: DividerThemeData(color: c.borderSubtle, thickness: 1, space: 1),
      appBarTheme: AppBarTheme(
        backgroundColor: c.canvas,
        foregroundColor: c.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: type.pageTitle,
        systemOverlayStyle: brightness == Brightness.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(shape.radiusLg),
          side: BorderSide(color: c.borderDefault),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          shape: buttonShape,
          minimumSize: buttonSize,
          padding: buttonPadding,
          elevation: const WidgetStatePropertyAll(0),
          textStyle: WidgetStatePropertyAll(type.button),
          backgroundColor: WidgetStateProperty.resolveWith((s) {
            if (s.contains(WidgetState.disabled)) return c.muted;
            if (s.contains(WidgetState.pressed)) return c.brandSolidActive;
            if (s.contains(WidgetState.hovered)) return c.brandSolidHover;
            return c.brandSolid;
          }),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled) ? c.textDisabled : c.textInverse,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          shape: buttonShape,
          minimumSize: buttonSize,
          padding: buttonPadding,
          textStyle: WidgetStatePropertyAll(type.button),
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.pressed) ? c.subtle : c.surface,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled) ? c.textDisabled : c.textPrimary,
          ),
          side: WidgetStatePropertyAll(BorderSide(color: c.borderStrong)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          shape: buttonShape,
          minimumSize: buttonSize,
          padding: buttonPadding,
          textStyle: WidgetStatePropertyAll(type.buttonSm),
          foregroundColor: WidgetStatePropertyAll(c.brandText),
          overlayColor: WidgetStatePropertyAll(c.subtle),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          minimumSize: WidgetStatePropertyAll(Size.square(shape.minTapTarget)),
          foregroundColor: WidgetStatePropertyAll(c.textPrimary),
          overlayColor: WidgetStatePropertyAll(c.subtle),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surface,
        isDense: false,
        constraints: BoxConstraints(minHeight: shape.controlHeight),
        contentPadding: EdgeInsets.symmetric(horizontal: space.s4 - 2, vertical: space.s3 + 2),
        hintStyle: type.body.copyWith(color: c.textTertiary),
        labelStyle: type.label,
        floatingLabelBehavior: FloatingLabelBehavior.never,
        prefixIconColor: c.textTertiary,
        suffixIconColor: c.textTertiary,
        errorStyle: type.bodySm.copyWith(color: c.danger.fg),
        border: border(c.borderStrong),
        enabledBorder: border(c.borderStrong),
        disabledBorder: border(c.borderDefault),
        focusedBorder: border(c.brandSolid, 2),
        errorBorder: border(c.danger.fg),
        focusedErrorBorder: border(c.danger.fg, 2),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: c.brandSolid,
        selectionColor: c.focusRing,
        selectionHandleColor: c.brandSolid,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: shape.navBarHeight,
        indicatorColor: c.subtle,
        indicatorShape: RoundedRectangleBorder(borderRadius: controlRadius),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            size: shape.iconLg,
            color: s.contains(WidgetState.selected) ? c.textPrimary : c.textTertiary,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? type.navLabel.copyWith(color: c.textPrimary, fontWeight: FontWeight.w600)
              : type.navLabel.copyWith(color: c.textTertiary),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: buttonShape,
          minimumSize: WidgetStatePropertyAll(Size(shape.minTapTarget, shape.controlHeightSm)),
          textStyle: WidgetStatePropertyAll(type.buttonSm),
          side: WidgetStatePropertyAll(BorderSide(color: c.borderDefault)),
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? c.surface : c.subtle,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? c.textPrimary : c.textSecondary,
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.textInverse : c.surface,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.brandSolid : c.muted,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: c.overlay,
        elevation: 0,
        showDragHandle: true,
        dragHandleColor: c.borderStrong,
        dragHandleSize: const Size(36, 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(shape.radiusXl)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        barrierColor: c.overlay,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(shape.radiusXl)),
        titleTextStyle: type.sectionTitle,
        contentTextStyle: type.body.copyWith(color: c.textSecondary),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.textPrimary,
        contentTextStyle: type.body.copyWith(color: c.surface),
        actionTextColor: c.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(shape.radiusMd)),
        elevation: 0,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.brandSolid,
        linearTrackColor: c.subtle,
        circularTrackColor: Colors.transparent,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: c.textSecondary,
        textColor: c.textPrimary,
        titleTextStyle: type.bodyStrong,
        subtitleTextStyle: type.bodySm,
        minTileHeight: 64,
        contentPadding: EdgeInsets.symmetric(horizontal: space.s4),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilder()},
      ),
      extensions: [c, space, shape, elevation, type],
    );
  }

  /// Exposed for MaterialApp's theme cross-fade.
  static const AppMotion motion = AppMotion.standardSet;
}
