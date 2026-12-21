import 'package:flutter/widgets.dart';
import 'package:pos_andro/core/theme/app_colors.dart';

/// Subtle, low-opacity shadows aligned with soft minimalism.
abstract final class AppShadows {
  static const List<BoxShadow> none = <BoxShadow>[];

  static final List<BoxShadow> card = <BoxShadow>[
    BoxShadow(
      color: AppColors.shadowBase.withValues(alpha: 0.05),
      blurRadius: 16,
      offset: const Offset(0, 6),
    ),
  ];

  static final List<BoxShadow> subtle = <BoxShadow>[
    BoxShadow(
      color: AppColors.shadowBase.withValues(alpha: 0.06),
      blurRadius: 8,
      offset: const Offset(0, 2),
    ),
  ];
}
