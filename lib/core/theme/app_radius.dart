import 'package:flutter/widgets.dart';

/// Centralized immutable corner radius tokens.
abstract final class AppRadius {
  static const double primaryButton = 14;
  static const double secondaryButton = 12;
  static const double input = 14;
  static const double productCard = 16;
  static const double dashboardCard = 18;
  static const double formCard = 20;
  static const double dialog = 20;
  static const double bottomSheetTop = 24;
  static const double iconContainer = 16;
  static const double pill = 999;

  static const BorderRadius primaryButtonRadius = BorderRadius.all(
    Radius.circular(primaryButton),
  );
  static const BorderRadius secondaryButtonRadius = BorderRadius.all(
    Radius.circular(secondaryButton),
  );
  static const BorderRadius inputRadius = BorderRadius.all(
    Radius.circular(input),
  );
  static const BorderRadius productCardRadius = BorderRadius.all(
    Radius.circular(productCard),
  );
  static const BorderRadius dashboardCardRadius = BorderRadius.all(
    Radius.circular(dashboardCard),
  );
  static const BorderRadius formCardRadius = BorderRadius.all(
    Radius.circular(formCard),
  );
  static const BorderRadius dialogRadius = BorderRadius.all(
    Radius.circular(dialog),
  );
  static const BorderRadius bottomSheetRadius = BorderRadius.vertical(
    top: Radius.circular(bottomSheetTop),
  );
  static const BorderRadius pillRadius = BorderRadius.all(
    Radius.circular(pill),
  );
}
