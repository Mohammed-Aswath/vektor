import 'package:flutter/material.dart';
import 'package:vektor_intel/core/constants/sector_config.dart';

/// Institutional dark fintech color palette from Section 7.1.
class AppColors {
  AppColors._();

  // Background & Surfaces
  static const Color background = Color(0xFF0D1117);
  static const Color surface = Color(0xFF161B22);
  static const Color card = Color(0xFF21262D);
  static const Color border = Color(0xFF30363D);
  static const Color divider = Color(0xFF21262D);

  // Typography Colors
  static const Color textPrimary = Color(0xFFF0F6FC);
  static const Color textSecondary = Color(0xFF8B949E);
  static const Color textMuted = Color(0xFF6E7681);

  // Primary Accent
  static const Color accent = Color(0xFF58A6FF);
  static const Color accentSubtle = Color(0x2658A6FF);

  // Substance vs. Hype Semantic States (matching Section 7.1.1)
  static const Color trueValue = Color(0xFF00E676);            // Bright green — real value
  static const Color trueValueSurface = Color(0xFF0A2E1A);     // Dark green surface
  static const Color hypeBubble = Color(0xFFFFB74D);           // Warm amber — caution
  static const Color hypeBubbleSurface = Color(0xFF2E2008);    // Dark amber surface
  static const Color temporarySetback = Color(0xFF42A5F5);     // Cool blue — patience
  static const Color temporarySetbackSurface = Color(0xFF0A1E2E); // Dark blue surface
  static const Color structuralDecline = Color(0xFFEF5350);    // Alert red — danger
  static const Color structuralDeclineSurface = Color(0xFF2E0A0A); // Dark red surface

  // Score Bands
  static const Color scoreHigh = Color(0xFF3FB950);    // >= 65
  static const Color scoreNeutral = Color(0xFFD29922); // 45 - 64
  static const Color scoreLow = Color(0xFFF85149);     // < 45

  // Market & Technical Overlay Colors
  static const Color priceLine = Color(0xFF58A6FF);
  static const Color sma50 = Color(0xFFE3B341);
  static const Color sma200 = Color(0xFFBC8CFF);
  static const Color bullish = Color(0xFF3FB950);
  static const Color bearish = Color(0xFFF85149);

  // Helper Methods
  static Color getHypeStateColor(HypeState state) {
    switch (state) {
      case HypeState.trueValue:
        return trueValue;
      case HypeState.hypeBubble:
        return hypeBubble;
      case HypeState.temporarySetback:
        return temporarySetback;
      case HypeState.structuralDecline:
        return structuralDecline;
    }
  }

  static Color getHypeStateSurfaceColor(HypeState state) {
    switch (state) {
      case HypeState.trueValue:
        return trueValueSurface;
      case HypeState.hypeBubble:
        return hypeBubbleSurface;
      case HypeState.temporarySetback:
        return temporarySetbackSurface;
      case HypeState.structuralDecline:
        return structuralDeclineSurface;
    }
  }

  static Color getScoreColor(double? score) {
    if (score == null) return textMuted;
    if (score >= 65.0) return scoreHigh;
    if (score >= 45.0) return scoreNeutral;
    return scoreLow;
  }

  static Color getChangeColor(double? change) {
    if (change == null || change == 0.0) return textSecondary;
    return change > 0.0 ? bullish : bearish;
  }
}
