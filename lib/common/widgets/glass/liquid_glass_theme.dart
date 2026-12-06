import 'dart:ui' show lerpDouble;

import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:material_ui/material_ui.dart';

/// iOS 27 Liquid Glass material variants following Apple HIG.
///
/// - [regular]: Default chrome material for navigation bars, sidebars, toolbars,
///   sheets, dialogs, and popovers. Calibrated in iOS 27 with lower default
///   transparency for crisp text/icon contrast.
/// - [clear]: Ultra-translucent optical glass strictly for controls hovering
///   directly over immersive media (video playback, live streams, full-bleed
///   covers), paired with a calibrated media-dimming scrim (~35%).
/// - [prominent]: Higher-luminance frosted glass for primary floating capsules
///   like the main floating tab bar, search bar, and floating action buttons.
/// - [subtle]: Lightweight tinted glass for secondary inline pills, badges,
///   and active tab capsules without stacking heavy blur-on-blur.
enum LiquidGlassVariant {
  regular,
  clear,
  prominent,
  subtle,
}

/// Optical parameters for a single Liquid Glass material surface.
@immutable
class LiquidGlassSpec {
  const LiquidGlassSpec({
    required this.blurSigma,
    required this.fillColor,
    required this.reducedFillColor,
    required this.topSheenColor,
    required this.bottomSheenColor,
    required this.rimHighlightColor,
    required this.rimMidColor,
    required this.rimShadowColor,
    required this.borderWidth,
    required this.shadowColor,
    required this.shadowBlurRadius,
    required this.shadowOffset,
  });

  final double blurSigma;
  final Color fillColor;
  final Color reducedFillColor;
  final Color topSheenColor;
  final Color bottomSheenColor;
  final Color rimHighlightColor;
  final Color rimMidColor;
  final Color rimShadowColor;
  final double borderWidth;
  final Color shadowColor;
  final double shadowBlurRadius;
  final Offset shadowOffset;

  LiquidGlassSpec copyWith({
    double? blurSigma,
    Color? fillColor,
    Color? reducedFillColor,
    Color? topSheenColor,
    Color? bottomSheenColor,
    Color? rimHighlightColor,
    Color? rimMidColor,
    Color? rimShadowColor,
    double? borderWidth,
    Color? shadowColor,
    double? shadowBlurRadius,
    Offset? shadowOffset,
  }) {
    return LiquidGlassSpec(
      blurSigma: blurSigma ?? this.blurSigma,
      fillColor: fillColor ?? this.fillColor,
      reducedFillColor: reducedFillColor ?? this.reducedFillColor,
      topSheenColor: topSheenColor ?? this.topSheenColor,
      bottomSheenColor: bottomSheenColor ?? this.bottomSheenColor,
      rimHighlightColor: rimHighlightColor ?? this.rimHighlightColor,
      rimMidColor: rimMidColor ?? this.rimMidColor,
      rimShadowColor: rimShadowColor ?? this.rimShadowColor,
      borderWidth: borderWidth ?? this.borderWidth,
      shadowColor: shadowColor ?? this.shadowColor,
      shadowBlurRadius: shadowBlurRadius ?? this.shadowBlurRadius,
      shadowOffset: shadowOffset ?? this.shadowOffset,
    );
  }

  static LiquidGlassSpec lerp(LiquidGlassSpec a, LiquidGlassSpec b, double t) {
    return LiquidGlassSpec(
      blurSigma: lerpDouble(a.blurSigma, b.blurSigma, t)!,
      fillColor: Color.lerp(a.fillColor, b.fillColor, t)!,
      reducedFillColor: Color.lerp(a.reducedFillColor, b.reducedFillColor, t)!,
      topSheenColor: Color.lerp(a.topSheenColor, b.topSheenColor, t)!,
      bottomSheenColor: Color.lerp(a.bottomSheenColor, b.bottomSheenColor, t)!,
      rimHighlightColor: Color.lerp(
        a.rimHighlightColor,
        b.rimHighlightColor,
        t,
      )!,
      rimMidColor: Color.lerp(a.rimMidColor, b.rimMidColor, t)!,
      rimShadowColor: Color.lerp(a.rimShadowColor, b.rimShadowColor, t)!,
      borderWidth: lerpDouble(a.borderWidth, b.borderWidth, t)!,
      shadowColor: Color.lerp(a.shadowColor, b.shadowColor, t)!,
      shadowBlurRadius: lerpDouble(a.shadowBlurRadius, b.shadowBlurRadius, t)!,
      shadowOffset: Offset.lerp(a.shadowOffset, b.shadowOffset, t)!,
    );
  }
}

