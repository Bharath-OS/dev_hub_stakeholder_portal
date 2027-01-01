import 'package:dev_hub_stakeholder_portal/core/constants/app_colors.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_radii.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_text_styles.dart';
import 'package:material_ui/material_ui.dart';

class AppTheme {
  static final appTheme = () {
    final base = ThemeData.light(useMaterial3: true);
    return base.copyWith(
      textTheme: base.textTheme.apply(fontFamily: AppTextStyles.fontFamily),
      primaryTextTheme: base.primaryTextTheme.apply(
        fontFamily: AppTextStyles.fontFamily,
      ),
      scaffoldBackgroundColor: AppColors.surfaceContainerLow,
      colorScheme: ColorScheme.light(
        primary: AppColors.primaryContainer,
        onPrimary: AppColors.white,
        secondary: AppColors.secondary,
        onSecondary: AppColors.onSecondary,
        surface: AppColors.white,
        onSurface: AppColors.onSurface,
        error: AppColors.error,
        onError: AppColors.onError,
        outline: AppColors.outline,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.headingTextColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        iconTheme: IconThemeData(color: AppColors.headingTextColor),
        actionsIconTheme: IconThemeData(color: AppColors.headingTextColor),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primaryContainer,
        foregroundColor: AppColors.white,
        elevation: 3,
        focusElevation: 4,
        hoverElevation: 4,
        highlightElevation: 4,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.strongBorder,
        thickness: 1,
        space: 1,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shadowColor: AppColors.black.withValues(alpha: 0.14),
        position: PopupMenuPosition.under,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          side: const BorderSide(color: AppColors.strongBorder),
        ),
        textStyle: AppTextStyles.body.copyWith(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: AppColors.headingTextColor,
        ),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return AppTextStyles.body.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: AppColors.mutedTextColor.withValues(alpha: 0.55),
            );
          }
          return AppTextStyles.body.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: AppColors.headingTextColor,
          );
        }),
        enableFeedback: true,
        menuPadding: const EdgeInsets.symmetric(vertical: 8),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: AppColors.headingTextColor,
          minimumSize: const Size(48, 48),
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
      ),
    );
  }();
}
