import 'dart:ui' show ImageFilter;

import 'package:PiliPlus/common/widgets/glass/liquid_glass_theme.dart';
import 'package:PiliPlus/common/widgets/glass/native_ios_glass.dart';
import 'package:material_ui/material_ui.dart';

/// Core iOS 27 Liquid Glass surface primitive.
///
/// Renders:
/// 1. Continuous superellipse clipping ([ClipRSuperellipse])
/// 2. Live hardware-accelerated backdrop blur ([BackdropFilter] or
///    [BackdropFilter.grouped]) — automatically bypassed when [enableBlur] is
///    false or when Reduce Transparency / High Contrast is active
/// 3. Calibrated iOS 27 tinted glass fill + overhead refraction sheen
/// 4. Directional specular rim lighting ([_LiquidSpecularRimPainter]) with
///    top-left & bottom-right catch-lights
/// 5. Optional diffused floating shadow and spring press feedback
class LiquidGlassSurface extends StatefulWidget {
  const LiquidGlassSurface({
    super.key,
    required this.child,
    this.variant = LiquidGlassVariant.regular,
    this.borderRadius,
    this.isCapsule = false,
    this.padding,
    this.margin,
    this.width,
    this.height,
    this.constraints,
    this.tintColor,
    this.blurSigma,
    this.enableBlur = true,
    this.backdropKey,
    this.showShadow = true,
    this.showSpecularRim = true,
    this.onTap,
    this.onLongPress,
    this.onSecondaryTap,
    this.hitTestBehavior = HitTestBehavior.opaque,
  });

  final Widget child;
  final LiquidGlassVariant variant;
  final BorderRadius? borderRadius;
  final bool isCapsule;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final double? height;
  final BoxConstraints? constraints;
  final Color? tintColor;
  final double? blurSigma;
  final bool enableBlur;
  final BackdropKey? backdropKey;
  final bool showShadow;
  final bool showSpecularRim;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onSecondaryTap;
  final HitTestBehavior hitTestBehavior;

  @override
  State<LiquidGlassSurface> createState() => _LiquidGlassSurfaceState();
}

class _LiquidGlassSurfaceState extends State<LiquidGlassSurface> {
  bool _pressed = false;

  bool get _isInteractive =>
      widget.onTap != null ||
      widget.onLongPress != null ||
      widget.onSecondaryTap != null;

