import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:PiliPlus/common/widgets/glass/liquid_glass_surface.dart';
import 'package:PiliPlus/common/widgets/glass/liquid_glass_theme.dart';
import 'package:PiliPlus/common/widgets/glass/native_ios_glass.dart';
import 'package:flutter/gestures.dart'
    show
        GestureDisposition,
        OneSequenceGestureRecognizer,
        PointerCancelEvent,
        PointerDownEvent,
        PointerEvent,
        PointerMoveEvent,
        PointerUpEvent,
        VelocityTracker;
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
/// Snapshot of the tapped source card's screen geometry and metadata used by
/// [LiquidGlassZoomPageRoute] to morph the video card continuously into the
/// full-screen detail page and fly it straight back into its exact grid slot.
@immutable
class LiquidGlassZoomOriginData {
  const LiquidGlassZoomOriginData({
    required this.cardRect,
    this.coverUrl,
    this.coverImageProvider,
    this.title,
    this.cardRadius = 16.0,
    this.cardKey,
  });

  final Rect cardRect;
  final String? coverUrl;
  final ImageProvider? coverImageProvider;
  final String? title;
  final double cardRadius;
  final Object? cardKey;
}

/// Captures the screen-space [Rect] and metadata of the tapped video card so
/// [LiquidGlassZoomPageRoute] zooms directly out of the card
/// (Apple iOS 26 App Store / MiniBili `UIViewController.Transition.zoom`) and
/// flies seamlessly back into it on dismiss.
abstract final class LiquidGlassZoomOrigin {
  static LiquidGlassZoomOriginData? _pending;
  static DateTime? _capturedAt;

  /// Key of the card currently lifted off its feed into an active zoom route.
  /// Source card widgets listen to this to hide themselves seamlessly while
  /// lifted and reappear the instant the route lands back into their slot.
  static final ValueNotifier<Object?> activeHiddenCardKey =
      ValueNotifier<Object?>(null);

  static LiquidGlassZoomOriginData? capture(
    BuildContext context, {
    String? coverUrl,
    ImageProvider? coverImageProvider,
    String? title,
    double cardRadius = 16.0,
    Object? cardKey,
  }) {
    final renderObj = context.findRenderObject();
    if (renderObj is! RenderBox || !renderObj.hasSize) return null;
    final topLeft = renderObj.localToGlobal(Offset.zero);
    if (!topLeft.dx.isFinite || !topLeft.dy.isFinite) return null;
    final rect = topLeft & renderObj.size;
    if (rect.width <= 4 || rect.height <= 4) return null;
    final data = LiquidGlassZoomOriginData(
      cardRect: rect,
      coverUrl: coverUrl,
      coverImageProvider: coverImageProvider,
      title: title,
      cardRadius: cardRadius,
      cardKey: cardKey,
    );
    _pending = data;
    _capturedAt = DateTime.now();
    return data;
  }

  static void setFromContext(
    BuildContext context, {
    String? coverUrl,
    ImageProvider? coverImageProvider,
    String? title,
    double cardRadius = 16.0,
    Object? cardKey,
  }) {
    capture(
      context,
      coverUrl: coverUrl,
      coverImageProvider: coverImageProvider,
      title: title,
      cardRadius: cardRadius,
      cardKey: cardKey,
    );
  }

  static LiquidGlassZoomOriginData? consume() {
    final d = _pending;
    final t = _capturedAt;
    _pending = null;
    _capturedAt = null;
    if (d != null &&
        t != null &&
        DateTime.now().difference(t).inMilliseconds < 6000) {
      return d;
    }
    return null;
  }

  static Rect? consumeRect() => consume()?.cardRect;
}

/// Authentic critically-damped Apple UIKit `UISpringTimingParameters` curve
/// (mass: 1.0, stiffness: 210, damping: 29 — weighty ~500ms glide matching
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

