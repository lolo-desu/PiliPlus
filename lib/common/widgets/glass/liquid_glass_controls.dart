import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:PiliPlus/common/widgets/glass/liquid_glass_surface.dart';
import 'package:PiliPlus/common/widgets/glass/liquid_glass_theme.dart';
import 'package:PiliPlus/common/widgets/glass/native_ios_glass.dart';
import 'package:flutter/physics.dart' show SpringDescription, SpringSimulation;
import 'package:get/get.dart' show GetPageRoute;
import 'package:material_ui/material_ui.dart';

/// iOS 27 Liquid Glass sliding capsule indicator for [TabBar].
///
/// Replaces the flat Material 3 underline with a luminous glass pill lens
/// featuring a crisp specular rim and soft ambient shadow.
class LiquidGlassTabIndicator extends Decoration {
  const LiquidGlassTabIndicator({
    required this.fillColor,
    required this.borderColor,
    required this.shadowColor,
    this.radius = 999.0,
    this.insets = const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
  });

  final Color fillColor;
  final Color borderColor;
  final Color shadowColor;
  final double radius;
  final EdgeInsets insets;

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) {
    return _LiquidGlassTabIndicatorPainter(this, onChanged);
  }
}

class _LiquidGlassTabIndicatorPainter extends BoxPainter {
  _LiquidGlassTabIndicatorPainter(this.decoration, super.onChanged);

  final LiquidGlassTabIndicator decoration;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final size = configuration.size;
    if (size == null || size.isEmpty) return;

    final rect = decoration.insets.deflateRect(offset & size);
    if (rect.width <= 2 || rect.height <= 2) return;

    final rrect = RRect.fromRectAndRadius(
      rect,
      Radius.circular(decoration.radius.clamp(0.0, rect.shortestSide / 2)),
    );

    // Clean Apple-style borderless translucent pill fill (no fake wireframe rim)
    final fillPaint = Paint()
      ..color = decoration.fillColor
      ..style = PaintingStyle.fill;
    canvas.drawRRect(rrect, fillPaint);

    if (decoration.borderColor.a > 0) {
      final borderPaint = Paint()
        ..color = decoration.borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5;
      canvas.drawRRect(rrect.deflate(0.25), borderPaint);
    }
  }
}

/// iOS 27 grouped inset section container for Settings, Mine, and form screens.
class LiquidGlassSection extends StatelessWidget {
  const LiquidGlassSection({
    super.key,
    required this.children,
    this.header,
    this.margin = const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
    this.borderRadius = const BorderRadius.all(Radius.circular(24)),
    this.showDividers = true,
  });

  final List<Widget> children;
  final String? header;
  final EdgeInsetsGeometry margin;
  final BorderRadius borderRadius;
  final bool showDividers;

  @override
  Widget build(BuildContext context) {
    final glass = LiquidGlassTheme.of(context);
    final colorScheme = ColorScheme.of(context);

    final List<Widget> items = [];
    for (int i = 0; i < children.length; i++) {
      items.add(children[i]);
      if (showDividers && i < children.length - 1) {
        items.add(
          Divider(
            height: 0.6,
            thickness: 0.6,
            indent: 16,
            endIndent: 16,
            color: glass.hairlineColor,
          ),
        );
      }
    }

    return Padding(
      padding: margin,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (header != null)
            Padding(
              padding: const EdgeInsets.only(left: 14, bottom: 6, top: 4),
              child: Text(
                header!,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: colorScheme.onSurfaceVariant,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          LiquidGlassCard(
            borderRadius: borderRadius,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: items,
            ),
          ),
        ],
      ),
    );
  }
}