  @override
  Widget build(BuildContext context) {
    final glassTheme = LiquidGlassTheme.of(context);
    final spec = glassTheme.specFor(widget.variant);
    final reduceTransparency = LiquidGlassTheme.shouldReduceTransparency(
      context,
    );

    final effectiveRadius = widget.isCapsule
        ? const BorderRadius.all(Radius.circular(999))
        : (widget.borderRadius ?? const BorderRadius.all(Radius.circular(22)));

    final sigma = widget.blurSigma ?? spec.blurSigma;
    final shouldBlur = widget.enableBlur && !reduceTransparency && sigma > 0.1;

    final baseFill = reduceTransparency
        ? spec.reducedFillColor
        : spec.fillColor;
    final fillColor = widget.tintColor != null
        ? Color.alphaBlend(
            widget.tintColor!.withValues(
              alpha: reduceTransparency ? 0.24 : 0.18,
            ),
            baseFill,
          )
        : baseFill;

    Widget content = widget.child;
    if (widget.padding != null) {
      content = Padding(padding: widget.padding!, child: content);
    }

    Widget surface;
    final isRouteTransitioning =
        LiquidGlassRouteTransitionScope.isTransitioningOf(context);
    final useNativeIOSGlass =
        NativeIOSGlass.isIOS &&
        widget.enableBlur &&
        !reduceTransparency &&
        !isRouteTransitioning;

    if (useNativeIOSGlass) {
      // Genuine Apple iOS 26/27 native UIGlassEffect (UIVisualEffectView +
      // UICornerConfiguration) with generous transparent shadow-bleed halo so
      // native elevation shadows never get clipped by UiKitView bounds.
      const bleedH = 14.0;
      const bleedT = 10.0;
      const bleedB = 18.0;
      surface = Stack(
        fit: StackFit.passthrough,
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: -bleedH,
            right: -bleedH,
            top: -bleedT,
            bottom: -bleedB,
            child: NativeIOSGlassBackdrop(
              variant: widget.variant,
              isDark: glassTheme.isDark,
              isCapsule: widget.isCapsule,
              borderRadius: effectiveRadius,
              reduceTransparency: reduceTransparency,
              interactive: _isInteractive,
              tintColor: widget.tintColor,
              reducedFillColor: spec.reducedFillColor,
              bleedHorizontal: bleedH,
              bleedTop: bleedT,
              bleedBottom: bleedB,
            ),
          ),
          if (_pressed)
            ClipRSuperellipse(
              borderRadius: effectiveRadius,
              child: ColoredBox(
                color: glassTheme.pressHighlightColor,
                child: content,
              ),
            )
          else
            content,
        ],
      );
    } else if (NativeIOSGlass.isIOS) {
      // On iOS when blur is disabled (e.g. inline badges/chips or Reduce
      // Transparency), render Apple's clean borderless semantic fill — never
      // fake hand-drawn wireframe borders or synthetic sheen gradients.
      final iosFill = reduceTransparency
          ? spec.reducedFillColor
          : (widget.tintColor != null
                ? widget.tintColor!.withValues(
                    alpha: glassTheme.isDark ? 0.20 : 0.12,
                  )
                : (glassTheme.isDark
                      ? Colors.white.withValues(alpha: 0.09)
                      : Colors.black.withValues(alpha: 0.055)));
      surface = ClipRSuperellipse(
        borderRadius: effectiveRadius,
        child: ColoredBox(
          color: _pressed
              ? Color.alphaBlend(glassTheme.pressHighlightColor, iosFill)
              : iosFill,
          child: content,
        ),
      );
    } else {
      // Layered glass interior: fill + overhead refraction sheen + optional press bloom
      Widget glassInterior = DecoratedBox(
        decoration: BoxDecoration(
          color: fillColor,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            stops: const [0.0, 0.42, 1.0],
            colors: [
              spec.topSheenColor,
              Colors.transparent,
              spec.bottomSheenColor,
            ],
          ),
        ),
        child: _pressed
            ? ColoredBox(
                color: glassTheme.pressHighlightColor,
                child: content,
              )
            : content,
      );

      // Directional specular rim (top-left & bottom-right catch-lights)
      if (widget.showSpecularRim) {
        glassInterior = CustomPaint(
          foregroundPainter: _LiquidSpecularRimPainter(
            borderRadius: effectiveRadius,
            highlightColor: spec.rimHighlightColor,
            midColor: spec.rimMidColor,
            shadowColor: spec.rimShadowColor,
            strokeWidth: spec.borderWidth,
          ),
          child: glassInterior,
        );
      }

      // Apply live BackdropFilter only when active & not reduced-transparency
      if (shouldBlur) {
        final filter = ImageFilter.blur(
          sigmaX: sigma,
          sigmaY: sigma,
          tileMode: TileMode.clamp,
        );
        glassInterior = widget.backdropKey != null
            ? BackdropFilter.grouped(
                filter: filter,
                child: glassInterior,
              )
            : BackdropFilter(
                filter: filter,
                child: glassInterior,
              );
      }

      // Continuous Apple superellipse clip
      surface = ClipRSuperellipse(
        borderRadius: effectiveRadius,
        child: glassInterior,
      );

      // Diffused outer shadow (outside clip so shadow renders smoothly)
      if (widget.showShadow) {
        surface = DecoratedBox(
          decoration: ShapeDecoration(
            shape: RoundedSuperellipseBorder(borderRadius: effectiveRadius),
            shadows: [
              BoxShadow(
                color: spec.shadowColor,
                blurRadius: spec.shadowBlurRadius,
                offset: spec.shadowOffset,
                spreadRadius: -2,
              ),
            ],
          ),
          child: surface,
        );
      }
    }

    if (widget.width != null ||
        widget.height != null ||
        widget.constraints != null) {
      surface = ConstrainedBox(
        constraints: (widget.constraints ?? const BoxConstraints()).tighten(
          width: widget.width,
          height: widget.height,
        ),
        child: surface,
      );
    }

    if (_isInteractive) {
      surface = GestureDetector(
        behavior: widget.hitTestBehavior,
        onTapDown: (_) {
          if (!_pressed) setState(() => _pressed = true);
        },
        onTapUp: (_) {
          if (_pressed) setState(() => _pressed = false);
        },
        onTapCancel: () {
          if (_pressed) setState(() => _pressed = false);
        },
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        onSecondaryTap: widget.onSecondaryTap,
        child: AnimatedScale(
          scale: _pressed ? 0.965 : 1.0,
          duration: LiquidGlassMotion.fast,
          curve: LiquidGlassMotion.springCurve,
          child: surface,
        ),
      );
    }

    if (widget.margin != null) {
      surface = Padding(padding: widget.margin!, child: surface);
    }

    return surface;
  }
}