final Curve _kIOSZoomOpenCurve = _IOSSpringCurve(stiffness: 185.0, damping: 27.5);
final Curve _kIOSZoomCloseCurve = _IOSSpringCurve(stiffness: 220.0, damping: 29.5);

/// Apple iOS 26 App Store / MiniBili-style matched-Rect zoom route extending
/// [GetPageRoute] with PlatformView-safe card-to-page continuity and
/// route-driven free-2D interactive zoom dismiss.
///
/// Key guarantees:
/// 1. **Zero PlatformView black blocks**: Broadcasts [LiquidGlassRouteTransitionScope]
///    whenever the route is opening, closing, or being dragged so native iOS
///    `UiKitView` glass chrome swaps cleanly to visually matched pure-Flutter
///    chrome (never applying `ClipRRect`/`Transform`/`Opacity` over live
///    `UIGlassEffect` backing stores). Home behind the route is NEVER scaled.
/// 2. **True card-becomes-page continuity**: Hides the tapped source card on
///    Home, shifts `VideoDetailPageV` upward by `topBarHeight * scale * (1 - t)`
///    so its cached cover image aligns pixel-for-pixel at `y = 0` inside the
///    card's rect at `t = 0`, and organically reveals the ambient top bar as the
///    card expands to full screen — with ZERO opaque/black flash.
/// 3. **Continuous 2D interactive dismiss**: Tracks finger 1:1 with responsive
///    shrink (`1.0 -> 0.58`) & rounded corners (`0 -> 42pt`) over the dimmed
///    Home feed, flying straight back into the source card slot on release.
class LiquidGlassZoomPageRoute<T> extends GetPageRoute<T> {
  LiquidGlassZoomPageRoute({
    required super.page,
    super.settings,
    super.routeName,
    Rect? originRect,
    LiquidGlassZoomOriginData? zoomOrigin,
  }) : _originData =
           zoomOrigin ??
           (originRect != null
               ? LiquidGlassZoomOriginData(cardRect: originRect)
               : LiquidGlassZoomOrigin.consume());

  final LiquidGlassZoomOriginData? _originData;
  final ValueNotifier<Offset> _dragOffset = ValueNotifier<Offset>(Offset.zero);
  final ValueNotifier<bool> _isTransitioning = ValueNotifier<bool>(true);
  late final ValueNotifier<bool> _heavyChildMounted = ValueNotifier<bool>(
    _originData?.coverImageProvider == null,
  );

  LiquidGlassZoomOriginData? get zoomOrigin => _originData;

  bool _interactiveDismissing = false;
  Offset _releaseOffset = Offset.zero;
  double _releaseProgress = 1.0;

