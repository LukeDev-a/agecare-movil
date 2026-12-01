import 'package:flutter/material.dart';

/// Design system de AgeCare: tokens de color, tipografía y tema Material 3.
/// Paleta pensada para transmitir calma (azules/verdes suaves) con
/// acentos claros para los estados del semáforo.
class AppColors {
  AppColors._();

  static const primary = Color(0xFF3B6FD4);
  static const primaryDark = Color(0xFF2B55A8);
  static const secondary = Color(0xFF2B55A8);
  static const background = Color(0xFFF4F6F9);
  static const surface = Colors.white;
  static const sidebar = Color(0xFF141B26);
  static const brandSoft = Color(0xFFE7EEFB);
  static const textPrimary = Color(0xFF1F2733);
  static const textSecondary = Color(0xFF5B6573);
  static const divider = Color(0xFFE4E8EE);

  // Semáforo de bienestar
  static const statusOk = Color(0xFF2E9E5B);
  static const statusWarning = Color(0xFFE8A13A);
  static const statusAttention = Color(0xFFD9534F);

  // Alertas
  static const critical = Color(0xFFC0392B);
}

class AppTheme {
  AppTheme._();

  static ThemeData light({bool desktop = false}) {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        secondary: AppColors.secondary,
        surface: AppColors.surface,
        onSurface: AppColors.textPrimary,
        onPrimary: Colors.white,
        brightness: Brightness.light,
      ),
      scaffoldBackgroundColor: AppColors.background,
      fontFamily: 'Roboto',
    );

    return base.copyWith(
      textTheme: base.textTheme
          .apply(
              bodyColor: AppColors.textPrimary,
              displayColor: AppColors.textPrimary)
          .copyWith(
            bodyMedium: base.textTheme.bodyMedium
                ?.copyWith(fontSize: desktop ? 16 : 14),
            bodyLarge:
                base.textTheme.bodyLarge?.copyWith(fontSize: desktop ? 18 : 16),
            titleMedium: base.textTheme.titleMedium
                ?.copyWith(fontSize: desktop ? 18 : 16),
          ),
      outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primaryDark,
              minimumSize: const Size(48, 48),
              side: const BorderSide(color: AppColors.divider),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)))),
      textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
              foregroundColor: AppColors.primaryDark,
              minimumSize: const Size(48, 48))),
      snackBarTheme:
          const SnackBarThemeData(behavior: SnackBarBehavior.floating),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        toolbarHeight: desktop ? 80 : 72,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'Roboto',
          color: AppColors.textPrimary,
          fontSize: desktop ? 24 : 20,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.divider),
        ),
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          minimumSize: const Size(48, 52),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(
              fontFamily: 'Roboto', fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF7F9FC),
        labelStyle: const TextStyle(color: AppColors.textSecondary),
        helperMaxLines: 3,
        errorMaxLines: 3,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.brandSoft,
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStatePropertyAll(
          const TextStyle(
              fontFamily: 'Roboto', fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: AppColors.primaryDark,
        unselectedLabelColor: AppColors.textSecondary,
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: BoxDecoration(
            color: AppColors.brandSoft,
            borderRadius: BorderRadius.circular(12)),
        dividerColor: AppColors.divider,
      ),
      dividerTheme:
          const DividerThemeData(color: AppColors.divider, thickness: 1),
    );
  }
}

/// Estado del semáforo de bienestar (alineado con la API: WellbeingStatus).
enum WellbeingStatus {
  ok('ok', 'Bien', AppColors.statusOk, Icons.check_circle_rounded),
  warning('warning', 'Regular', AppColors.statusWarning, Icons.error_rounded),
  attention('attention', 'Requiere atención', AppColors.statusAttention,
      Icons.warning_rounded);

  const WellbeingStatus(this.apiValue, this.label, this.color, this.icon);

  final String apiValue;
  final String label;
  final Color color;
  final IconData icon;

  static WellbeingStatus fromApi(String value) =>
      WellbeingStatus.values.firstWhere(
        (s) => s.apiValue == value,
        orElse: () => WellbeingStatus.ok,
      );
}
