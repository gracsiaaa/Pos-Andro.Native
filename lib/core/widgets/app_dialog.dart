import 'package:flutter/material.dart';
import 'package:pos_andro/core/theme/app_colors.dart';
import 'package:pos_andro/core/theme/app_dimensions.dart';
import 'package:pos_andro/core/theme/app_radius.dart';
import 'package:pos_andro/core/theme/app_spacing.dart';
import 'package:pos_andro/core/theme/app_typography.dart';
import 'package:pos_andro/core/widgets/app_button.dart';

/// Reusable confirmation dialog supporting standard and destructive actions.
class AppDialog extends StatelessWidget {
  const AppDialog({
    super.key,
    required this.title,
    required this.description,
    this.icon,
    this.cancelLabel = 'Batal',
    this.confirmLabel = 'Konfirmasi',
    this.isDestructive = false,
    this.onCancel,
    this.onConfirm,
  });

  final String title;
  final String description;
  final IconData? icon;
  final String cancelLabel;
  final String confirmLabel;
  final bool isDestructive;
  final VoidCallback? onCancel;
  final VoidCallback? onConfirm;

  static Future<bool?> show(
    BuildContext context, {
    required String title,
    required String description,
    IconData? icon,
    String cancelLabel = 'Batal',
    String confirmLabel = 'Konfirmasi',
    bool isDestructive = false,
    bool barrierDismissible = true,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: barrierDismissible,
      builder: (dialogContext) => AppDialog(
        title: title,
        description: description,
        icon: icon,
        cancelLabel: cancelLabel,
        confirmLabel: confirmLabel,
        isDestructive: isDestructive,
        onCancel: () => Navigator.of(dialogContext).pop(false),
        onConfirm: () => Navigator.of(dialogContext).pop(true),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Color iconBg = isDestructive
        ? AppColors.errorSoft
        : AppColors.secondarySurface;
    final Color iconFg = isDestructive ? AppColors.error : AppColors.primary;

    return Dialog(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s20,
        vertical: AppSpacing.s24,
      ),
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.dialogRadius),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.s24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (icon != null) ...[
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    width: AppDimensions.iconContainerMedium,
                    height: AppDimensions.iconContainerMedium,
                    decoration: BoxDecoration(
                      color: iconBg,
                      borderRadius: BorderRadius.circular(
                        AppRadius.iconContainer,
                      ),
                    ),
                    child: Icon(
                      icon,
                      color: iconFg,
                      size: AppDimensions.iconLarge,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.s16),
              ],
              Text(title, style: AppTypography.sectionTitle),
              const SizedBox(height: AppSpacing.s8),
              Text(description, style: AppTypography.bodySecondary),
              const SizedBox(height: AppSpacing.s24),
              LayoutBuilder(
                builder: (context, constraints) {
                  final useVertical = constraints.maxWidth < 260;
                  if (useVertical) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppButton(
                          label: confirmLabel,
                          variant: isDestructive
                              ? AppButtonVariant.danger
                              : AppButtonVariant.primary,
                          onPressed:
                              onConfirm ??
                              () => Navigator.of(context).pop(true),
                        ),
                        const SizedBox(height: AppSpacing.s8),
                        AppButton(
                          label: cancelLabel,
                          variant: AppButtonVariant.outline,
                          onPressed:
                              onCancel ??
                              () => Navigator.of(context).pop(false),
                        ),
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(
                        child: AppButton(
                          label: cancelLabel,
                          variant: AppButtonVariant.outline,
                          onPressed:
                              onCancel ??
                              () => Navigator.of(context).pop(false),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s12),
                      Expanded(
                        child: AppButton(
                          label: confirmLabel,
                          variant: isDestructive
                              ? AppButtonVariant.danger
                              : AppButtonVariant.primary,
                          onPressed:
                              onConfirm ??
                              () => Navigator.of(context).pop(true),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