  @override
  bool get opaque => false;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 560);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 450);

  @override
  AnimationController createAnimationController() {
    final ctrl = super.createAnimationController()
      ..addListener(_syncTransitionState)
      ..addStatusListener(_syncStatusState);
    return ctrl;
  }

  void _syncTransitionState() {
    final val = controller?.value ?? 0.0;
    final transitioning = _interactiveDismissing || val < 0.999;
    if (_isTransitioning.value != transitioning) {
      _isTransitioning.value = transitioning;
    }
    if (!_heavyChildMounted.value && val >= 0.96) {
      _heavyChildMounted.value = true;
    }
    final key = _originData?.cardKey;
    if (key != null) {
      if (val > 0.01) {
        if (LiquidGlassZoomOrigin.activeHiddenCardKey.value != key) {
          LiquidGlassZoomOrigin.activeHiddenCardKey.value = key;
        }
      } else if (LiquidGlassZoomOrigin.activeHiddenCardKey.value == key) {
        LiquidGlassZoomOrigin.activeHiddenCardKey.value = null;
      }
    }
  }

  void _syncStatusState(AnimationStatus status) {
    if (status == AnimationStatus.completed && !_heavyChildMounted.value) {
      _heavyChildMounted.value = true;
    }
    _syncTransitionState();
    final key = _originData?.cardKey;
    if (status == AnimationStatus.dismissed &&
        key != null &&
        LiquidGlassZoomOrigin.activeHiddenCardKey.value == key) {
      LiquidGlassZoomOrigin.activeHiddenCardKey.value = null;
    }
  }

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
        // Never apply Transform.scale to the underlying Home route (which hosts
        // live NativeIOSTabBar & NativeIOSGlassTabStrip UiKitViews). Instead,
        // detach Home via Offstage once fully covered (secondaryAnimation == 1)
        // and reveal it crisply the instant dismiss begins.
        return AnimatedBuilder(
          animation: secondaryAnimation,
          builder: (context, child) {
            final covered = secondaryAnimation.value >= 0.999;
            return Offstage(offstage: covered, child: child);
          },
          child: child,
        );
      };

  @override
  void dispose() {
    controller?.removeListener(_syncTransitionState);
    controller?.removeStatusListener(_syncStatusState);
    final key = _originData?.cardKey;
    if (key != null &&
        LiquidGlassZoomOrigin.activeHiddenCardKey.value == key) {
      LiquidGlassZoomOrigin.activeHiddenCardKey.value = null;
    }
    _dragOffset.dispose();
    _isTransitioning.dispose();
    _heavyChildMounted.dispose();
    super.dispose();
  }

  /// Begins interactive 2D zoom-dismiss, taking direct control of this route's
  /// transition [AnimationController].
  bool startInteractiveDismiss() {
    final nav = navigator;
    final ctrl = controller;
    if (nav == null || ctrl == null || !isCurrent) {
      return false;
    }
    if (ctrl.isAnimating) {
      ctrl.stop();
    }
    _interactiveDismissing = true;
    _releaseProgress = ctrl.value.clamp(0.1, 1.0);
    _releaseOffset = _dragOffset.value;
    if (!_isTransitioning.value) {
      _isTransitioning.value = true;
    }
    if (!nav.userGestureInProgress) {
      nav.didStartUserGesture();
    }
    return true;
  }

  /// Updates live 2D finger tracking during interactive zoom-dismiss.
  void updateInteractiveDismiss(Offset totalDrag, Size screenSize) {
    final ctrl = controller;
    if (!_interactiveDismissing || ctrl == null) return;
    final dist = totalDrag.distance;
    final norm = (dist / (screenSize.shortestSide * 0.78)).clamp(0.0, 1.0);
    // Shrink route progress responsively down to 0.34 while finger holds it
    ctrl.value = (1.0 - norm * 0.66).clamp(0.34, 1.0);
    // Centered Apple/MiniBili 2D finger tracking (keeps rounded sheet nicely
    // framed inside the viewport instead of pushing off the right edge)
    _dragOffset.value = Offset(
      totalDrag.dx * 0.60,
      totalDrag.dy * 0.66,
    );
  }

  /// Ends interactive 2D zoom-dismiss: either pops seamlessly from the current
  /// shrunk frame back into [_originData], or springs smoothly back to full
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
      nav.pop();
      if (nav.userGestureInProgress) {
        nav.didStopUserGesture();
      }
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

      if (nav.userGestureInProgress) {
        nav.didStopUserGesture();
      }
      ctrl.addListener(syncBack);
      ctrl
          .animateTo(
            1.0,
            duration: const Duration(milliseconds: 340),
            curve: _kIOSZoomOpenCurve,
          )
          .whenComplete(() {
            ctrl.removeListener(syncBack);
            if (!_interactiveDismissing) {
              _dragOffset.value = Offset.zero;
              _syncTransitionState();
            }
          });
    }
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    // Decouple heavy VideoDetailPageV/libmpv initialization from the 560ms
    // card-to-page zoom flight! During opening frames (t < 0.96), render an
    // ultra-light (< 0.5ms) pixel-matched morph shell using the card's
    // RAM-cached cover ImageProvider so ALL 30+ spring frames render smoothly
    // at 60/120fps with zero main-thread hitch or TV placeholder flash.
    // Once mounted at the end of the flight, the real VideoDetailPageV stays
    // mounted continuously across settled playback, 2D drag, and fly-back!
    final origin = _originData;
    if (origin?.coverImageProvider == null) {
      return super.buildPage(context, animation, secondaryAnimation);
    }
    return ValueListenableBuilder<bool>(
      valueListenable: _heavyChildMounted,
      builder: (context, mountedHeavy, _) {
        if (mountedHeavy) {
          return super.buildPage(context, animation, secondaryAnimation);
        }
        return _CardToVideoMorphPlaceholder(origin: origin!);
      },
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final screenSize = MediaQuery.sizeOf(context);
    final screenPadding = MediaQuery.paddingOf(context);
    final screenRect = Offset.zero & screenSize;
    final origin =
        _originData?.cardRect ??
        Rect.fromCenter(
          center: screenRect.center,
          width: screenSize.width * 0.46,
          height: screenSize.height * 0.28,
        );
    final cardRadius = _originData?.cardRadius ?? 16.0;
    final isPortraitScreen = screenSize.height >= screenSize.width;
    final topBarHeight = isPortraitScreen ? screenPadding.top + 48.0 : 0.0;

    final scopedChild = LiquidGlassRouteTransitionScope(
      isTransitioning: _isTransitioning,
      child: child,
    );

    return AnimatedBuilder(
      animation: Listenable.merge([animation, _dragOffset]),
      builder: (context, child) {
        final raw = animation.value.clamp(0.0, 1.0);
        final Rect rect;
        final double radius;
        final double scrimAlpha;
        final double yShiftFactor;
        final double containerOpacity;

        if (_interactiveDismissing) {
          // 1) Interactive 2D drag — crisp rounded playing sheet following finger
          final shrink = (1.0 - raw).clamp(0.0, 1.0);
          final dragScale = (1.0 - shrink * 0.44).clamp(0.64, 1.0);
          rect = Rect.fromCenter(
            center: screenRect.center + _dragOffset.value,
            width: screenSize.width * dragScale,
            height: screenSize.height * dragScale,
          );
          radius = (shrink * 84.0).clamp(0.0, 42.0);
          scrimAlpha = 0.46 * raw;
          yShiftFactor = 0.0;
          containerOpacity = 1.0;
        } else if (animation.status == AnimationStatus.reverse) {
          // 2) Reverse pop — continuously glides from finger-release frame right
          // back into the source card's exact slot & thumbnail rect.
          final denom = _releaseProgress > 0.05 ? _releaseProgress : 1.0;
          final u = (raw / denom).clamp(0.0, 1.0);
          final t = 1.0 - _kIOSZoomCloseCurve.transform(1.0 - u);

          final startShrink = (1.0 - _releaseProgress).clamp(0.0, 1.0);
          final startScale = (1.0 - startShrink * 0.44).clamp(0.64, 1.0);
          final startRect = Rect.fromCenter(
            center: screenRect.center + _releaseOffset,
            width: screenSize.width * startScale,
            height: screenSize.height * startScale,
          );
          final startRadius = (startShrink * 84.0).clamp(0.0, 42.0);

          rect = Rect.lerp(origin, startRect, t)!;
          radius = lerpDouble(cardRadius, startRadius, t)!;
          scrimAlpha = 0.46 * raw;
          yShiftFactor = 1.0 - t;
          // Only fade out in the very last 12% as it lands squarely onto the card
          containerOpacity = (u / 0.12).clamp(0.0, 1.0);
        } else if (raw >= 0.999) {
          // 3) Settled at full screen — zero clip, zero transform, native glass live
          rect = screenRect;
          radius = 0.0;
          scrimAlpha = 0.46;
          yShiftFactor = 0.0;
          containerOpacity = 1.0;
        } else {
          // 4) Forward open — continuous matched-Rect card-to-page morph
          final t = _kIOSZoomOpenCurve.transform(raw);
          rect = Rect.lerp(origin, screenRect, t)!;
          radius = lerpDouble(cardRadius, 0.0, t)!;
          scrimAlpha = 0.46 * t;
          yShiftFactor = 1.0 - t;
          containerOpacity = 1.0;
        }

        final isSettled =
            !_interactiveDismissing &&
            animation.status != AnimationStatus.reverse &&
            raw >= 0.999;
        final scale = isSettled
            ? 1.0
            : (rect.width / screenSize.width).clamp(0.25, 1.0);
        final yShift = isSettled ? 0.0 : -topBarHeight * scale * yShiftFactor;

        // Keep ONE constant widget tree shape across all states so child
        // (VideoDetailPageV / MediaKit player) is NEVER unmounted or remounted.
        final Widget pageContent = OverflowBox(
          alignment: Alignment.topCenter,
          minWidth: screenSize.width,
          maxWidth: screenSize.width,
          minHeight: screenSize.height,
          maxHeight: screenSize.height,
          child: Transform.translate(
            offset: Offset(0, yShift),
            child: Transform.scale(
              scale: scale,
              alignment: Alignment.topCenter,
              child: child,
            ),
          ),
        );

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
                opacity: containerOpacity,
                child: ClipRRect(
                  borderRadius: BorderRadius.all(Radius.circular(radius)),
                  clipBehavior: radius > 0.5 ? Clip.antiAlias : Clip.none,
                  child: pageContent,
                ),
              ),
            ),
          ],
        );
      },
      child: scopedChild,
    );
  }
}

