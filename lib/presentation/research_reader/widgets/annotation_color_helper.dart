import 'package:flutter/material.dart';

class AnnotationStyle {
  final Color accent;
  final Color container;
  final Color onContainer;
  final String label;

  const AnnotationStyle({
    required this.accent,
    required this.container,
    required this.onContainer,
    required this.label,
  });
}

class AnnotationColorHelper {
  AnnotationColorHelper._();

  static AnnotationStyle resolve(String token, ColorScheme colors) {
    switch (token) {
      case 'secondary':
        return AnnotationStyle(
          accent: colors.secondary,
          container: colors.secondaryContainer,
          onContainer: colors.onSecondaryContainer,
          label: 'Concept',
        );
      case 'tertiary':
        return AnnotationStyle(
          accent: colors.tertiary,
          container: colors.tertiaryContainer,
          onContainer: colors.onTertiaryContainer,
          label: 'Reference',
        );
      case 'error':
        return AnnotationStyle(
          accent: colors.error,
          container: colors.errorContainer,
          onContainer: colors.onErrorContainer,
          label: 'Critical',
        );
      case 'primary':
      default:
        return AnnotationStyle(
          accent: colors.primary,
          container: colors.primaryContainer,
          onContainer: colors.onPrimaryContainer,
          label: 'Key Point',
        );
    }
  }
}