/// Spring motion & curve constants aligned with iOS 27 fluid physics.
abstract final class LiquidGlassMotion {
  static const Duration fast = Duration(milliseconds: 160);
  static const Duration normal = Duration(milliseconds: 300);
  static const Duration spring = Duration(milliseconds: 420);
  static const Curve springCurve = Curves.easeOutCubic;
  static const Curve fluidCurve = Cubic(0.22, 1.0, 0.36, 1.0);
}

/// Global iOS 27 Liquid Glass design tokens attached to [ThemeData.extensions].
@immutable
class LiquidGlassTheme extends ThemeExtension<LiquidGlassTheme> {
  const LiquidGlassTheme({
    required this.isDark,
    required this.isPureBlack,
    required this.regular,
    required this.clear,
    required this.prominent,
    required this.subtle,
    required this.canvasColor,
    required this.cardColor,
    required this.cardBorderColor,
    required this.hairlineColor,
    required this.pillActiveColor,
    required this.pillActiveBorderColor,
    required this.pressHighlightColor,
    required this.mediaDimmingEdgeColor,
    required this.accentTint,
  });

  final bool isDark;
  final bool isPureBlack;
  final LiquidGlassSpec regular;
  final LiquidGlassSpec clear;
  final LiquidGlassSpec prominent;
  final LiquidGlassSpec subtle;
  final Color canvasColor;
  final Color cardColor;
  final Color cardBorderColor;
  final Color hairlineColor;
  final Color pillActiveColor;
  final Color pillActiveBorderColor;
  final Color pressHighlightColor;
  final Color mediaDimmingEdgeColor;
  final Color accentTint;