/// Paints the directional iOS 27 Liquid Glass specular border:
/// luminous catch-light along top-left & bottom-right corners with softer sides.
class _LiquidSpecularRimPainter extends CustomPainter {
  const _LiquidSpecularRimPainter({
    required this.borderRadius,
    required this.highlightColor,
    required this.midColor,
    required this.shadowColor,
    required this.strokeWidth,
  });

  final BorderRadius borderRadius;
  final Color highlightColor;
  final Color midColor;
  final Color shadowColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final halfStroke = strokeWidth / 2;
    final deflated = rect.deflate(halfStroke);
    if (deflated.isEmpty) return;

    final rsuperellipse = borderRadius.toRSuperellipse(deflated);

    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        stops: const [0.0, 0.36, 0.68, 1.0],
        colors: [
          highlightColor,
          midColor,
          midColor,
          shadowColor,
        ],
      ).createShader(rect);

    canvas.drawRSuperellipse(rsuperellipse, rimPaint);
  }

  @override
  bool shouldRepaint(_LiquidSpecularRimPainter oldDelegate) {
    return oldDelegate.borderRadius != borderRadius ||
        oldDelegate.highlightColor != highlightColor ||
        oldDelegate.midColor != midColor ||
        oldDelegate.shadowColor != shadowColor ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

/// Shorthand capsule Liquid Glass pill (search bars, HUD toasts, chips, floating bars).
class LiquidGlassPill extends StatelessWidget {
  const LiquidGlassPill({
    super.key,
    required this.child,
    this.variant = LiquidGlassVariant.regular,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    this.margin,
    this.width,
    this.height,
    this.tintColor,
    this.blurSigma,
    this.enableBlur = true,
    this.backdropKey,
    this.showShadow = true,
    this.onTap,
    this.onLongPress,
    this.onSecondaryTap,
  });

  final Widget child;
  final LiquidGlassVariant variant;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final double? height;
  final Color? tintColor;
  final double? blurSigma;
  final bool enableBlur;
  final BackdropKey? backdropKey;
  final bool showShadow;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onSecondaryTap;

  @override
  Widget build(BuildContext context) {
    return LiquidGlassSurface(
      variant: variant,
      isCapsule: true,
      padding: padding,
      margin: margin,
      width: width,
      height: height,
      tintColor: tintColor,
      blurSigma: blurSigma,
      enableBlur: enableBlur,
      backdropKey: backdropKey,
      showShadow: showShadow,
      onTap: onTap,
      onLongPress: onLongPress,
      onSecondaryTap: onSecondaryTap,
      child: child,
    );
  }
}

/// Circular or pill Liquid Glass icon button for toolbars, appbars, and player HUDs.
///
/// When [sfSymbol] is provided on iOS, renders Apple's genuine
/// `UIButton.Configuration.glass()` / `.clearGlass()` / `.prominentGlass()`.
class LiquidGlassIconButton extends StatelessWidget {
  const LiquidGlassIconButton({
    super.key,
    required this.icon,
    this.sfSymbol,
    this.symbolSize = 17.0,
    this.foregroundColor,
    this.onPressed,
    this.onLongPress,
    this.tooltip,
    this.size = 40.0,
    this.variant = LiquidGlassVariant.regular,
    this.tintColor,
    this.enableBlur = true,
    this.backdropKey,
    this.showShadow = false,
  });

  final Widget icon;
  final String? sfSymbol;
  final double symbolSize;
  final Color? foregroundColor;
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final String? tooltip;
  final double size;
  final LiquidGlassVariant variant;
  final Color? tintColor;
  final bool enableBlur;
  final BackdropKey? backdropKey;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    Widget fallbackButton = LiquidGlassSurface(
      variant: variant,
      isCapsule: true,
      width: size,
      height: size,
      tintColor: tintColor,
      enableBlur: enableBlur,
      backdropKey: backdropKey,
      showShadow: showShadow,
      onTap: onPressed,
      onLongPress: onLongPress,
      child: Center(child: icon),
    );

    Widget button;
    if (NativeIOSGlass.isIOS && enableBlur && sfSymbol != null) {
      final nativeStyle = switch (variant) {
        LiquidGlassVariant.clear => NativeIOSButtonStyle.clear,
        LiquidGlassVariant.prominent => NativeIOSButtonStyle.prominent,
        _ => NativeIOSButtonStyle.glass,
      };
      button = NativeIOSGlassButton(
        symbol: sfSymbol!,
        symbolSize: symbolSize,
        size: size,
        style: nativeStyle,
        foregroundColor: foregroundColor,
        tintColor: tintColor,
        onPressed: onPressed,
        onLongPress: onLongPress,
        fallback: fallbackButton,
      );
    } else {
      button = fallbackButton;
    }

    if (tooltip != null && tooltip!.isNotEmpty) {
      button = Tooltip(message: tooltip!, child: button);
    }
    return button;
  }
}