/// Floating Liquid Glass action button replacing Material 3 boxed FABs.
class LiquidGlassFAB extends StatelessWidget {
  const LiquidGlassFAB({
    super.key,
    required this.onPressed,
    required this.child,
    this.tooltip,
    this.size = 52.0,
    this.isExtended = false,
    this.tintColor,
    this.variant = LiquidGlassVariant.prominent,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final String? tooltip;
  final double size;
  final bool isExtended;
  final Color? tintColor;
  final LiquidGlassVariant variant;

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    Widget fab = LiquidGlassSurface(
      variant: variant,
      isCapsule: true,
      width: isExtended ? null : size,
      height: size,
      padding: isExtended
          ? const EdgeInsets.symmetric(horizontal: 18, vertical: 12)
          : null,
      tintColor: tintColor ?? colorScheme.primary,
      showShadow: true,
      onTap: onPressed,
      child: Center(
        widthFactor: isExtended ? 1.0 : null,
        child: IconTheme.merge(
          data: IconThemeData(color: colorScheme.primary, size: 22),
          child: DefaultTextStyle.merge(
            style: TextStyle(
              color: colorScheme.onSurface,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
            child: child,
          ),
        ),
      ),
    );
    if (tooltip != null && tooltip!.isNotEmpty) {
      fab = Tooltip(message: tooltip!, child: fab);
    }
    return fab;
  }
}

/// Sleek iOS 27 luminous glass thumb for [Slider].
class LiquidGlassSliderThumbShape extends SliderComponentShape {
  const LiquidGlassSliderThumbShape({
    this.enabledThumbRadius = 11.0,
    this.disabledThumbRadius = 9.0,
  });

  final double enabledThumbRadius;
  final double disabledThumbRadius;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) {
    final r = isEnabled ? enabledThumbRadius : disabledThumbRadius;
    return Size.fromRadius(r);
  }

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    final r = isEnabledOrTween(enableAnimation);

    // Soft ambient shadow
    final shadowPaint = Paint()
      ..color = const Color(0x38000000)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    canvas.drawCircle(center + const Offset(0, 1.5), r, shadowPaint);

    // Translucent white liquid thumb
    final fillPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.96)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, r, fillPaint);

    // Subtle inner specular ring
    final rimPaint = Paint()
      ..color = const Color(0x22000000)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7;
    canvas.drawCircle(center, r - 0.35, rimPaint);
  }

  double isEnabledOrTween(Animation<double> enableAnimation) {
    return disabledThumbRadius +
        (enabledThumbRadius - disabledThumbRadius) * enableAnimation.value;
  }
}

/// Action entry for [showLiquidGlassContextMenu].
@immutable
class LiquidGlassMenuAction {
  const LiquidGlassMenuAction({
    required this.title,
    this.icon,
    required this.onTap,
    this.isDestructive = false,
  });

  final String title;
  final Widget? icon;
  final VoidCallback onTap;
  final bool isDestructive;
}

