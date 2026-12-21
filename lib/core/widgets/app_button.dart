import 'package:flutter/material.dart';
import 'package:pos_andro/core/theme/app_colors.dart';
import 'package:pos_andro/core/theme/app_dimensions.dart';
import 'package:pos_andro/core/theme/app_radius.dart';
import 'package:pos_andro/core/theme/app_spacing.dart';
import 'package:pos_andro/core/theme/app_typography.dart';

enum AppButtonVariant { primary, secondary, outline, danger }

/// Reusable action button supporting primary, secondary, outline, and danger styles.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.leadingIcon,
    this.isLoading = false,
    this.isFullWidth = true,
    this.semanticLabel,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final IconData? leadingIcon;
  final bool isLoading;
  final bool isFullWidth;
  final String? semanticLabel;

  bool get _isInteractive => onPressed != null && !isLoading;

  @override
  Widget build(BuildContext context) {
    final BorderRadius borderRadius = variant == AppButtonVariant.primary
        ? AppRadius.primaryButtonRadius
        : AppRadius.secondaryButtonRadius;

    final ButtonStyle style = ButtonStyle(
      minimumSize: WidgetStateProperty.all(
        Size(
          isFullWidth ? double.infinity : 0,
          AppDimensions.primaryButtonMinHeight,
        ),
      ),
      padding: WidgetStateProperty.all(
        const EdgeInsets.symmetric(
          horizontal: AppSpacing.s20,
          vertical: AppSpacing.s12,
        ),
      ),
      elevation: WidgetStateProperty.all(0),
      shape: WidgetStateProperty.all(
        RoundedRectangleBorder(borderRadius: borderRadius),
      ),
      textStyle: WidgetStateProperty.all(AppTypography.button),
      backgroundColor: _resolveBackground(),
      foregroundColor: _resolveForeground(),
      overlayColor: _resolveOverlay(),
      side: _resolveBorder(),
    );

    final Widget labelContent = Row(
      mainAxisSize: isFullWidth ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (leadingIcon != null) ...[
          Icon(leadingIcon, size: AppDimensions.iconMedium),
          const SizedBox(width: AppSpacing.s8),
        ],
        Flexible(
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );

    // Keep identical intrinsic bounds while loading to prevent layout shift.
    final Widget child = Stack(
      alignment: Alignment.center,
      children: [
        Opacity(
          opacity: isLoading ? 0 : 1,
          child: ExcludeSemantics(excluding: isLoading, child: labelContent),
        ),
        if (isLoading)
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              valueColor: AlwaysStoppedAnimation<Color>(_loadingColor),
            ),
          ),
      ],
    );

    return Semantics(
      button: true,
      enabled: _isInteractive,
      label: semanticLabel ?? label,
      child: ElevatedButton(
        onPressed: _isInteractive ? onPressed : null,
        style: style,
        child: child,
      ),
    );
  }

  Color get _loadingColor => switch (variant) {
    AppButtonVariant.primary || AppButtonVariant.danger => AppColors.onPrimary,
    AppButtonVariant.secondary => AppColors.primary,
    AppButtonVariant.outline => AppColors.textPrimary,
  };

  WidgetStateProperty<Color?> _resolveBackground() {
    return WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.disabled)) {
        if (isLoading) {
          return switch (variant) {
            AppButtonVariant.primary => AppColors.primary,
            AppButtonVariant.secondary => AppColors.secondarySurface,
            AppButtonVariant.outline => AppColors.surface,
            AppButtonVariant.danger => AppColors.error,
          };
        }
        return variant == AppButtonVariant.outline
            ? AppColors.surface
            : AppColors.disabledBackground;
      }
      if (states.contains(WidgetState.pressed)) {
        return switch (variant) {
          AppButtonVariant.primary => AppColors.primaryDark,
          AppButtonVariant.secondary => AppColors.secondaryPressed,
          AppButtonVariant.outline => AppColors.inputBackground,
          AppButtonVariant.danger => AppColors.dangerDark,
        };
      }
      return switch (variant) {
        AppButtonVariant.primary => AppColors.primary,
        AppButtonVariant.secondary => AppColors.secondarySurface,
        AppButtonVariant.outline => AppColors.surface,
        AppButtonVariant.danger => AppColors.error,
      };
    });
  }

  WidgetStateProperty<Color?> _resolveForeground() {
    return WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.disabled) && !isLoading) {
        return AppColors.disabledForeground;
      }
      return switch (variant) {
        AppButtonVariant.primary ||
        AppButtonVariant.danger => AppColors.onPrimary,
        AppButtonVariant.secondary => AppColors.primary,
        AppButtonVariant.outline => AppColors.textPrimary,
      };
    });
  }

  WidgetStateProperty<Color?> _resolveOverlay() {
    return WidgetStateProperty.all(switch (variant) {
      AppButtonVariant.primary => AppColors.primaryDark.withValues(alpha: 0.16),
      AppButtonVariant.secondary => AppColors.primary.withValues(alpha: 0.08),
      AppButtonVariant.outline => AppColors.primary.withValues(alpha: 0.06),
      AppButtonVariant.danger => AppColors.dangerDark.withValues(alpha: 0.16),
    });
  }

  WidgetStateProperty<BorderSide?>? _resolveBorder() {
    if (variant != AppButtonVariant.outline) {
      return WidgetStateProperty.all(BorderSide.none);
    }
    return WidgetStateProperty.resolveWith((states) {
      return const BorderSide(color: AppColors.border);
    });
  }
}