/// iOS 26/27 content & grouped container card.
///
/// - When [useNativeGlass] is `true` on iOS (e.g. Mine profile card, quick-action
///   tiles, featured panels), renders Apple's real `UIVisualEffectView(effect:
///   UIGlassEffect)` surface.
/// - Otherwise renders Apple's clean native grouped surface (`#FFFFFF` /
///   `#1C1C1E` continuous superellipse, zero hand-drawn wireframe borders) to
///   preserve 120fps scrolling in dense media grids.
class LiquidGlassCard extends StatelessWidget {
  const LiquidGlassCard({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(16)),
    this.color,
    this.padding,
    this.margin,
    this.onTap,
    this.onLongPress,
    this.onSecondaryTap,
    this.clipBehavior = Clip.antiAlias,
    this.useNativeGlass = false,
    this.translucent = false,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final Color? color;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onSecondaryTap;
  final Clip clipBehavior;
  final bool useNativeGlass;
  final bool translucent;

  @override
  Widget build(BuildContext context) {
    final glass = LiquidGlassTheme.of(context);
    final reduce = LiquidGlassTheme.shouldReduceTransparency(context);

    if (useNativeGlass && NativeIOSGlass.isIOS && !reduce) {
      return LiquidGlassSurface(
        variant: LiquidGlassVariant.regular,
        borderRadius: borderRadius,
        padding: padding,
        margin: margin,
        tintColor: color,
        enableBlur: true,
        showShadow: false,
        onTap: onTap,
        onLongPress: onLongPress,
        onSecondaryTap: onSecondaryTap,
        child: Material(
          type: MaterialType.transparency,
          child: child,
        ),
      );
    }

    Widget inner = child;
    if (padding != null) {
      inner = Padding(padding: padding!, child: inner);
    }
    if (onTap != null || onLongPress != null || onSecondaryTap != null) {
      inner = InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        onSecondaryTap: onSecondaryTap,
        borderRadius: borderRadius,
        child: inner,
      );
    }

    final useTranslucent = translucent && NativeIOSGlass.isIOS && !reduce;
    final cardColor = color ??
        (useTranslucent
            ? (glass.isDark
                  ? Colors.white.withValues(alpha: 0.085)
                  : Colors.white.withValues(alpha: 0.74))
            : glass.cardColor);
    final cardSide = useTranslucent
        ? BorderSide(
            color: glass.isDark
                ? Colors.white.withValues(alpha: 0.14)
                : Colors.white.withValues(alpha: 0.88),
            width: 0.6,
          )
        : BorderSide.none;

    Widget card = Material(
      color: cardColor,
      shape: RoundedSuperellipseBorder(
        borderRadius: borderRadius,
        side: cardSide,
      ),
      clipBehavior: clipBehavior,
      child: inner,
    );

    if (margin != null) {
      card = Padding(padding: margin!, child: card);
    }
    return card;
  }
}

