import 'package:flutter/material.dart';
import 'package:pos_andro/core/theme/app_colors.dart';
import 'package:pos_andro/core/theme/app_radius.dart';
import 'package:pos_andro/core/theme/app_spacing.dart';
import 'package:pos_andro/core/theme/app_typography.dart';

enum AppSnackbarType { success, warning, error, information }

/// Non-overlapping semantic feedback snackbar helper.
abstract final class AppSnackbar {
  static void show(
    BuildContext context, {
    required String message,
    AppSnackbarType type = AppSnackbarType.information,
    Duration duration = const Duration(seconds: 3),
  }) {
    final (Color bgColor, Color fgColor, IconData icon) = switch (type) {
      AppSnackbarType.success => (
        AppColors.success,
        AppColors.onPrimary,
        Icons.check_circle_outline_rounded,
      ),
      AppSnackbarType.warning => (
        AppColors.warning,
        AppColors.onPrimary,
        Icons.warning_amber_rounded,
      ),
      AppSnackbarType.error => (
        AppColors.error,
        AppColors.onPrimary,
        Icons.error_outline_rounded,
      ),
      AppSnackbarType.information => (
        AppColors.textPrimary,
        AppColors.onPrimary,
        Icons.info_outline_rounded,
      ),
    };

    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: duration,
          behavior: SnackBarBehavior.floating,
          backgroundColor: bgColor,
          elevation: 2,
          margin: const EdgeInsets.all(AppSpacing.s16),
          shape: const RoundedRectangleBorder(
            borderRadius: AppRadius.secondaryButtonRadius,
          ),
          content: Row(
            children: [
              Icon(icon, color: fgColor, size: 20),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Text(
                  message,
                  style: AppTypography.body.copyWith(
                    color: fgColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }
}
