import 'package:flutter/material.dart';
import 'package:pos_andro/core/theme/app_colors.dart';
import 'package:pos_andro/core/theme/app_dimensions.dart';
import 'package:pos_andro/core/theme/app_radius.dart';
import 'package:pos_andro/core/theme/app_spacing.dart';
import 'package:pos_andro/core/theme/app_typography.dart';

/// Reusable form input field with external label, #F2F3FF fill, and clear validation.
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.trailingLabel,
    this.hintText,
    this.helperText,
    this.errorText,
    this.prefixIcon,
    this.suffixIcon,
    this.controller,
    this.focusNode,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.validator,
    this.onChanged,
    this.onFieldSubmitted,
    this.readOnly = false,
    this.enabled = true,
    this.obscureText = false,
    this.enablePasswordToggle = false,
    this.maxLines = 1,
  });

  final String label;
  final String? trailingLabel;
  final String? hintText;
  final String? helperText;
  final String? errorText;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;
  final bool readOnly;
  final bool enabled;
  final bool obscureText;
  final bool enablePasswordToggle;
  final int maxLines;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late bool _obscured;

  @override
  void initState() {
    super.initState();
    _obscured = widget.enablePasswordToggle ? true : widget.obscureText;
  }

  @override
  void didUpdateWidget(covariant AppTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enablePasswordToggle &&
        widget.obscureText != oldWidget.obscureText) {
      _obscured = widget.obscureText;
    }
  }

  void _toggleVisibility() {
    setState(() {
      _obscured = !_obscured;
    });
  }

  @override
  Widget build(BuildContext context) {
    final Widget? resolvedSuffix = widget.enablePasswordToggle
        ? IconButton(
            onPressed: widget.enabled ? _toggleVisibility : null,
            tooltip: _obscured
                ? 'Tampilkan kata sandi'
                : 'Sembunyikan kata sandi',
            constraints: const BoxConstraints(
              minWidth: AppDimensions.minTouchTarget,
              minHeight: AppDimensions.minTouchTarget,
            ),
            icon: Icon(
              _obscured
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              color: AppColors.textSecondary,
              size: AppDimensions.iconMedium,
            ),
          )
        : widget.suffixIcon;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: Text(
                widget.label,
                style: AppTypography.body.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            if (widget.trailingLabel != null) ...[
              const SizedBox(width: AppSpacing.s8),
              Flexible(
                child: Text(
                  widget.trailingLabel!,
                  textAlign: TextAlign.end,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.s8),
        TextFormField(
          controller: widget.controller,
          focusNode: widget.focusNode,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          textCapitalization: widget.textCapitalization,
          validator: widget.validator,
          onChanged: widget.onChanged,
          onFieldSubmitted: widget.onFieldSubmitted,
          readOnly: widget.readOnly,
          enabled: widget.enabled,
          obscureText: widget.enablePasswordToggle
              ? _obscured
              : widget.obscureText,
          maxLines: widget.enablePasswordToggle || widget.obscureText
              ? 1
              : widget.maxLines,
          style: AppTypography.body.copyWith(
            color: widget.enabled
                ? AppColors.textPrimary
                : AppColors.disabledForeground,
          ),
          decoration: InputDecoration(
            hintText: widget.hintText,
            helperText: widget.helperText,
            helperMaxLines: 2,
            errorText: widget.errorText,
            errorMaxLines: 3,
            filled: true,
            fillColor: widget.enabled
                ? AppColors.inputBackground
                : AppColors.neutralSoft,
            prefixIcon: widget.prefixIcon != null
                ? Icon(
                    widget.prefixIcon,
                    color: AppColors.textSecondary,
                    size: AppDimensions.iconMedium,
                  )
                : null,
            suffixIcon: resolvedSuffix,
            border: const OutlineInputBorder(
              borderRadius: AppRadius.inputRadius,
              borderSide: BorderSide(color: Colors.transparent),
            ),
            enabledBorder: const OutlineInputBorder(
              borderRadius: AppRadius.inputRadius,
              borderSide: BorderSide(color: Colors.transparent),
            ),
            focusedBorder: const OutlineInputBorder(
              borderRadius: AppRadius.inputRadius,
              borderSide: BorderSide(color: AppColors.primary, width: 1.5),
            ),
            errorBorder: const OutlineInputBorder(
              borderRadius: AppRadius.inputRadius,
              borderSide: BorderSide(color: AppColors.error, width: 1.2),
            ),
            focusedErrorBorder: const OutlineInputBorder(
              borderRadius: AppRadius.inputRadius,
              borderSide: BorderSide(color: AppColors.error, width: 1.5),
            ),
            disabledBorder: const OutlineInputBorder(
              borderRadius: AppRadius.inputRadius,
              borderSide: BorderSide(color: AppColors.border),
            ),
          ),
        ),
      ],
    );
  }
}