  factory LiquidGlassTheme.fromColorScheme(
    ColorScheme colorScheme, {
    bool isPureBlack = false,
  }) {
    final isDark = colorScheme.brightness == Brightness.dark;
    final primary = colorScheme.primary;

    if (!isDark) {
      // iOS 27 Light Mode: Airy cool-tinted atmospheric canvas so frosted glass
      // cards & native UIGlassEffect floating controls visibly glow & float.
      final tintedWhite = Color.lerp(Colors.white, primary, 0.035)!;
      final canvas = Color.lerp(const Color(0xFFE8EEF5), primary, 0.035)!;
      final cardSurface = tintedWhite.withValues(alpha: 0.72);
      final pillActive = Color.lerp(Colors.white, primary, 0.14)!;

      return LiquidGlassTheme(
        isDark: false,
        isPureBlack: false,
        canvasColor: canvas,
        cardColor: cardSurface,
        cardBorderColor: Colors.white.withValues(alpha: 0.88),
        hairlineColor: const Color(0x12000000),
        pillActiveColor: pillActive.withValues(alpha: 0.86),
        pillActiveBorderColor: Colors.white.withValues(alpha: 0.96),
        pressHighlightColor: primary.withValues(alpha: 0.08),
        mediaDimmingEdgeColor: const Color(0x8A000000),
        accentTint: primary,
        regular: LiquidGlassSpec(
          blurSigma: 22.0,
          fillColor: tintedWhite.withValues(alpha: 0.76),
          reducedFillColor: tintedWhite.withValues(alpha: 0.96),
          topSheenColor: Colors.white.withValues(alpha: 0.52),
          bottomSheenColor: Colors.white.withValues(alpha: 0.06),
          rimHighlightColor: Colors.white.withValues(alpha: 0.92),
          rimMidColor: const Color(0x1E000000),
          rimShadowColor: const Color(0x24000000),
          borderWidth: 0.85,
          shadowColor: const Color(0x16000000),
          shadowBlurRadius: 24.0,
          shadowOffset: const Offset(0, 8),
        ),
        prominent: LiquidGlassSpec(
          blurSigma: 26.0,
          fillColor: tintedWhite.withValues(alpha: 0.80),
          reducedFillColor: tintedWhite.withValues(alpha: 0.98),
          topSheenColor: Colors.white.withValues(alpha: 0.65),
          bottomSheenColor: primary.withValues(alpha: 0.04),
          rimHighlightColor: Colors.white.withValues(alpha: 0.96),
          rimMidColor: const Color(0x20000000),
          rimShadowColor: const Color(0x26000000),
          borderWidth: 1.0,
          shadowColor: const Color(0x1F000000),
          shadowBlurRadius: 28.0,
          shadowOffset: const Offset(0, 10),
        ),
        clear: LiquidGlassSpec(
          blurSigma: 16.0,
          // Always dark-calibrated clear glass for bright/dynamic media overlays
          fillColor: const Color(0x52121318),
          reducedFillColor: const Color(0xCC14151A),
          topSheenColor: Colors.white.withValues(alpha: 0.22),
          bottomSheenColor: Colors.white.withValues(alpha: 0.03),
          rimHighlightColor: Colors.white.withValues(alpha: 0.42),
          rimMidColor: Colors.white.withValues(alpha: 0.14),
          rimShadowColor: Colors.white.withValues(alpha: 0.24),
          borderWidth: 0.8,
          shadowColor: const Color(0x38000000),
          shadowBlurRadius: 18.0,
          shadowOffset: const Offset(0, 6),
        ),
        subtle: LiquidGlassSpec(
          blurSigma: 14.0,
          fillColor: tintedWhite.withValues(alpha: 0.58),
          reducedFillColor: tintedWhite.withValues(alpha: 0.90),
          topSheenColor: Colors.white.withValues(alpha: 0.36),
          bottomSheenColor: Colors.transparent,
          rimHighlightColor: Colors.white.withValues(alpha: 0.72),
          rimMidColor: const Color(0x14000000),
          rimShadowColor: const Color(0x18000000),
          borderWidth: 0.7,
          shadowColor: const Color(0x0E000000),
          shadowBlurRadius: 12.0,
          shadowOffset: const Offset(0, 4),
        ),
      );
    }

    // iOS 27 Dark / Pure Black OLED Mode:
    // Deep obsidian base with luminous frosted graphite glass & crisp specular edge
    final baseDark = isPureBlack
        ? const Color(0xFF0A0A0C)
        : Color.lerp(const Color(0xFF181B24), primary, 0.05)!;
    final canvas = isPureBlack
        ? Colors.black
        : Color.lerp(const Color(0xFF0A0D14), primary, 0.035)!;
    final cardSurface = isPureBlack
        ? const Color(0xCC13151C)
        : Color.lerp(const Color(0xFF1C202B), primary, 0.04)!.withValues(
            alpha: 0.72,
          );
    final pillActive = Color.lerp(const Color(0xFF2C2E38), primary, 0.22)!;

    return LiquidGlassTheme(
      isDark: true,
      isPureBlack: isPureBlack,
      canvasColor: canvas,
      cardColor: cardSurface,
      cardBorderColor: Colors.white.withValues(alpha: isPureBlack ? 0.14 : 0.16),
      hairlineColor: Colors.white.withValues(alpha: 0.09),
      pillActiveColor: pillActive.withValues(alpha: 0.88),
      pillActiveBorderColor: Colors.white.withValues(alpha: 0.24),
      pressHighlightColor: Colors.white.withValues(alpha: 0.09),
      mediaDimmingEdgeColor: const Color(0x92000000),
      accentTint: primary,
      regular: LiquidGlassSpec(
        blurSigma: 22.0,
        fillColor: baseDark.withValues(alpha: isPureBlack ? 0.76 : 0.70),
        reducedFillColor: baseDark.withValues(alpha: 0.96),
        topSheenColor: Colors.white.withValues(alpha: 0.14),
        bottomSheenColor: Colors.white.withValues(alpha: 0.02),
        rimHighlightColor: Colors.white.withValues(alpha: 0.30),
        rimMidColor: Colors.white.withValues(alpha: 0.10),
        rimShadowColor: Colors.white.withValues(alpha: 0.16),
        borderWidth: 0.85,
        shadowColor: const Color(0x52000000),
        shadowBlurRadius: 26.0,
        shadowOffset: const Offset(0, 10),
      ),
      prominent: LiquidGlassSpec(
        blurSigma: 26.0,
        fillColor: baseDark.withValues(alpha: isPureBlack ? 0.80 : 0.74),
        reducedFillColor: baseDark.withValues(alpha: 0.98),
        topSheenColor: Colors.white.withValues(alpha: 0.18),
        bottomSheenColor: primary.withValues(alpha: 0.05),
        rimHighlightColor: Colors.white.withValues(alpha: 0.36),
        rimMidColor: Colors.white.withValues(alpha: 0.12),
        rimShadowColor: Colors.white.withValues(alpha: 0.20),
        borderWidth: 0.95,
        shadowColor: const Color(0x66000000),
        shadowBlurRadius: 30.0,
        shadowOffset: const Offset(0, 12),
      ),
      clear: LiquidGlassSpec(
        blurSigma: 16.0,
        fillColor: const Color(0x52121318),
        reducedFillColor: const Color(0xCC14151A),
        topSheenColor: Colors.white.withValues(alpha: 0.20),
        bottomSheenColor: Colors.white.withValues(alpha: 0.03),
        rimHighlightColor: Colors.white.withValues(alpha: 0.38),
        rimMidColor: Colors.white.withValues(alpha: 0.12),
        rimShadowColor: Colors.white.withValues(alpha: 0.22),
        borderWidth: 0.8,
        shadowColor: const Color(0x40000000),
        shadowBlurRadius: 18.0,
        shadowOffset: const Offset(0, 6),
      ),
      subtle: LiquidGlassSpec(
        blurSigma: 14.0,
        fillColor: baseDark.withValues(alpha: 0.52),
        reducedFillColor: baseDark.withValues(alpha: 0.88),
        topSheenColor: Colors.white.withValues(alpha: 0.10),
        bottomSheenColor: Colors.transparent,
        rimHighlightColor: Colors.white.withValues(alpha: 0.20),
        rimMidColor: Colors.white.withValues(alpha: 0.07),
        rimShadowColor: Colors.white.withValues(alpha: 0.12),
        borderWidth: 0.7,
        shadowColor: const Color(0x30000000),
        shadowBlurRadius: 12.0,
        shadowOffset: const Offset(0, 4),
      ),
    );
  }