/// Official Apple iOS 26/27 neutral system canvas background (`#F2F2F7` Light /
/// `#000000` Dark — zero synthetic blue gradients).
class LiquidGlassAmbientBackground extends StatelessWidget {
  const LiquidGlassAmbientBackground({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final glass = LiquidGlassTheme.of(context);
    return ColoredBox(color: glass.canvasColor, child: child);
  }
}

/// Top chrome wrapper for AppBars & sticky headers.
///
/// On iOS 26/27, floats transparently over the unified system canvas (no opaque
/// gray header slab or dark horizontal dividing lines) so native `UIGlassEffect`
/// pills and `UIButton.Configuration.glass()` controls stand out cleanly.
class LiquidGlassHeader extends StatelessWidget {
  const LiquidGlassHeader({
    super.key,
    required this.child,
    this.variant = LiquidGlassVariant.regular,
    this.enableBlur = true,
    this.showBottomHairline = false,
    this.tintColor,
    this.padding,
  });

  final Widget child;
  final LiquidGlassVariant variant;
  final bool enableBlur;
  final bool showBottomHairline;
  final Color? tintColor;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    Widget content = child;
    if (padding != null) {
      content = Padding(padding: padding!, child: content);
    }

    if (NativeIOSGlass.isIOS) {
      return content;
    }

    final glass = LiquidGlassTheme.of(context);
    final spec = glass.specFor(variant);
    final reduce = LiquidGlassTheme.shouldReduceTransparency(context);
    final shouldBlur = enableBlur && !reduce;

    final baseFill = reduce ? spec.reducedFillColor : spec.fillColor;
    final fillColor = tintColor != null
        ? Color.alphaBlend(tintColor!.withValues(alpha: 0.14), baseFill)
        : baseFill;

    Widget header = DecoratedBox(
      decoration: BoxDecoration(
        color: fillColor,
        border: showBottomHairline
            ? Border(
                bottom: BorderSide(
                  color: glass.hairlineColor,
                  width: 0.5,
                ),
              )
            : null,
      ),
      child: content,
    );

    if (shouldBlur) {
      header = ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: spec.blurSigma,
            sigmaY: spec.blurSigma,
            tileMode: TileMode.clamp,
          ),
          child: header,
        ),
      );
    }

    return header;
  }
}

/// Standard iOS 27 Liquid Glass modal container for bottom sheets, side sheets,
/// and dialogs.
class LiquidGlassModalContainer extends StatelessWidget {
  const LiquidGlassModalContainer({
    super.key,
    required this.child,
    this.variant = LiquidGlassVariant.regular,
    this.borderRadius = const BorderRadius.all(Radius.circular(26)),
    this.showDragHandle = false,
    this.padding,
    this.margin,
    this.constraints,
    this.enableBlur = true,
    this.useNativeGlass = false,
  });

