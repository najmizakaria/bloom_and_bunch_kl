import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import 'admin_navigation_scope.dart';

/// The app's brand colours, scoped to the administration workspace.
class AdminTheme {
  static const primary = AppColors.primary;
  static const primaryDark = AppColors.primaryDark;
  static const background = AppColors.softBlushStart;
  static const border = Color(0xFFE8DDD7);
  static const panel = Color(0xFFF4EDE9);
  static const ink = AppColors.textDark;
  static const muted = AppColors.textMuted;
  static const success = AppColors.success;
  static const info = AppColors.warning;
  static const warning = AppColors.primaryDark;

  /// Shared inventory widgets keep their florist palette outside this shell.
  static Color sharedColor(BuildContext context, Color original) {
    if (AdminNavigationScope.maybeOf(context) == null) {
      return original;
    }
    return {
          AppColors.primary: primary,
          AppColors.primaryDark: primaryDark,
          AppColors.background: background,
          AppColors.inputFill: background,
          AppColors.inputBorder: border,
        }[original] ??
        original;
  }

  static ThemeData get light {
    final text = ThemeData.light().textTheme.apply(
      fontFamily: 'Nunito',
      bodyColor: ink,
      displayColor: ink,
    );
    const shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(14)),
      side: BorderSide(color: border),
    );
    final button = FilledButton.styleFrom(
      minimumSize: const Size(44, 44),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
      textStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        primary: primary,
        surface: Colors.white,
        onSurface: ink,
        secondaryContainer: AppColors.softBlushEnd,
        surfaceContainerLow: AppColors.softBlushStart,
        outline: border,
        error: const Color(0xFFE74A3B),
      ),
      scaffoldBackgroundColor: background,
      textTheme: text,
      dividerColor: border,
      dividerTheme: const DividerThemeData(color: border),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: ink,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        elevation: 0,
        titleTextStyle: text.titleLarge?.copyWith(fontWeight: FontWeight.w600),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: shape,
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: shape,
      ),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(9)),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(9)),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(9)),
          borderSide: BorderSide(color: primary, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(style: button),
      elevatedButtonTheme: ElevatedButtonThemeData(style: button),
      outlinedButtonTheme: OutlinedButtonThemeData(style: button),
      textButtonTheme: TextButtonThemeData(style: button),
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        iconColor: primary,
      ),
      dataTableTheme: DataTableThemeData(
        headingRowColor: const WidgetStatePropertyAll(panel),
        headingTextStyle: text.labelLarge?.copyWith(
          fontWeight: FontWeight.w800,
        ),
        dataRowMinHeight: 56,
        dataRowMaxHeight: 72,
        dividerThickness: 1,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: primary,
        unselectedLabelColor: muted,
        indicatorColor: primary,
        dividerColor: border,
        labelStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w800),
      ),
      tooltipTheme: const TooltipThemeData(
        waitDuration: Duration(milliseconds: 450),
      ),
    );
  }
}
