import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// WCAG contrast helpers used by design-token tests and UI audits.
class AppContrast {
  AppContrast._();

  static const double bodyTextMinimum = 4.5;
  static const double largeTextMinimum = 3;
  static const double uiComponentMinimum = 3;

  static double ratio(Color foreground, Color background) {
    final lighter = math.max(_luminance(foreground), _luminance(background));
    final darker = math.min(_luminance(foreground), _luminance(background));
    return (lighter + 0.05) / (darker + 0.05);
  }

  static bool meetsBodyText(Color foreground, Color background) {
    return ratio(foreground, background) >= bodyTextMinimum;
  }

  static bool meetsUiComponent(Color foreground, Color background) {
    return ratio(foreground, background) >= uiComponentMinimum;
  }

  static double _luminance(Color color) {
    double channel(double value) {
      return value <= 0.03928
          ? value / 12.92
          : math.pow((value + 0.055) / 1.055, 2.4).toDouble();
    }

    final r = channel(color.r);
    final g = channel(color.g);
    final b = channel(color.b);
    return 0.2126 * r + 0.7152 * g + 0.0722 * b;
  }
}