  final Widget child;
  final LiquidGlassVariant variant;
  final BorderRadius borderRadius;
  final bool showDragHandle;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final BoxConstraints? constraints;
  final bool enableBlur;

  /// Opt-in genuine Apple iOS 26 `UIVisualEffectView(effect: UIGlassEffect)`
  /// backdrop. Use ONLY inside routes whose transition does NOT wrap this
  /// container in `Opacity` / `FadeTransition` / `Transform.scale` / Flutter
  /// `ClipRRect` (e.g. `PublishRoute` with pure `SlideTransition` in
  /// `PageUtils.showVideoBottomSheet`), so live `media_kit` video frames blur
  /// and refract instantaneously at 120fps from Frame 0 with zero black-block
  /// artifacts.
  final bool useNativeGlass;

  @override
  Widget build(BuildContext context) {
    Widget body = child;
    if (showDragHandle) {
      body = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          const LiquidGlassDragHandle(),
          const SizedBox(height: 4),
          Flexible(child: body),
        ],
      );
    }
    if (NativeIOSGlass.isIOS) {
      final isDark = Theme.of(context).brightness == Brightness.dark;
      final reduce = LiquidGlassTheme.shouldReduceTransparency(context);
      if (useNativeGlass) {
        // Genuine Apple iOS 26 UIGlassEffect (UIVisualEffectView) sitting
        // behind Flutter content with ZERO Flutter ClipRRect wrapping the
        // UiKitView (CoreAnimation applies continuous cornerConfiguration
        // directly) and unclipped shadow bleed matching the 10pt card margin.
        const bleedH = 10.0;
        const bleedT = 8.0;
        const bleedB = 12.0;
        // Calibrated translucent veil over native Apple iOS 26 UIGlassEffect:
        // preserves genuine optical refraction & specular rim while keeping
        // menus, subtitles, and sliders legible over both bright and dark video.
        final Color tint = isDark
            ? const Color(0x52101016)
            : const Color(0x3CF4F4F8);
        final reducedFill = isDark
            ? const Color(0xF51C1C1E)
            : const Color(0xF5F2F2F7);
        final Widget innerBody = ClipRRect(
          borderRadius: borderRadius,
          child: padding != null
              ? Padding(padding: padding!, child: body)
              : body,
        );
        Widget container = Stack(
          fit: StackFit.passthrough,
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: -bleedH,
              right: -bleedH,
              top: -bleedT,
              bottom: -bleedB,
              child: NativeIOSGlassBackdrop(
                variant: variant,
                isDark: isDark,
                isCapsule: false,
                borderRadius: borderRadius,
                reduceTransparency: reduce || !enableBlur,
                interactive: false,
                tintColor: tint,
                reducedFillColor: reducedFill,
                bleedHorizontal: bleedH,
                bleedTop: bleedT,
                bleedBottom: bleedB,
              ),
            ),
            innerBody,
          ],
        );
        if (constraints != null) {
          container = ConstrainedBox(
            constraints: constraints!,
            child: container,
          );
        }
        if (margin != null) {
          container = Padding(padding: margin!, child: container);
        }
        return container;
      }

      // Safe frosted Flutter fallback for FadeTransition / ScaleTransition
      // dialogs, toasts, and popup menus (avoids UIGlassEffect black-block
      // artifacts under Opacity/Scale transitions).
      final fill = reduce
          ? (isDark ? const Color(0xF51C1C1E) : const Color(0xF5F2F2F7))
          : (isDark ? const Color(0xA614141A) : const Color(0xB8F6F6FA));
      final rim = isDark
          ? Colors.white.withValues(alpha: 0.22)
          : Colors.white.withValues(alpha: 0.88);
      Widget inner = ColoredBox(
        color: fill,
        child: padding != null ? Padding(padding: padding!, child: body) : body,
      );
      if (enableBlur && !reduce) {
        inner = BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
          child: inner,
        );
      }
      Widget container = ClipRRect(
        borderRadius: borderRadius,
        child: inner,
      );
      container = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          border: Border.all(color: rim, width: 0.6),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.42 : 0.14),
              blurRadius: 26,
              offset: const Offset(0, 8),
              spreadRadius: -4,
            ),
          ],
        ),
        child: container,
      );
      if (constraints != null) {
        container = ConstrainedBox(constraints: constraints!, child: container);
      }
      if (margin != null) {
        container = Padding(padding: margin!, child: container);
      }
      return container;
    }
    return LiquidGlassSurface(
      variant: variant,
      borderRadius: borderRadius,
      padding: padding,
      margin: margin,
      constraints: constraints,
      enableBlur: enableBlur,
      showShadow: true,
      child: body,
    );
  }
}

