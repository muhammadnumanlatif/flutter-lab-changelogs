import 'package:flutter/material.dart';

/// Shared 60–120fps motion, spring physics, glassmorphism, and reduced-motion tokens.
class MotionTokens {
  const MotionTokens._();

  // Durations
  static const Duration fast = Duration(milliseconds: 180);
  static const Duration standard = Duration(milliseconds: 300);
  static const Duration emphasized = Duration(milliseconds: 450);

  // Curves
  static const Curve standardCurve = Curves.easeOutCubic;
  static const Curve springCurve = Curves.elasticOut;

  // Spring Physics
  static const SpringDescription gentleSpring = SpringDescription(
    mass: 1.0,
    stiffness: 260.0,
    damping: 22.0,
  );

  // Glassmorphism & Surface Tokens
  static const double glassBlurSigma = 16.0;
  static const double darkGlassOpacity = 0.72;
  static const double lightGlassOpacity = 0.78;
  static const Color brandDarkSurface = Color(0xFF0F172A);
  static const Color brandSeedColor = Color(0xFF2563EB);

  /// Returns [duration] or [Duration.zero] when OS Reduce Motion is enabled.
  static Duration resolveDuration(BuildContext context, Duration duration) {
    final bool disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return disableAnimations ? Duration.zero : duration;
  }
}
