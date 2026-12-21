import 'package:flutter/widgets.dart';

/// Centralized immutable spacing tokens (4–48 dp).
abstract final class AppSpacing {
  static const double s4 = 4;
  static const double s8 = 8;
  static const double s12 = 12;
  static const double s16 = 16;
  static const double s20 = 20;
  static const double s24 = 24;
  static const double s32 = 32;
  static const double s40 = 40;
  static const double s48 = 48;

  static const double screenHorizontal = s16;
  static const double screenHorizontalWide = s20;

  static const EdgeInsets screenPadding = EdgeInsets.symmetric(
    horizontal: s16,
    vertical: s16,
  );
}