/// iOS 27 sheet drag handle pill.
class LiquidGlassDragHandle extends StatelessWidget {
  const LiquidGlassDragHandle({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: Container(
        width: 36,
        height: 4.5,
        decoration: BoxDecoration(
          color: isDark
              ? Colors.white.withValues(alpha: 0.30)
              : Colors.black.withValues(alpha: 0.20),
          borderRadius: const BorderRadius.all(Radius.circular(999)),
        ),
      ),
    );
  }
}

/// Calibrated ~35% edge-dimming scrim mandated by iOS 27 HIG whenever Clear
/// Liquid Glass controls overlay bright/dynamic video or photo media.
class MediaDimmingScrim extends StatelessWidget {
  const MediaDimmingScrim({
    super.key,
    required this.child,
    required this.isTop,
    this.maxAlpha = 0.52,
  });

  final Widget child;
  final bool isTop;
  final double maxAlpha;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: isTop ? Alignment.topCenter : Alignment.bottomCenter,
          end: isTop ? Alignment.bottomCenter : Alignment.topCenter,
          stops: const [0.0, 0.65, 1.0],
          colors: [
            Colors.black.withValues(alpha: maxAlpha),
            Colors.black.withValues(alpha: maxAlpha * 0.42),
            Colors.transparent,
          ],
        ),
      ),
      child: child,
    );
  }
}

/// Mount-gated fade overlay for video player HUD pills.
///
/// Unlike bare [AnimatedOpacity], this completely unmounts [child] once the
/// fade reaches 0 so [BackdropFilter] never allocates or executes GPU blur
/// readbacks while HUDs are hidden during playback.
class GatedFadeOverlay extends StatefulWidget {
  const GatedFadeOverlay({
    super.key,
    required this.visible,
    required this.child,
    this.duration = const Duration(milliseconds: 160),
    this.curve = Curves.easeOutCubic,
    this.ignoring = true,
  });

  final bool visible;
  final Widget child;
  final Duration duration;
  final Curve curve;
  final bool ignoring;

  @override
  State<GatedFadeOverlay> createState() => _GatedFadeOverlayState();
}

class _GatedFadeOverlayState extends State<GatedFadeOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  bool _mountedChild = false;

  @override
  void initState() {
    super.initState();
    _mountedChild = widget.visible;
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
      value: widget.visible ? 1.0 : 0.0,
    );
    _opacity = CurvedAnimation(parent: _controller, curve: widget.curve);
    _controller.addStatusListener(_onStatus);
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.dismissed && _mountedChild) {
      setState(() => _mountedChild = false);
    }
  }

  @override
  void didUpdateWidget(GatedFadeOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible != oldWidget.visible) {
      if (widget.visible) {
        if (!_mountedChild) {
          setState(() => _mountedChild = true);
        }
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    _controller
      ..removeStatusListener(_onStatus)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_mountedChild) return const SizedBox.shrink();
    Widget result = FadeTransition(
      opacity: _opacity,
      child: widget.child,
    );
    if (widget.ignoring) {
      result = IgnorePointer(child: result);
    }
    return result;
  }
}