/// Ultra-lightweight (< 0.5ms) geometry-matched placeholder rendered ONLY during
/// the 560ms opening zoom flight so heavy `VideoDetailPageV`/`libmpv` init never
/// blocks frame 0 of the card-to-page spring morph.
class _CardToVideoMorphPlaceholder extends StatelessWidget {
  const _CardToVideoMorphPlaceholder({required this.origin});

  final LiquidGlassZoomOriginData origin;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final padding = MediaQuery.paddingOf(context);
    final size = MediaQuery.sizeOf(context);
    final topBarH = padding.top + 48.0;
    final videoH = size.width * 9.0 / 16.0;
    final surface = isDark ? const Color(0xFF000000) : const Color(0xFFF2F2F7);
    final orbFill = isDark
        ? Colors.white.withValues(alpha: 0.14)
        : Colors.white.withValues(alpha: 0.72);
    final orbBorder = isDark
        ? Colors.white.withValues(alpha: 0.22)
        : Colors.black.withValues(alpha: 0.08);
    final iconColor = isDark ? Colors.white : const Color(0xFF1C1C1E);
    final trackColor = isDark
        ? Colors.white.withValues(alpha: 0.11)
        : Colors.black.withValues(alpha: 0.06);
    final pillColor = isDark
        ? Colors.white.withValues(alpha: 0.24)
        : Colors.white.withValues(alpha: 0.92);

