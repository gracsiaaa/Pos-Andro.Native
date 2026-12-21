import 'package:flutter/material.dart';
import 'package:pos_andro/core/theme/app_colors.dart';
import 'package:pos_andro/core/theme/app_radius.dart';
import 'package:pos_andro/core/theme/app_shadows.dart';
import 'package:pos_andro/core/theme/app_spacing.dart';

/// Lightweight white surface card with optional border, soft shadow, and clipped ripple.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.s16),
    this.borderRadius = AppRadius.productCardRadius,
    this.backgroundColor = AppColors.surface,
    this.showBorder = true,
    this.borderColor = AppColors.border,
    this.showShadow = false,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadius borderRadius;
  final Color backgroundColor;
  final bool showBorder;
  final Color borderColor;
  final bool showShadow;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Widget content = Padding(padding: padding, child: child);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: borderRadius,
        border: showBorder ? Border.all(color: borderColor) : null,
        boxShadow: showShadow ? AppShadows.card : AppShadows.none,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: borderRadius,
        clipBehavior: Clip.antiAlias,
        child: onTap != null
            ? InkWell(onTap: onTap, borderRadius: borderRadius, child: content)
            : content,
      ),
    );
  }
}