/// Presents an Apple iOS 26/27 floating `UIGlassEffect` context menu anchored
/// to [anchorRect] (e.g., a video card's `⋮` more button or toolbar menu).
Future<void> showLiquidGlassContextMenu({
  required BuildContext context,
  required Rect anchorRect,
  required List<LiquidGlassMenuAction> actions,
  double minWidth = 196.0,
  double maxWidth = 248.0,
}) async {
  if (actions.isEmpty) return;
  NativeIOSGlass.hapticSelection();

  final mq = MediaQuery.of(context);
  final screenSize = mq.size;
  final safePad = mq.padding;
  const edgeMargin = 12.0;
  const rowHeight = 44.0;
  final estHeight = (actions.length * rowHeight + 12.0).clamp(
    60.0,
    screenSize.height * 0.65,
  );
  final menuWidth = maxWidth.clamp(minWidth, screenSize.width - edgeMargin * 2);

  // Open below anchor if room permits; otherwise flip above anchor.
  final spaceBelow =
      screenSize.height - safePad.bottom - anchorRect.bottom - edgeMargin;
  final openAbove = spaceBelow < estHeight && anchorRect.top > spaceBelow;

  final double left = (anchorRect.right - menuWidth).clamp(
    edgeMargin,
    math.max(edgeMargin, screenSize.width - menuWidth - edgeMargin),
  );
  final double top = openAbove
      ? (anchorRect.top - estHeight - 6.0).clamp(
          safePad.top + edgeMargin,
          math.max(
            safePad.top + edgeMargin,
            screenSize.height - safePad.bottom - estHeight - edgeMargin,
          ),
        )
      : (anchorRect.bottom + 6.0).clamp(
          safePad.top + edgeMargin,
          math.max(
            safePad.top + edgeMargin,
            screenSize.height - safePad.bottom - estHeight - edgeMargin,
          ),
        );

  final alignX = ((anchorRect.center.dx - left) / menuWidth * 2.0 - 1.0).clamp(
    -1.0,
    1.0,
  );
  final scaleAlignment = Alignment(alignX, openAbove ? 1.0 : -1.0);

  VoidCallback? pendingAction;
  await Navigator.of(context, rootNavigator: true).push<void>(
    PageRouteBuilder<void>(
      opaque: false,
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.14),
      transitionDuration: const Duration(milliseconds: 240),
      reverseTransitionDuration: const Duration(milliseconds: 170),
      pageBuilder: (routeCtx, animation, _) {
        final glass = LiquidGlassTheme.of(routeCtx);
        final colorScheme = ColorScheme.of(routeCtx);
        return Stack(
          children: [
            Positioned(
              left: left,
              top: top,
              width: menuWidth,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: screenSize.height * 0.65,
                ),
                child: LiquidGlassSurface(
                  variant: LiquidGlassVariant.regular,
                  borderRadius: const BorderRadius.all(Radius.circular(20)),
                  enableBlur: true,
                  showShadow: true,
                  child: Material(
                    type: MaterialType.transparency,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (int i = 0; i < actions.length; i++) ...[
                            if (i > 0)
                              Divider(
                                height: 0.5,
                                thickness: 0.5,
                                indent: 14,
                                endIndent: 14,
                                color: glass.hairlineColor,
                              ),
                            InkWell(
                              onTap: () {
                                pendingAction = actions[i].onTap;
                                Navigator.of(routeCtx).pop();
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 11,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        actions[i].title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                          color: actions[i].isDestructive
                                              ? colorScheme.error
                                              : colorScheme.onSurface,
                                        ),
                                      ),
                                    ),
                                    if (actions[i].icon != null) ...[
                                      const SizedBox(width: 10),
                                      IconTheme.merge(
                                        data: IconThemeData(
                                          size: 17,
                                          color: actions[i].isDestructive
                                              ? colorScheme.error
                                              : colorScheme.onSurfaceVariant,
                                        ),
                                        child: actions[i].icon!,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
      transitionsBuilder: (routeCtx, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: LiquidGlassMotion.fluidCurve,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            alignment: scaleAlignment,
            scale: Tween<double>(begin: 0.84, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    ),
  );
  pendingAction?.call();
}

/// Tracks the exact global [Rect] of the last tapped video card so
/// [LiquidGlassZoomPageRoute] morphs directly out of that card's pixel bounds
/// (Apple iOS 26 App Store / MiniBili `UIViewController.Transition.zoom`) and
/// flies seamlessly back into it on dismiss.
abstract final class LiquidGlassZoomOrigin {
  static Rect? _pendingRect;
  static DateTime? _capturedAt;

  static void setFromContext(BuildContext context) {
    final renderObj = context.findRenderObject();
    if (renderObj is! RenderBox || !renderObj.hasSize) return;
    final topLeft = renderObj.localToGlobal(Offset.zero);
    if (!topLeft.dx.isFinite || !topLeft.dy.isFinite) return;
    final rect = topLeft & renderObj.size;
    if (rect.width <= 4 || rect.height <= 4) return;
    _pendingRect = rect;
    _capturedAt = DateTime.now();
  }

  static Rect? consumeRect() {
    final r = _pendingRect;
    final t = _capturedAt;
    _pendingRect = null;
    _capturedAt = null;
    if (r != null &&
        t != null &&
        DateTime.now().difference(t).inMilliseconds < 1500) {
      return r;
    }
    return null;
  }
}

/// Authentic critically-damped Apple UIKit `UISpringTimingParameters` curve
/// (mass: 1.0, stiffness: 210, damping: 29 — weighty ~520ms glide matching
/// iOS 18/26 `UIViewController.Transition.zoom`, never twitchy or rushed).
class _IOSSpringCurve extends Curve {
  _IOSSpringCurve({double stiffness = 210.0, double damping = 29.0})
    : _sim = SpringSimulation(
        SpringDescription(mass: 1.0, stiffness: stiffness, damping: damping),
        0.0,
        1.0,
        0.0,
      );

  final SpringSimulation _sim;

  @override
  double transformInternal(double t) {
    if (t <= 0.0) return 0.0;
    if (t >= 1.0) return 1.0;
    return _sim.x(t * 0.56).clamp(0.0, 1.0);
  }
}

final Curve _kIOSZoomOpenCurve = _IOSSpringCurve(stiffness: 205.0, damping: 29.0);
final Curve _kIOSZoomCloseCurve = _IOSSpringCurve(stiffness: 235.0, damping: 30.5);

/// Apple iOS 26 App Store / MiniBili-style matched-Rect zoom route extending
/// [GetPageRoute] with route-driven free-2D interactive zoom dismiss.
///
/// - Open: morphs with authentic ~520ms critically-damped iOS spring physics
///   from the exact tapped card's [Rect] (18pt rounded) to full screen while
///   subtly scaling the underlying Home page (`1.0 -> 0.945`).
/// - Interactive dismiss: directly drives this route's [AnimationController]
///   and live 2D [_dragOffset], so releasing past threshold pops continuously
///   from the finger's exact frame straight back into the source card with
///   **zero** snap-back jump.
class LiquidGlassZoomPageRoute<T> extends GetPageRoute<T> {
  LiquidGlassZoomPageRoute({
    required super.page,
    super.settings,
    super.routeName,
    Rect? originRect,
  }) : _originRect = originRect ?? LiquidGlassZoomOrigin.consumeRect();

  final Rect? _originRect;
  final ValueNotifier<Offset> _dragOffset = ValueNotifier<Offset>(Offset.zero);

  bool _interactiveDismissing = false;
  Offset _releaseOffset = Offset.zero;
  double _releaseProgress = 1.0;

  @override
  bool get opaque => false;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 520);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 440);

  @override
  DelegatedTransitionBuilder? get delegatedTransition =>
      (
        BuildContext context,
        Animation<double> animation,
        Animation<double> secondaryAnimation,
        bool allowSnapshotting,
        Widget? child,
      ) {
        if (child == null) return null;
        return AnimatedBuilder(
          animation: secondaryAnimation,
          builder: (context, child) {
            final t = Curves.easeOutCubic.transform(
              secondaryAnimation.value.clamp(0.0, 1.0),
            );
            final scale = 1.0 - 0.055 * t;
            return Transform.scale(
              scale: scale,
              alignment: Alignment.center,
              child: child,
            );
          },
          child: child,
        );
      };

  @override
  void dispose() {
    _dragOffset.dispose();
    super.dispose();
  }

  /// Begins interactive 2D zoom-dismiss, taking direct control of this route's
  /// transition [AnimationController].
  bool startInteractiveDismiss() {
    final nav = navigator;
    final ctrl = controller;
    if (nav == null || ctrl == null || !isCurrent || nav.userGestureInProgress) {
      return false;
    }
    _interactiveDismissing = true;
    _releaseProgress = 1.0;
    _releaseOffset = Offset.zero;
    _dragOffset.value = Offset.zero;
    nav.didStartUserGesture();
    return true;
  }

  /// Updates live 2D finger tracking during interactive zoom-dismiss.
  void updateInteractiveDismiss(Offset totalDrag, Size screenSize) {
    final ctrl = controller;
    if (!_interactiveDismissing || ctrl == null) return;
    final dist = totalDrag.distance;
    final norm = (dist / (screenSize.shortestSide * 0.95)).clamp(0.0, 1.0);
    // Shrink route progress smoothly down to ~0.58 while finger holds it
    ctrl.value = (1.0 - norm * 0.42).clamp(0.58, 1.0);
    // Gentle rubber-banded 2D offset following finger directly
    _dragOffset.value = Offset(
      totalDrag.dx * 0.58,
      totalDrag.dy * 0.62,
    );
  }

  /// Ends interactive 2D zoom-dismiss: either pops seamlessly from the current
  /// shrunk frame back into [_originRect], or springs smoothly back to full
  /// screen.
  void endInteractiveDismiss({
    required bool shouldDismiss,
    required Offset totalDrag,
  }) {
    final nav = navigator;
    final ctrl = controller;
    if (!_interactiveDismissing || nav == null || ctrl == null) return;

    _releaseProgress = ctrl.value.clamp(0.05, 1.0);
    _releaseOffset = _dragOffset.value;
    _interactiveDismissing = false;

    if (shouldDismiss) {
      NativeIOSGlass.hapticImpact('light');
      nav
        ..pop()
        ..didStopUserGesture();
    } else {
      final startOff = _dragOffset.value;
      final startVal = ctrl.value;
      void syncBack() {
        final denom = (1.0 - startVal).abs();
        final frac = denom > 0.001
            ? ((ctrl.value - startVal) / (1.0 - startVal)).clamp(0.0, 1.0)
            : 1.0;
        _dragOffset.value = Offset.lerp(startOff, Offset.zero, frac)!;
      }

      ctrl.addListener(syncBack);
      ctrl
          .animateTo(
            1.0,
            duration: const Duration(milliseconds: 380),
            curve: _kIOSZoomOpenCurve,
          )
          .whenComplete(() {
            ctrl.removeListener(syncBack);
            _dragOffset.value = Offset.zero;
            if (nav.userGestureInProgress) {
              nav.didStopUserGesture();
            }
          });
    }
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final screenSize = MediaQuery.sizeOf(context);
    final screenRect = Offset.zero & screenSize;
    final origin = _originRect ??
        Rect.fromCenter(
          center: screenRect.center,
          width: screenSize.width * 0.46,
          height: screenSize.height * 0.28,
        );

    return AnimatedBuilder(
      animation: Listenable.merge([animation, _dragOffset]),
      builder: (context, child) {
        final raw = animation.value.clamp(0.0, 1.0);
        final Rect rect;
        final double radius;
        final double opacity;
        final double scrimAlpha;

        if (_interactiveDismissing) {
          // 1) Interactive 2D drag in progress — direct 1:1 finger tracking
          final shrink = (1.0 - raw).clamp(0.0, 1.0);
          final dragScale = (1.0 - shrink * 0.44).clamp(0.72, 1.0);
          rect = Rect.fromCenter(
            center: screenRect.center + _dragOffset.value,
            width: screenSize.width * dragScale,
            height: screenSize.height * dragScale,
          );
          radius = (shrink * 95.0).clamp(0.0, 44.0);
          opacity = 1.0;
          scrimAlpha = 0.42 * raw;
        } else if (animation.status == AnimationStatus.reverse) {
          // 2) Reverse pop — seamlessly continues from released 2D frame into originRect
          final denom = _releaseProgress > 0.05 ? _releaseProgress : 1.0;
          final u = (raw / denom).clamp(0.0, 1.0);
          final t = 1.0 - _kIOSZoomCloseCurve.transform(1.0 - u);

          final startShrink = (1.0 - _releaseProgress).clamp(0.0, 1.0);
          final startScale = (1.0 - startShrink * 0.44).clamp(0.72, 1.0);
          final startRect = Rect.fromCenter(
            center: screenRect.center + _releaseOffset,
            width: screenSize.width * startScale,
            height: screenSize.height * startScale,
          );
          final startRadius = (startShrink * 95.0).clamp(0.0, 44.0);

          rect = Rect.lerp(origin, startRect, t)!;
          radius = lerpDouble(18.0, startRadius, t)!;
          opacity = (u * 2.2).clamp(0.0, 1.0);
          scrimAlpha = 0.42 * raw;
        } else if (raw >= 0.999) {
          // 3) Settled at full screen
          rect = screenRect;
          radius = 0.0;
          opacity = 1.0;
          scrimAlpha = 0.42;
        } else {
          // 4) Forward open — authentic ~520ms critically-damped iOS card-Rect spring
          final t = _kIOSZoomOpenCurve.transform(raw);
          rect = Rect.lerp(origin, screenRect, t)!;
          radius = lerpDouble(18.0, 0.0, t)!;
          opacity = (t * 2.4).clamp(0.0, 1.0);
          scrimAlpha = 0.42 * t;
        }

        final scale = (rect.width / screenSize.width).clamp(0.35, 1.0);

        // Single constant widget tree structure across ALL states so child
        // (VideoDetailPageV / MediaKit player) is NEVER unmounted or remounted.
        return Stack(
          fit: StackFit.expand,
          children: [
            IgnorePointer(
              child: ColoredBox(
                color: Colors.black.withValues(alpha: scrimAlpha),
              ),
            ),
            Positioned.fromRect(
              rect: rect,
              child: Opacity(
                opacity: opacity,
                child: ClipRRect(
                  borderRadius: BorderRadius.all(Radius.circular(radius)),
                  clipBehavior: radius > 0.5 ? Clip.antiAlias : Clip.none,
                  child: OverflowBox(
                    alignment: Alignment.topCenter,
                    minWidth: screenSize.width,
                    maxWidth: screenSize.width,
                    minHeight: screenSize.height,
                    maxHeight: screenSize.height,
                    child: Transform.scale(
                      scale: scale,
                      alignment: Alignment.topCenter,
                      child: child,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
      child: child,
    );
  }
}

/// Interactive App Store / MiniBili 3-way free-2D zoom-dismiss overlay:
/// Places 3 topmost transparent gesture-capture zones ABOVE [child] (just like
/// Flutter's own `_CupertinoBackGestureDetector`) so edge & top pull-down
/// swipes **always win the Gesture Arena** over inner `TabBarView`,
/// `ExtendedNestedScrollView`, and `PLVideoPlayer`, while taps on buttons
/// underneath pass straight through untouched:
/// - Left edge (`34pt`) swipe right -> free 2D zoom dismiss
/// - Right edge (`34pt`) swipe left -> free 2D zoom dismiss
/// - Top ambient nav bar center pull down -> free 2D zoom dismiss
class LiquidGlassDismissiblePage extends StatefulWidget {
  const LiquidGlassDismissiblePage({
    super.key,
    required this.child,
    required this.onDismiss,
    this.enabled = true,
    this.edgeWidth = 34.0,
    this.topPullBand = 112.0,
  });

  final Widget child;
  final VoidCallback onDismiss;
  final bool enabled;
  final double edgeWidth;
  final double topPullBand;

  @override
  State<LiquidGlassDismissiblePage> createState() =>
      _LiquidGlassDismissiblePageState();
}

enum _DismissAxis { none, leftEdge, rightEdge, topDown }

class _LiquidGlassDismissiblePageState
    extends State<LiquidGlassDismissiblePage> {
  _DismissAxis _axis = _DismissAxis.none;
  bool _routeDriving = false;
  Offset _totalDrag = Offset.zero;
  Size _screenSize = const Size(390, 844);
  LiquidGlassZoomPageRoute<dynamic>? _activeRoute;

  LiquidGlassZoomPageRoute<dynamic>? _findZoomRoute() {
    final route = ModalRoute.of(context);
    return route is LiquidGlassZoomPageRoute ? route : null;
  }

  void _startAxis(_DismissAxis axis) {
    if (!widget.enabled) return;
    _axis = axis;
    _totalDrag = Offset.zero;
    _activeRoute = _findZoomRoute();
    if (_activeRoute != null) {
      _routeDriving = _activeRoute!.startInteractiveDismiss();
    }
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (!_routeDriving || _axis == _DismissAxis.none) return;
    _totalDrag += event.delta;
    final Offset effectiveDrag = switch (_axis) {
      _DismissAxis.leftEdge => Offset(
        math.max(0.0, _totalDrag.dx),
        _totalDrag.dy,
      ),
      _DismissAxis.rightEdge => Offset(
        math.min(0.0, _totalDrag.dx),
        _totalDrag.dy,
      ),
      _DismissAxis.topDown => Offset(
        _totalDrag.dx,
        math.max(0.0, _totalDrag.dy),
      ),
      _DismissAxis.none => Offset.zero,
    };
    _activeRoute?.updateInteractiveDismiss(effectiveDrag, _screenSize);
  }

  void _endAxis(DragEndDetails details) {
    if (!_routeDriving) {
      _axis = _DismissAxis.none;
      _totalDrag = Offset.zero;
      return;
    }
    final v = details.velocity.pixelsPerSecond;
    final primaryDist = switch (_axis) {
      _DismissAxis.leftEdge => math.max(0.0, _totalDrag.dx),
      _DismissAxis.rightEdge => math.max(0.0, -_totalDrag.dx),
      _DismissAxis.topDown => math.max(0.0, _totalDrag.dy),
      _DismissAxis.none => 0.0,
    };
    final flingDismiss = switch (_axis) {
      _DismissAxis.leftEdge => v.dx > 260,
      _DismissAxis.rightEdge => v.dx < -260,
      _DismissAxis.topDown => v.dy > 260,
      _DismissAxis.none => false,
    };
    final shouldDismiss =
        primaryDist >= 64.0 || _totalDrag.distance >= 86.0 || flingDismiss;

    final route = _activeRoute;
    final drag = _totalDrag;
    _routeDriving = false;
    _axis = _DismissAxis.none;
    _totalDrag = Offset.zero;
    _activeRoute = null;

    if (route != null) {
      route.endInteractiveDismiss(
        shouldDismiss: shouldDismiss,
        totalDrag: drag,
      );
    } else if (shouldDismiss) {
      widget.onDismiss();
    }
  }

  void _cancelAxis() {
    if (_routeDriving && _activeRoute != null) {
      _activeRoute!.endInteractiveDismiss(
        shouldDismiss: false,
        totalDrag: _totalDrag,
      );
    }
    _routeDriving = false;
    _axis = _DismissAxis.none;
    _totalDrag = Offset.zero;
    _activeRoute = null;
  }

  @override
  Widget build(BuildContext context) {
    _screenSize = MediaQuery.sizeOf(context);
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerMove: _onPointerMove,
      child: Stack(
        fit: StackFit.expand,
        children: [
          widget.child,
          if (widget.enabled) ...[
            // Topmost left-edge swipe-right strip (starts below top nav bar so
            // it NEVER intercepts taps on the native UiKitView Back button)
            Positioned(
              left: 0,
              top: widget.topPullBand,
              bottom: 0,
              width: widget.edgeWidth,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onHorizontalDragStart: (_) => _startAxis(_DismissAxis.leftEdge),
                onHorizontalDragUpdate: (_) {},
                onHorizontalDragEnd: _endAxis,
                onHorizontalDragCancel: _cancelAxis,
              ),
            ),
            // Topmost right-edge swipe-left strip (starts below top nav bar so
            // it NEVER intercepts taps on native UiKitView Danmaku/More buttons)
            Positioned(
              right: 0,
              top: widget.topPullBand,
              bottom: 0,
              width: widget.edgeWidth,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onHorizontalDragStart: (_) =>
                    _startAxis(_DismissAxis.rightEdge),
                onHorizontalDragUpdate: (_) {},
                onHorizontalDragEnd: _endAxis,
                onHorizontalDragCancel: _cancelAxis,
              ),
            ),
            // Topmost top-bar pull-down strip (center band avoiding back & right glass orbs)
            Positioned(
              left: 60,
              right: 112,
              top: 0,
              height: widget.topPullBand,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onVerticalDragStart: (_) => _startAxis(_DismissAxis.topDown),
                onVerticalDragUpdate: (_) {},
                onVerticalDragEnd: _endAxis,
                onVerticalDragCancel: _cancelAxis,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