    Widget glassOrb(IconData icon, {double iconSize = 20}) => Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: orbFill,
        shape: BoxShape.circle,
        border: Border.all(color: orbBorder, width: 0.6),
      ),
      child: Icon(icon, size: iconSize, color: iconColor),
    );

    return ColoredBox(
      color: surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top ambient header matching VideoDetailPageV's exact padding.top + 48
          SizedBox(
            height: topBarH,
            child: Stack(
              fit: StackFit.expand,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: isDark
                          ? const [Color(0xFF141418), Color(0xFF222028)]
                          : const [Color(0xFFEAECEF), Color(0xFFF2F2F7)],
                    ),
                  ),
                ),
                Positioned(
                  left: 14,
                  right: 14,
                  top: padding.top + 4,
                  height: 40,
                  child: Row(
                    children: [
                      glassOrb(Icons.chevron_left_rounded, iconSize: 26),
                      const Spacer(),
                      glassOrb(Icons.subtitles_outlined, iconSize: 19),
                      const SizedBox(width: 10),
                      glassOrb(Icons.more_horiz_rounded, iconSize: 22),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // 16:9 RAM-cached cover matching exact VideoDetailPageV player rect
          SizedBox(
            width: size.width,
            height: videoH,
            child: Image(
              image: origin.coverImageProvider!,
              fit: BoxFit.cover,
              gaplessPlayback: true,
            ),
          ),
          // Segmented control ('详情' | '评论') matching exact VideoDetailPageV height 48
          SizedBox(
            height: 48,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: trackColor,
                  borderRadius: BorderRadius.circular(17),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(2.5),
                  child: Row(
                    children: [
                      Expanded(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: pillColor,
                            borderRadius: BorderRadius.circular(14.5),
                          ),
                          child: Center(
                            child: Text(
                              '详情',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: iconColor,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            '评论',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                              color: iconColor.withValues(alpha: 0.72),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Video title smoothly visible right below the cover
          if (origin.title?.isNotEmpty == true)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Text(
                origin.title!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                  color: iconColor,
                  decoration: TextDecoration.none,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Interactive App Store / MiniBili 4-way free-2D zoom-dismiss container using
/// a custom arena-winning [OneSequenceGestureRecognizer] so zero pixels of
/// finger drag are ever discarded and edge/body/pull-down dismisses feel
/// effortless over inner `PLVideoPlayer`, `TabBarView`, and `NestedScrollView`:
/// - Left edge (`48pt`, full height below status bar) swipe right -> 2D dismiss
/// - Right edge (`48pt`, full height below status bar) swipe left -> 2D dismiss
/// - Tab 0 body (`canSwipeRightFromBody`) swipe right -> 2D dismiss
/// - Top ambient bar / center video player / scrolled-to-top body pull down -> 2D dismiss
class LiquidGlassDismissiblePage extends StatefulWidget {
  const LiquidGlassDismissiblePage({
    super.key,
    required this.child,
    required this.onDismiss,
    this.enabled = true,
    this.edgeWidth = 48.0,
    this.topPullBand = 112.0,
    this.videoBottom,
    this.canSwipeRightFromBody,
    this.canPullDownFromBody,
  });

  final Widget child;
  final VoidCallback onDismiss;
  final bool enabled;
  final double edgeWidth;
  final double topPullBand;
  final double? videoBottom;
  final bool Function()? canSwipeRightFromBody;
  final bool Function()? canPullDownFromBody;

  @override
  State<LiquidGlassDismissiblePage> createState() =>
      _LiquidGlassDismissiblePageState();
}

enum _DismissAxis { none, leftEdge, rightEdge, bodyRight, topDown }

class _LiquidGlassDismissiblePageState
    extends State<LiquidGlassDismissiblePage> {
  _DismissAxis _axis = _DismissAxis.none;
  bool _routeDriving = false;
  Offset _totalDrag = Offset.zero;
  Size _screenSize = const Size(390, 844);
  double _statusBarTop = 0.0;
  LiquidGlassZoomPageRoute<dynamic>? _activeRoute;

  LiquidGlassZoomPageRoute<dynamic>? _findZoomRoute() {
    final route = ModalRoute.of(context);
    return route is LiquidGlassZoomPageRoute ? route : null;
  }

  void _onGestureStart(_DismissAxis axis, Offset initialDelta) {
    if (!widget.enabled) return;
    _axis = axis;
    _totalDrag = initialDelta;
    _activeRoute = _findZoomRoute();
    if (_activeRoute != null) {
      _routeDriving = _activeRoute!.startInteractiveDismiss();
      if (_routeDriving) {
        _activeRoute!.updateInteractiveDismiss(
          _clampedDrag(_totalDrag),
          _screenSize,
        );
      }
    }
  }

  Offset _clampedDrag(Offset drag) => switch (_axis) {
    _DismissAxis.leftEdge || _DismissAxis.bodyRight => Offset(
      math.max(0.0, drag.dx),
      drag.dy,
    ),
    _DismissAxis.rightEdge => Offset(math.min(0.0, drag.dx), drag.dy),
    _DismissAxis.topDown => Offset(drag.dx, math.max(0.0, drag.dy)),
    _DismissAxis.none => Offset.zero,
  };

  void _onGestureUpdate(Offset totalDelta) {
    if (!_routeDriving || _axis == _DismissAxis.none) return;
    _totalDrag = totalDelta;
    _activeRoute?.updateInteractiveDismiss(
      _clampedDrag(_totalDrag),
      _screenSize,
    );
  }

  void _onGestureEnd(Velocity velocity) {
    if (!_routeDriving) {
      _axis = _DismissAxis.none;
      _totalDrag = Offset.zero;
      return;
    }
    final v = velocity.pixelsPerSecond;
    final primaryDist = switch (_axis) {
      _DismissAxis.leftEdge || _DismissAxis.bodyRight => math.max(
        0.0,
        _totalDrag.dx,
      ),
      _DismissAxis.rightEdge => math.max(0.0, -_totalDrag.dx),
      _DismissAxis.topDown => math.max(0.0, _totalDrag.dy),
      _DismissAxis.none => 0.0,
    };
    final flingDismiss = switch (_axis) {
      _DismissAxis.leftEdge || _DismissAxis.bodyRight => v.dx > 260,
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

  void _onGestureCancel() {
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
    _statusBarTop = MediaQuery.paddingOf(context).top;
    return RawGestureDetector(
      behavior: HitTestBehavior.translucent,
      gestures: <Type, GestureRecognizerFactory>{
        _ZoomDismissGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<_ZoomDismissGestureRecognizer>(
              _ZoomDismissGestureRecognizer.new,
              (_ZoomDismissGestureRecognizer r) {
                r
                  ..enabled = widget.enabled
                  ..screenSize = _screenSize
                  ..statusBarTop = _statusBarTop
                  ..edgeWidth = widget.edgeWidth
                  ..topPullBand = widget.topPullBand
                  ..videoBottom = widget.videoBottom ?? widget.topPullBand
                  ..canSwipeRightFromBody = widget.canSwipeRightFromBody
                  ..canPullDownFromBody = widget.canPullDownFromBody
                  ..onStart = _onGestureStart
                  ..onUpdate = _onGestureUpdate
                  ..onEnd = _onGestureEnd
                  ..onCancel = _onGestureCancel;
              },
            ),
      },
      child: widget.child,
    );
  }
}

class _ZoomDismissGestureRecognizer extends OneSequenceGestureRecognizer {
  bool enabled = true;
  Size screenSize = const Size(390, 844);
  double statusBarTop = 0.0;
  double edgeWidth = 48.0;
  double topPullBand = 112.0;
  double videoBottom = 320.0;
  bool Function()? canSwipeRightFromBody;
  bool Function()? canPullDownFromBody;

  void Function(_DismissAxis axis, Offset initialDelta)? onStart;
  void Function(Offset totalDelta)? onUpdate;
  void Function(Velocity velocity)? onEnd;
  VoidCallback? onCancel;

  int? _activePointer;
  Offset _downPos = Offset.zero;
  _DismissAxis _acceptedAxis = _DismissAxis.none;
  VelocityTracker? _velocityTracker;

  @override
  String get debugDescription => 'zoom_dismiss_2d';

  @override
  void addAllowedPointer(PointerDownEvent event) {
    if (!enabled || _activePointer != null) return;
    _activePointer = event.pointer;
    _downPos = event.position;
    _acceptedAxis = _DismissAxis.none;
    _velocityTracker = VelocityTracker.withKind(event.kind)
      ..addPosition(event.timeStamp, event.position);
    startTrackingPointer(event.pointer, event.transform);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event.pointer != _activePointer) return;

    if (event is PointerMoveEvent) {
      _velocityTracker?.addPosition(event.timeStamp, event.position);
      final delta = event.position - _downPos;

      if (_acceptedAxis != _DismissAxis.none) {
        onUpdate?.call(delta);
        return;
      }

      final dx = delta.dx;
      final dy = delta.dy;
      final absDx = dx.abs();
      final absDy = dy.abs();
      final dist = delta.distance;
      if (dist < 4.5) return;

      final downX = _downPos.dx;
      final downY = _downPos.dy;
      final inLeftEdge = downX <= edgeWidth && downY >= statusBarTop * 0.5;
      final inRightEdge =
          downX >= screenSize.width - edgeWidth && downY >= statusBarTop * 0.5;
      final inTopBar = downY <= topPullBand;
      final inCenterVideo =
          downY > topPullBand &&
          downY <= videoBottom &&
          downX >= screenSize.width * 0.18 &&
          downX <= screenSize.width * 0.82;
      final inBody = downY > videoBottom;

      // 1) Left-edge swipe right (ultra-responsive 5pt threshold — wins cleanly
      //    over PLVideoPlayer, TabBarView & child LongPressGestureRecognizers)
      if (inLeftEdge && dx > 5.0 && absDx > absDy * 0.80) {
        _accept(_DismissAxis.leftEdge, delta);
        return;
      }

      // 2) Right-edge swipe left
      if (inRightEdge && dx < -5.0 && absDx > absDy * 0.80) {
        _accept(_DismissAxis.rightEdge, delta);
        return;
      }

      // 3) Pull down on top ambient bar, center video player, or scrolled-to-top body
      final allowDown =
          inTopBar ||
          inCenterVideo ||
          (inBody && (canPullDownFromBody?.call() ?? false));
      if (allowDown && dy > 11.0 && absDy > absDx * 1.15) {
        _accept(_DismissAxis.topDown, delta);
        return;
      }

      // 4) Swipe right anywhere in Tab 0 (详情) body
      if (inBody &&
          (canSwipeRightFromBody?.call() ?? false) &&
          dx > 13.0 &&
          absDx > absDy * 1.25) {
        _accept(_DismissAxis.bodyRight, delta);
        return;
      }

      // Reject cleanly if user moved substantially in another direction
      // (e.g. scrolling up, seeking horizontally on video, brightness/volume)
      if (dist > 16.0) {
        resolve(GestureDisposition.rejected);
        _reset();
      }
    } else if (event is PointerUpEvent) {
      if (_acceptedAxis != _DismissAxis.none) {
        final vel = _velocityTracker?.getVelocity() ?? Velocity.zero;
        _reset();
        onEnd?.call(vel);
      } else {
        resolve(GestureDisposition.rejected);
        _reset();
      }
    } else if (event is PointerCancelEvent) {
      final wasAccepted = _acceptedAxis != _DismissAxis.none;
      _reset();
      if (wasAccepted) {
        onCancel?.call();
      }
    }
  }

  void _accept(_DismissAxis axis, Offset initialDelta) {
    _acceptedAxis = axis;
    resolve(GestureDisposition.accepted);
    onStart?.call(axis, initialDelta);
  }

  @override
  void rejectGesture(int pointer) {
    if (pointer == _activePointer) {
      final wasAccepted = _acceptedAxis != _DismissAxis.none;
      _reset();
      if (wasAccepted) {
        onCancel?.call();
      }
    }
    super.rejectGesture(pointer);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {}

  void _reset() {
    if (_activePointer != null) {
      stopTrackingPointer(_activePointer!);
    }
    _activePointer = null;
    _acceptedAxis = _DismissAxis.none;
    _velocityTracker = null;
  }
}