  LiquidGlassSpec specFor(LiquidGlassVariant variant) => switch (variant) {
    LiquidGlassVariant.regular => regular,
    LiquidGlassVariant.clear => clear,
    LiquidGlassVariant.prominent => prominent,
    LiquidGlassVariant.subtle => subtle,
  };

  /// Safely resolves [LiquidGlassTheme] from the nearest [Theme].
  static LiquidGlassTheme of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<LiquidGlassTheme>() ??
        LiquidGlassTheme.fromColorScheme(theme.colorScheme);
  }

  /// Checks app-level Reduce Transparency setting and OS High Contrast mode.
  static bool shouldReduceTransparency(BuildContext context) {
    bool prefReduced = false;
    try {
      prefReduced = Pref.reduceGlassTransparency;
    } catch (_) {
      // Safe fallback if storage has not been initialized (e.g. widget tests).
    }
    return prefReduced || MediaQuery.highContrastOf(context);
  }

  @override
  LiquidGlassTheme copyWith({
    bool? isDark,
    bool? isPureBlack,
    LiquidGlassSpec? regular,
    LiquidGlassSpec? clear,
    LiquidGlassSpec? prominent,
    LiquidGlassSpec? subtle,
    Color? canvasColor,
    Color? cardColor,
    Color? cardBorderColor,
    Color? hairlineColor,
    Color? pillActiveColor,
    Color? pillActiveBorderColor,
    Color? pressHighlightColor,
    Color? mediaDimmingEdgeColor,
    Color? accentTint,
  }) {
    return LiquidGlassTheme(
      isDark: isDark ?? this.isDark,
      isPureBlack: isPureBlack ?? this.isPureBlack,
      regular: regular ?? this.regular,
      clear: clear ?? this.clear,
      prominent: prominent ?? this.prominent,
      subtle: subtle ?? this.subtle,
      canvasColor: canvasColor ?? this.canvasColor,
      cardColor: cardColor ?? this.cardColor,
      cardBorderColor: cardBorderColor ?? this.cardBorderColor,
      hairlineColor: hairlineColor ?? this.hairlineColor,
      pillActiveColor: pillActiveColor ?? this.pillActiveColor,
      pillActiveBorderColor:
          pillActiveBorderColor ?? this.pillActiveBorderColor,
      pressHighlightColor: pressHighlightColor ?? this.pressHighlightColor,
      mediaDimmingEdgeColor:
          mediaDimmingEdgeColor ?? this.mediaDimmingEdgeColor,
      accentTint: accentTint ?? this.accentTint,
    );
  }

  @override
  LiquidGlassTheme lerp(ThemeExtension<LiquidGlassTheme>? other, double t) {
    if (other is! LiquidGlassTheme) return this;
    return LiquidGlassTheme(
      isDark: t < 0.5 ? isDark : other.isDark,
      isPureBlack: t < 0.5 ? isPureBlack : other.isPureBlack,
      regular: LiquidGlassSpec.lerp(regular, other.regular, t),
      clear: LiquidGlassSpec.lerp(clear, other.clear, t),
      prominent: LiquidGlassSpec.lerp(prominent, other.prominent, t),
      subtle: LiquidGlassSpec.lerp(subtle, other.subtle, t),
      canvasColor: Color.lerp(canvasColor, other.canvasColor, t)!,
      cardColor: Color.lerp(cardColor, other.cardColor, t)!,
      cardBorderColor: Color.lerp(cardBorderColor, other.cardBorderColor, t)!,
      hairlineColor: Color.lerp(hairlineColor, other.hairlineColor, t)!,
      pillActiveColor: Color.lerp(pillActiveColor, other.pillActiveColor, t)!,
      pillActiveBorderColor: Color.lerp(
        pillActiveBorderColor,
        other.pillActiveBorderColor,
        t,
      )!,
      pressHighlightColor: Color.lerp(
        pressHighlightColor,
        other.pressHighlightColor,
        t,
      )!,
      mediaDimmingEdgeColor: Color.lerp(
        mediaDimmingEdgeColor,
        other.mediaDimmingEdgeColor,
        t,
      )!,
      accentTint: Color.lerp(accentTint, other.accentTint, t)!,
    );
  }
}
