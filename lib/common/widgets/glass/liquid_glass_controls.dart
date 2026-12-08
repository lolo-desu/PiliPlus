import 'dart:math' as math;
import 'dart:ui' show ImageFilter, lerpDouble;

import 'package:PiliPlus/common/widgets/badge.dart';
import 'package:PiliPlus/common/widgets/glass/liquid_glass_surface.dart';
import 'package:PiliPlus/common/widgets/glass/liquid_glass_theme.dart';
import 'package:PiliPlus/common/widgets/glass/native_ios_glass.dart';
import 'package:PiliPlus/common/widgets/stat/stat.dart';
import 'package:PiliPlus/models/common/badge_type.dart';
import 'package:PiliPlus/models/common/stat_type.dart';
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
    this.cardRectResolver,
    this.coverUrl,
    this.coverImageProvider,
    this.title,
    this.ownerName,
    this.pubdateText,
    this.durationText,
    this.viewCount,
    this.danmakuCount,
    this.badgeText,
    this.isFollowed = false,
    this.isHorizontalCard = false,
    this.coverAspectRatio = 16.0 / 10.0,
    this.cardRadius = 16.0,
    this.cardKey,
  });

  final Rect cardRect;
  final Rect? Function()? cardRectResolver;
  final String? coverUrl;
  final ImageProvider? coverImageProvider;
  final String? title;
  final String? ownerName;
  final String? pubdateText;
  final String? durationText;
  final dynamic viewCount;
  final dynamic danmakuCount;
  final String? badgeText;
  final bool isFollowed;
  final bool isHorizontalCard;
  final double coverAspectRatio;
  final double cardRadius;
  final Object? cardKey;

  /// Resolves the source card's live on-screen [Rect], or returns `null` if
  /// the source widget was unmounted or scrolled completely outside [viewport].
  Rect? resolveLiveRect([Rect? viewport]) {
    if (cardRectResolver == null) {
      if (viewport != null && !cardRect.overlaps(viewport)) return null;
      return cardRect;
    }
    final live = cardRectResolver!.call();
    if (live == null ||
        !live.left.isFinite ||
        !live.top.isFinite ||
        live.width <= 20 ||
        live.height <= 20) {
      return null;
    }
    if (viewport != null && !live.overlaps(viewport)) {
      return null;
    }
    return live;
  }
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
    String? ownerName,
    String? pubdateText,
    String? durationText,
    dynamic viewCount,
    dynamic danmakuCount,
    String? badgeText,
    bool isFollowed = false,
    bool isHorizontalCard = false,
    double coverAspectRatio = 16.0 / 10.0,
    double cardRadius = 16.0,
    Object? cardKey,
  }) {
    final renderObj = context.findRenderObject();
    if (renderObj is! RenderBox || !renderObj.hasSize) return null;
    final topLeft = renderObj.localToGlobal(Offset.zero);
    if (!topLeft.dx.isFinite || !topLeft.dy.isFinite) return null;
    final rect = topLeft & renderObj.size;
    if (rect.width <= 4 || rect.height <= 4) return null;

    Rect? resolveLive() {
      if (!context.mounted) return null;
      final ro = context.findRenderObject();
      if (ro is! RenderBox || !ro.hasSize || !ro.attached) return null;
      final tl = ro.localToGlobal(Offset.zero);
      if (!tl.dx.isFinite || !tl.dy.isFinite) return null;
      final r = tl & ro.size;
      return (r.width > 20 && r.height > 20) ? r : null;
    }

    final data = LiquidGlassZoomOriginData(
      cardRect: rect,
      cardRectResolver: resolveLive,
      coverUrl: coverUrl,
      coverImageProvider: coverImageProvider,
      title: title,
      ownerName: ownerName,
      pubdateText: pubdateText,
      durationText: durationText,
      viewCount: viewCount,
      danmakuCount: danmakuCount,
      badgeText: badgeText,
      isFollowed: isFollowed,
      isHorizontalCard: isHorizontalCard,
      coverAspectRatio: coverAspectRatio,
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
    String? ownerName,
    double coverAspectRatio = 16.0 / 10.0,
    double cardRadius = 16.0,
    Object? cardKey,
  }) {
    capture(
      context,
      coverUrl: coverUrl,
      coverImageProvider: coverImageProvider,
      title: title,
      ownerName: ownerName,
      coverAspectRatio: coverAspectRatio,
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

/// Apple iOS 26 `UIViewController.Transition.zoom` physical critically-damped
/// spring simulation with Frame-0 stall protection.
///
/// Unlike a sluggish Cubic bezier, a physical damped spring launches with
/// immediate explosive acceleration on Frame 1, glides fluidly through the
/// mid-flight morph, and settles asymptotically with zero hard stop.
/// Frame 0 always starts at `virtualTime = 0.0` and single cold-frame stalls
/// are capped to `32ms` so route mount / shader warmup never skips launch frames,
/// while 60/120Hz ProMotion frames run at exact real-time physics.
class _IOSZoomSpringSimulation extends Simulation {
  _IOSZoomSpringSimulation({
    required double start,
    required double end,
    required SpringDescription spring,
    double velocity = 0.0,
    this.maxDurationSec = 0.64,
  }) : _end = end,
       _inner = SpringSimulation(
         spring,
         start,
         end,
         velocity,
         tolerance: const Tolerance(distance: 0.0012, velocity: 0.008),
       );

  static const double _maxStepSec = 0.032;

  final double _end;
  final double maxDurationSec;
  final SpringSimulation _inner;

  double? _lastRealTime;
  double _virtualTime = 0.0;

  void _advance(double realTime) {
    if (_lastRealTime == null) {
      _lastRealTime = realTime;
      _virtualTime = 0.0;
      return;
    }
    final dt = realTime - _lastRealTime!;
    if (dt > 0) {
      _virtualTime += dt.clamp(0.0, _maxStepSec);
      _lastRealTime = realTime;
    }
  }

  @override
  double x(double time) {
    _advance(time);
    if (_virtualTime >= maxDurationSec || _inner.isDone(_virtualTime)) {
      return _end;
    }
    return _inner.x(_virtualTime).clamp(0.0, 1.0);
  }

  @override
  double dx(double time) {
    if (isDone(time)) return 0.0;
    return _inner.dx(_virtualTime);
  }

  @override
  bool isDone(double time) {
    _advance(time);
    return _virtualTime >= maxDurationSec || _inner.isDone(_virtualTime);
  }
}

/// Authentic Apple iOS 26 critically-damped fluid zoom springs
/// (matching iOS `UIViewController.Transition.zoom` response & zero overshoot).
final SpringDescription _kIOSZoomOpenSpring =
    SpringDescription.withDurationAndBounce(
      duration: const Duration(milliseconds: 410),
      bounce: 0.0,
    );
final SpringDescription _kIOSZoomCloseSpring =
    SpringDescription.withDurationAndBounce(
      duration: const Duration(milliseconds: 350),
      bounce: 0.0,
    );
final SpringDescription _kIOSZoomSnapBackSpring =
    SpringDescription.withDurationAndBounce(
      duration: const Duration(milliseconds: 320),
      bounce: 0.0,
    );

/// Apple iOS 26 App Store / MiniBili-style matched-Rect bidirectional zoom
/// route extending [GetPageRoute] with PlatformView-safe card <-> page morph
/// continuity and route-driven free-2D interactive zoom dismiss.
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
               : LiquidGlassZoomOrigin.consume()) {
    _liveOriginRect = _originData?.cardRect;
    final key = _originData?.cardKey;
    if (key != null) {
      LiquidGlassZoomOrigin.activeHiddenCardKey.value = key;
    }
  }

  final LiquidGlassZoomOriginData? _originData;
  Rect? _liveOriginRect;
  final ValueNotifier<Offset> _dragOffset = ValueNotifier<Offset>(Offset.zero);
  final ValueNotifier<bool> _isTransitioning = ValueNotifier<bool>(true);

  LiquidGlassZoomOriginData? get zoomOrigin => _originData;

  bool _interactiveDismissing = false;
  Offset _releaseOffset = Offset.zero;
  double _releaseProgress = 1.0;
  Rect? _lastVisualRect;
  double _lastVisualRadius = 0.0;
  Rect? _interruptBaseRect;
  double? _interruptBaseRadius;
  bool _userGestureStartedByRoute = false;

  @override
  bool get opaque => false;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 440);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 380);

  @override
  Simulation? createSimulation({required bool forward}) {
    if (forward) {
      final start = (controller?.value ?? 0.0).clamp(0.0, 1.0);
      return _IOSZoomSpringSimulation(
        start: start,
        end: 1.0,
        spring: _kIOSZoomOpenSpring,
        maxDurationSec: 0.62,
      );
    } else {
      _refreshLiveOriginRect();
      final start = (controller?.value ?? 1.0).clamp(0.0, 1.0);
      if (!_interactiveDismissing) {
        if (start >= 0.999) {
          _interruptBaseRect = null;
          _interruptBaseRadius = null;
          _releaseProgress = 1.0;
          _releaseOffset = Offset.zero;
        } else if (_interruptBaseRect == null) {
          // Programmatic Back / Get.back() tapped mid-open: smoothly reverse
          // from the exact current mid-flight card rect back to the slot!
          _interruptBaseRect = _lastVisualRect;
          _interruptBaseRadius = _lastVisualRadius;
          _releaseProgress = math.max(start, 0.05);
          _releaseOffset = Offset.zero;
        }
      }
      return _IOSZoomSpringSimulation(
        start: start,
        end: 0.0,
        spring: _kIOSZoomCloseSpring,
        maxDurationSec: 0.54,
      );
    }
  }

  Rect? _lastViewport;

  void _refreshLiveOriginRect() {
    if (_originData == null) {
      _liveOriginRect = null;
      return;
    }
    _liveOriginRect = _originData.resolveLiveRect(_lastViewport);
  }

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
    final key = _originData?.cardKey;
    if (key != null && controller?.status != AnimationStatus.dismissed) {
      if (LiquidGlassZoomOrigin.activeHiddenCardKey.value != key) {
        LiquidGlassZoomOrigin.activeHiddenCardKey.value = key;
      }
    }
  }

  void _syncStatusState(AnimationStatus status) {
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
    _interactiveDismissing = false;
    if (_userGestureStartedByRoute) {
      _userGestureStartedByRoute = false;
      final nav = navigator;
      if (nav != null && nav.userGestureInProgress) {
        nav.didStopUserGesture();
      }
    }
    controller?.removeListener(_syncTransitionState);
    controller?.removeStatusListener(_syncStatusState);
    final key = _originData?.cardKey;
    if (key != null &&
        LiquidGlassZoomOrigin.activeHiddenCardKey.value == key) {
      LiquidGlassZoomOrigin.activeHiddenCardKey.value = null;
    }
    _dragOffset.dispose();
    _isTransitioning.dispose();
    super.dispose();
  }

  /// Begins interactive 2D zoom-dismiss, taking direct control of this route's
  /// transition [AnimationController] — even mid-flight while opening!
  bool startInteractiveDismiss() {
    final nav = navigator;
    final ctrl = controller;
    if (_interactiveDismissing || nav == null || ctrl == null || !isCurrent) {
      return false;
    }
    final wasForward = ctrl.status == AnimationStatus.forward && ctrl.value < 0.98;
    if (ctrl.isAnimating) {
      ctrl.stop();
    }
    _refreshLiveOriginRect();
    _interactiveDismissing = true;
    _interruptBaseRect = wasForward ? _lastVisualRect : null;
    _interruptBaseRadius = wasForward ? _lastVisualRadius : null;
    _releaseProgress = ctrl.value.clamp(0.1, 1.0);
    _releaseOffset = _dragOffset.value;
    if (!_isTransitioning.value) {
      _isTransitioning.value = true;
    }
    if (!nav.userGestureInProgress) {
      nav.didStartUserGesture();
      _userGestureStartedByRoute = true;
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
    final baseVal = _interruptBaseRect != null ? _releaseProgress : 1.0;
    ctrl.value = (baseVal - norm * 0.66).clamp(0.28, 1.0);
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
    if (!_interactiveDismissing) return;

    _interactiveDismissing = false;
    if (nav == null || ctrl == null) {
      if (_userGestureStartedByRoute && nav != null && nav.userGestureInProgress) {
        _userGestureStartedByRoute = false;
        nav.didStopUserGesture();
      }
      return;
    }

    _refreshLiveOriginRect();
    _releaseProgress = ctrl.value.clamp(0.08, 1.0);
    _releaseOffset = _dragOffset.value;

    void stopUserGesture() {
      if (_userGestureStartedByRoute || nav.userGestureInProgress) {
        _userGestureStartedByRoute = false;
        if (nav.userGestureInProgress) {
          nav.didStopUserGesture();
        }
      }
    }

    if (shouldDismiss && isCurrent && nav.canPop()) {
      // Lock the exact current visual rect as reverse-pop start rect!
      _interruptBaseRect = _lastVisualRect;
      _interruptBaseRadius = _lastVisualRadius;
      if (ctrl.value < 0.08) {
        ctrl.value = 0.08;
      }
      NativeIOSGlass.hapticImpact('light');
      try {
        nav.pop();
      } finally {
        stopUserGesture();
      }
    } else {
      _interruptBaseRect = null;
      _interruptBaseRadius = null;
      final startOff = _dragOffset.value;
      final startVal = ctrl.value;
      void syncBack() {
        final denom = (1.0 - startVal).abs();
        final frac = denom > 0.001
            ? ((ctrl.value - startVal) / (1.0 - startVal)).clamp(0.0, 1.0)
            : 1.0;
        _dragOffset.value = Offset.lerp(startOff, Offset.zero, frac)!;
      }

      stopUserGesture();
      ctrl.addListener(syncBack);
      ctrl
          .animateWith(
            _IOSZoomSpringSimulation(
              start: startVal,
              end: 1.0,
              spring: _kIOSZoomSnapBackSpring,
              maxDurationSec: 0.48,
            ),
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
    // Mount VideoDetailPageV directly on Frame 0 so video URL, intro, related
    // list, and comments all start loading AT t = 0ms in parallel with the
    // 500ms opening zoom animation! _FrameCappedSimulation guarantees Frame 0
    // always starts cleanly at 0.0 and never skips frames.
    return super.buildPage(context, animation, secondaryAnimation);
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
    _lastViewport = screenRect;
    final hasValidOrigin =
        _originData != null &&
        _originData.coverImageProvider != null &&
        _liveOriginRect != null &&
        _liveOriginRect!.overlaps(screenRect);
    final origin = hasValidOrigin
        ? _liveOriginRect!
        : Rect.fromCenter(
            center: screenRect.center,
            width: screenSize.width * 0.86,
            height: screenSize.height * 0.86,
          );
    final cardRadius = hasValidOrigin ? _originData.cardRadius : 32.0;
    final isPortraitScreen = screenSize.height >= screenSize.width;
    // Matches VideoDetailPageV's pure ambient status bar height (padding.top)
    final topBarHeight = isPortraitScreen ? screenPadding.top : 0.0;
    final hasCardShell = hasValidOrigin;

    // Isolate the live VideoDetailPageV inside a RepaintBoundary so per-frame
    // GPU scale/clip during the 120Hz spring zoom NEVER forces full-subtree
    // repaints of the destination page.
    final scopedChild = RepaintBoundary(
      child: LiquidGlassRouteTransitionScope(
        isTransitioning: _isTransitioning,
        child: child,
      ),
    );

    return AnimatedBuilder(
      animation: Listenable.merge([animation, _dragOffset]),
      builder: (context, child) {
        final raw = animation.value.clamp(0.0, 1.0);
        final Rect rect;
        final double radius;
        final double scrimAlpha;
        final double yShiftFactor;
        final double cardOverlayOpacity;
        final double shadowWeight;
        double routeOpacity = 1.0;

        if (_interactiveDismissing) {
          // 1) Interactive 2D drag — crisp rounded playing sheet following finger
          //    (seamlessly handles both normal drag & mid-opening interruption!)
          if (_interruptBaseRect != null) {
            final base = _interruptBaseRect!;
            final dragDist = _dragOffset.value.distance;
            final extraShrink = (dragDist / (screenSize.shortestSide * 1.4))
                .clamp(0.0, 0.22);
            final w = (base.width * (1.0 - extraShrink)).clamp(
              hasValidOrigin ? origin.width : 80.0,
              screenSize.width,
            );
            final h = (base.height * (1.0 - extraShrink)).clamp(
              hasValidOrigin ? origin.height : 80.0,
              screenSize.height,
            );
            rect = Rect.fromCenter(
              center: base.center + _dragOffset.value,
              width: w,
              height: h,
            );
            radius = ((_interruptBaseRadius ?? 20.0) + extraShrink * 60.0)
                .clamp(cardRadius, 42.0);
            scrimAlpha = 0.48 * raw;
            yShiftFactor = 0.0;
            cardOverlayOpacity = 0.0;
            shadowWeight = raw.clamp(0.0, 1.0);
          } else {
            final shrink = (1.0 - raw).clamp(0.0, 1.0);
            final dragScale = (1.0 - shrink * 0.44).clamp(0.62, 1.0);
            rect = Rect.fromCenter(
              center: screenRect.center + _dragOffset.value,
              width: screenSize.width * dragScale,
              height: screenSize.height * dragScale,
            );
            radius = (shrink * 84.0).clamp(0.0, 42.0);
            scrimAlpha = 0.48 * raw;
            yShiftFactor = 0.0;
            cardOverlayOpacity = 0.0;
            shadowWeight = (shrink * 2.5).clamp(0.0, 1.0);
          }
        } else if (animation.status == AnimationStatus.reverse) {
          // 2) Reverse pop (already driven directly by _IOSZoomSpringSimulation):
          //    - WITH valid on-screen source card: fly seamlessly back into the
          //      EMPTY card slot, morphing into the exact rounded VideoCard.
          //    - WITHOUT return source (Apple iOS 26 design): shrink smoothly
          //      down to infinitesimal (1x1pt) and fade out cleanly!
          final denom = _releaseProgress > 0.05 ? _releaseProgress : 1.0;
          final t = (raw / denom).clamp(0.0, 1.0);

          final Rect startRect;
          final double startRadius;
          if (_interruptBaseRect != null) {
            startRect = _interruptBaseRect!;
            startRadius = _interruptBaseRadius ?? cardRadius;
          } else {
            final startShrink = (1.0 - _releaseProgress).clamp(0.0, 1.0);
            final startScale = (1.0 - startShrink * 0.44).clamp(0.62, 1.0);
            startRect = Rect.fromCenter(
              center: screenRect.center + _releaseOffset,
              width: screenSize.width * startScale,
              height: screenSize.height * startScale,
            );
            startRadius = (startShrink * 84.0).clamp(0.0, 42.0);
          }

          if (hasValidOrigin) {
            rect = Rect.lerp(origin, startRect, t)!;
            radius = lerpDouble(cardRadius, startRadius, t)!;
            scrimAlpha = 0.48 * t;
            yShiftFactor = 1.0 - t;
            cardOverlayOpacity = ((0.72 - t) / 0.48).clamp(0.0, 1.0);
            shadowWeight = Curves.easeInCubic.transform(t);
          } else {
            // Native iOS 26 source-less vanish: shrink continuously to
            // infinitesimal point while softly fading out!
            final vanishTarget = Rect.fromCenter(
              center: startRect.center,
              width: 1.0,
              height: 1.0,
            );
            rect = Rect.lerp(vanishTarget, startRect, t)!;
            radius = lerpDouble(48.0, math.max(startRadius, 24.0), t)!;
            scrimAlpha = 0.48 * t;
            yShiftFactor = 0.0;
            cardOverlayOpacity = 0.0;
            shadowWeight = Curves.easeInCubic.transform(t);
            routeOpacity = Curves.easeOutQuad.transform(t).clamp(0.0, 1.0);
          }
        } else if (raw >= 0.999) {
          // 3) Settled at full screen — zero clip, zero transform, native glass live
          _interruptBaseRect = null;
          _interruptBaseRadius = null;
          rect = screenRect;
          radius = 0.0;
          scrimAlpha = 0.48;
          yShiftFactor = 0.0;
          cardOverlayOpacity = 0.0;
          shadowWeight = 0.0;
        } else {
          // 4) Forward open (driven directly by _IOSZoomSpringSimulation):
          //    exact VideoCard lifts out of its empty slot with Apple iOS
          //    physical spring velocity and morphs continuously into the
          //    live-loading VideoDetailPage.
          final t = raw;
          rect = Rect.lerp(origin, screenRect, t)!;
          radius = lerpDouble(cardRadius, 0.0, t)!;
          scrimAlpha = 0.48 * t;
          yShiftFactor = hasValidOrigin ? (1.0 - t) : 0.0;
          cardOverlayOpacity = hasCardShell
              ? (1.0 - (t / 0.36)).clamp(0.0, 1.0)
              : 0.0;
          shadowWeight = math.sin(t * math.pi).clamp(0.0, 1.0);
          if (!hasValidOrigin) {
            routeOpacity = Curves.easeOut.transform(t).clamp(0.0, 1.0);
          }
        }

        _lastVisualRect = rect;
        _lastVisualRadius = radius;

        final isSettled =
            !_interactiveDismissing &&
            animation.status != AnimationStatus.reverse &&
            raw >= 0.999;
        final minScale = hasValidOrigin ? 0.25 : 0.005;
        final scale = isSettled
            ? 1.0
            : (rect.width / screenSize.width).clamp(minScale, 1.0);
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

        final Widget clippedBody = ClipRRect(
          borderRadius: BorderRadius.all(Radius.circular(radius)),
          clipBehavior: radius > 0.5 ? Clip.antiAlias : Clip.none,
          child: Stack(
            fit: StackFit.expand,
            children: [
              pageContent,
              if (cardOverlayOpacity > 0.005 && _originData != null)
                IgnorePointer(
                  child: Opacity(
                    opacity: cardOverlayOpacity,
                    child: _CardMorphShell(
                      origin: _originData,
                      radius: radius,
                    ),
                  ),
                ),
            ],
          ),
        );

        return RawGestureDetector(
          behavior: HitTestBehavior.translucent,
          gestures: <Type, GestureRecognizerFactory>{
            _ForwardInterruptGestureRecognizer:
                GestureRecognizerFactoryWithHandlers<
                  _ForwardInterruptGestureRecognizer
                >(
                  _ForwardInterruptGestureRecognizer.new,
                  (_ForwardInterruptGestureRecognizer r) {
                    r
                      ..canInterrupt = () {
                        final ctrl = controller;
                        return ctrl != null &&
                            ctrl.status == AnimationStatus.forward &&
                            ctrl.value > 0.04 &&
                            !_interactiveDismissing &&
                            isCurrent;
                      }
                      ..onStart = (Offset initialDelta) {
                        if (startInteractiveDismiss()) {
                          updateInteractiveDismiss(
                            Offset(
                              math.max(0.0, initialDelta.dx),
                              initialDelta.dy,
                            ),
                            screenSize,
                          );
                          return true;
                        }
                        return false;
                      }
                      ..onUpdate = (Offset totalDelta) {
                        updateInteractiveDismiss(
                          Offset(math.max(0.0, totalDelta.dx), totalDelta.dy),
                          screenSize,
                        );
                      }
                      ..onEnd = (Offset totalDelta, Velocity velocity) {
                        final vx = velocity.pixelsPerSecond.dx;
                        final shouldPop = totalDelta.dx > 36.0 || vx > 220.0;
                        endInteractiveDismiss(
                          shouldDismiss: shouldPop,
                          totalDrag: Offset(
                            math.max(0.0, totalDelta.dx),
                            totalDelta.dy,
                          ),
                        );
                      }
                      ..onCancel = () {
                        endInteractiveDismiss(
                          shouldDismiss: false,
                          totalDrag: _dragOffset.value,
                        );
                      };
                  },
                ),
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              IgnorePointer(
                child: ColoredBox(
                  color: Colors.black.withValues(alpha: scrimAlpha),
                ),
              ),
              Positioned.fromRect(
                rect: rect,
                child: routeOpacity < 0.999
                    ? Opacity(
                        opacity: routeOpacity,
                        child: isSettled || shadowWeight <= 0.005
                            ? clippedBody
                            : DecoratedBox(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.all(
                                    Radius.circular(radius),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.26 * shadowWeight,
                                      ),
                                      blurRadius: 24,
                                      spreadRadius: -4,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: clippedBody,
                              ),
                      )
                    : (isSettled || shadowWeight <= 0.005
                          ? clippedBody
                          : DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.all(
                                  Radius.circular(radius),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(
                                      alpha: 0.26 * shadowWeight,
                                    ),
                                    blurRadius: 24,
                                    spreadRadius: -4,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: clippedBody,
                            )),
              ),
            ],
          ),
        );
      },
      child: scopedChild,
    );
  }
}

/// Exact visual replica of the Home `VideoCardV` rendered at the card end of
/// both Card -> Page open and Page -> Card close morphs so the transition reads
/// unmistakably as the card itself transforming into/from the detail page.
class _CardMorphShell extends StatelessWidget {
  const _CardMorphShell({
    required this.origin,
    required this.radius,
  });

  final LiquidGlassZoomOriginData origin;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final glass = LiquidGlassTheme.of(context);
    final metaColor = theme.colorScheme.outline;

    if (origin.isHorizontalCard) {
      // Exact 1:1 visual replica of `VideoCardH` (Related videos / History /
      // Fav horizontal glass cards) so returning to a horizontal card slot
      // matches thumbnail, font size, margins, and translucent glass rim!
      final isIOS = NativeIOSGlass.isIOS;
      final reduce = LiquidGlassTheme.shouldReduceTransparency(context);
      final useTranslucent = isIOS && !reduce;
      final cardColor = useTranslucent
          ? (glass.isDark
                ? Colors.white.withValues(alpha: 0.085)
                : Colors.white.withValues(alpha: 0.74))
          : glass.cardColor;
      final cardSide = useTranslucent
          ? BorderSide(
              color: glass.isDark
                  ? Colors.white.withValues(alpha: 0.14)
                  : Colors.white.withValues(alpha: 0.88),
              width: 0.6,
            )
          : BorderSide.none;
      final titleFontSize = theme.textTheme.bodyMedium?.fontSize ?? 14.0;
      final hasStats =
          origin.viewCount != null || origin.danmakuCount != null;

      return Material(
        color: cardColor,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.all(Radius.circular(radius)),
          side: cardSide,
        ),
        clipBehavior: Clip.antiAlias,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final innerH = math.max(1.0, constraints.maxHeight - 12.0);
            final thumbW = math.min(
              constraints.maxWidth * 0.48,
              innerH * origin.coverAspectRatio,
            );
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(6, 6, 8, 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: math.max(1.0, thumbW),
                        height: innerH,
                        child: ClipRRect(
                          borderRadius: const BorderRadius.all(
                            Radius.circular(10),
                          ),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image(
                                image: origin.coverImageProvider!,
                                fit: BoxFit.cover,
                                gaplessPlayback: true,
                              ),
                              if (origin.durationText?.isNotEmpty == true)
                                PBadge(
                                  right: 6.0,
                                  bottom: 6.0,
                                  type: PBadgeType.gray,
                                  text: origin.durationText,
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      if (constraints.maxWidth - thumbW > 48)
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: origin.title?.isNotEmpty == true
                                    ? Text(
                                        origin.title!,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: titleFontSize,
                                          height: 1.42,
                                          letterSpacing: 0.3,
                                          color: theme.colorScheme.onSurface,
                                          decoration: TextDecoration.none,
                                        ),
                                      )
                                    : const SizedBox.shrink(),
                              ),
                              if ((origin.pubdateText?.isNotEmpty == true) ||
                                  (origin.ownerName?.isNotEmpty == true))
                                Text(
                                  '${origin.pubdateText ?? ''}${origin.ownerName ?? ''}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    height: 1,
                                    color: metaColor,
                                    decoration: TextDecoration.none,
                                  ),
                                ),
                              if (hasStats) ...[
                                const SizedBox(height: 3),
                                Row(
                                  spacing: 8,
                                  children: [
                                    if (origin.viewCount != null)
                                      StatWidget(
                                        type: StatType.play,
                                        value: origin.viewCount,
                                      ),
                                    if (origin.danmakuCount != null)
                                      StatWidget(
                                        type: StatType.danmaku,
                                        value: origin.danmakuCount,
                                      ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                Positioned(
                  bottom: 1,
                  right: 2,
                  width: 29,
                  height: 29,
                  child: Center(
                    child: Icon(
                      Icons.more_vert_outlined,
                      size: 17,
                      color: metaColor,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      );
    }

    final cardSurface = glass.cardColor;
    final titleStyle =
        (theme.textTheme.bodyMedium ?? const TextStyle(fontSize: 14)).copyWith(
          height: 1.38,
          color: theme.colorScheme.onSurface,
          decoration: TextDecoration.none,
        );
    final ownerFontSize = theme.textTheme.labelMedium?.fontSize ?? 12.0;

    return Material(
      color: cardSurface,
      shape: RoundedSuperellipseBorder(
        borderRadius: BorderRadius.all(Radius.circular(radius)),
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final coverH = math.min(
            constraints.maxHeight * 0.72,
            w / origin.coverAspectRatio,
          );
          final hasStats =
              origin.viewCount != null || origin.danmakuCount != null;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: w,
                    height: math.max(1.0, coverH),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image(
                          image: origin.coverImageProvider!,
                          fit: BoxFit.cover,
                          gaplessPlayback: true,
                        ),
                        if (origin.durationText?.isNotEmpty == true)
                          PBadge(
                            bottom: 6,
                            right: 7,
                            size: PBadgeSize.small,
                            type: PBadgeType.gray,
                            text: origin.durationText,
                          ),
                      ],
                    ),
                  ),
                  if (constraints.maxHeight - coverH > 26)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: origin.title?.isNotEmpty == true
                                  ? Text(
                                      origin.title!,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: titleStyle,
                                    )
                                  : const SizedBox.shrink(),
                            ),
                            if (hasStats)
                              Row(
                                children: [
                                  if (origin.viewCount != null)
                                    StatWidget(
                                      type: StatType.play,
                                      value: origin.viewCount,
                                    ),
                                  if (origin.danmakuCount != null) ...[
                                    const SizedBox(width: 4),
                                    StatWidget(
                                      type: StatType.danmaku,
                                      value: origin.danmakuCount,
                                    ),
                                  ],
                                ],
                              ),
                            Row(
                              spacing: 2,
                              children: [
                                if (origin.badgeText?.isNotEmpty == true)
                                  PBadge(
                                    text: origin.badgeText,
                                    isStack: false,
                                    size: PBadgeSize.small,
                                    type: PBadgeType.secondary,
                                  ),
                                if (origin.isFollowed)
                                  const PBadge(
                                    text: '已关注',
                                    isStack: false,
                                    size: PBadgeSize.small,
                                    type: PBadgeType.secondary,
                                  ),
                                if (origin.ownerName?.isNotEmpty == true)
                                  Expanded(
                                    child: Text(
                                      origin.ownerName!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        height: 1.5,
                                        fontSize: ownerFontSize,
                                        color: metaColor,
                                        decoration: TextDecoration.none,
                                      ),
                                    ),
                                  ),
                                const SizedBox(width: 10),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              if (constraints.maxHeight - coverH > 34)
                Positioned(
                  right: -3,
                  bottom: 0,
                  width: 29,
                  height: 29,
                  child: Center(
                    child: Icon(
                      Icons.more_vert_outlined,
                      size: 17,
                      color: metaColor,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Interactive App Store / MiniBili 4-way free-2D zoom-dismiss container using
/// a custom arena-winning [OneSequenceGestureRecognizer]:
/// - Left edge (`44pt`) swipe right -> 2D dismiss
/// - Right edge (`44pt`) swipe left -> 2D dismiss
/// - Tab 0 (`详情`/简介) body swipe right -> 2D dismiss
/// - Status bar, `详情 | 评论` toggle bar, or scrolled-to-top Tab 0 (`详情`)
///   pull down -> 2D dismiss (NEVER inside video player, NEVER on Comments tab,
///   and completely disabled while any `MiniScaffold` bottom sheet is open!)
class LiquidGlassDismissiblePage extends StatefulWidget {
  const LiquidGlassDismissiblePage({
    super.key,
    required this.child,
    required this.onDismiss,
    this.enabled = true,
    this.edgeWidth = 44.0,
    this.topPullBand = 60.0,
    this.videoBottom,
    this.videoBottomResolver,
    this.canSwipeRightFromBody,
    this.canPullDownFromBody,
    this.isBodySheetOpen,
  });

  final Widget child;
  final VoidCallback onDismiss;
  final bool enabled;
  final double edgeWidth;
  final double topPullBand;
  final double? videoBottom;
  final double Function()? videoBottomResolver;
  final bool Function()? canSwipeRightFromBody;
  final bool Function()? canPullDownFromBody;
  final bool Function()? isBodySheetOpen;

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
  void dispose() {
    _onGestureCancel();
    super.dispose();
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
                  ..videoBottomResolver = widget.videoBottomResolver
                  ..canSwipeRightFromBody = widget.canSwipeRightFromBody
                  ..canPullDownFromBody = widget.canPullDownFromBody
                  ..isBodySheetOpen = widget.isBodySheetOpen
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
  double topPullBand = 60.0;
  double videoBottom = 320.0;
  double Function()? videoBottomResolver;
  bool Function()? canSwipeRightFromBody;
  bool Function()? canPullDownFromBody;
  bool Function()? isBodySheetOpen;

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
    // Completely ignore touches while ANY MiniScaffold bottom sheet (评论详情,
    // 选集, 简介, AI总结) is open so sheet pull-down/swipe-back can NEVER be
    // hijacked to dismiss the underlying video page!
    if (isBodySheetOpen?.call() ?? false) return;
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

      if (isBodySheetOpen?.call() ?? false) {
        resolve(GestureDisposition.rejected);
        _reset();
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
      final liveVideoBottom = videoBottomResolver?.call() ?? videoBottom;
      final inLeftEdge = downX <= edgeWidth && downY >= statusBarTop * 0.5;
      final inRightEdge =
          downX >= screenSize.width - edgeWidth && downY >= statusBarTop * 0.5;
      final inTopBar = downY <= topPullBand;
      // Segmented tab bar ('详情 | 评论') directly below the video player
      final inTabBar =
          downY >= liveVideoBottom && downY <= liveVideoBottom + 56.0;
      final inBody = downY > liveVideoBottom + 56.0;

      // 1) Left-edge swipe right
      if (inLeftEdge && dx > 5.0 && absDx > absDy * 0.80) {
        _accept(_DismissAxis.leftEdge, delta);
        return;
      }

      // 2) Right-edge swipe left
      if (inRightEdge && dx < -5.0 && absDx > absDy * 0.80) {
        _accept(_DismissAxis.rightEdge, delta);
        return;
      }

      // 3) Pull down ONLY on status bar, '详情 | 评论' tab bar, or scrolled-to-top
      //    Tab 0 ('详情'/简介) body — NEVER inside video player, NEVER on Comments tab!
      final allowDown =
          inTopBar ||
          inTabBar ||
          (inBody && (canPullDownFromBody?.call() ?? false));
      if (allowDown && dy > 8.0 && absDy > absDx * 1.10) {
        _accept(_DismissAxis.topDown, delta);
        return;
      }

      // 4) Swipe right anywhere in Tab 0 ('详情') body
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

/// Deadlock-free route-level gesture recognizer for MiniBili / iOS 26
/// mid-opening left-edge swipe interruption.
///
/// Unlike a conditional-callback `GestureDetector` (whose `onPanEnd` can never
/// fire if it was `null` at `PointerDown`), this recognizer is mounted once at
/// the route root and unconditionally tracks `PointerMoveEvent`,
/// `PointerUpEvent`, `PointerCancelEvent`, `rejectGesture`, and `dispose`,
/// guaranteeing `endInteractiveDismiss` and `didStopUserGesture` ALWAYS run.
class _ForwardInterruptGestureRecognizer extends OneSequenceGestureRecognizer {
  static const double _edgeWidth = 56.0;

  bool Function()? canInterrupt;
  bool Function(Offset initialDelta)? onStart;
  void Function(Offset totalDelta)? onUpdate;
  void Function(Offset totalDelta, Velocity velocity)? onEnd;
  VoidCallback? onCancel;

  int? _activePointer;
  Offset _downPos = Offset.zero;
  Offset _lastDelta = Offset.zero;
  bool _accepted = false;
  VelocityTracker? _velocityTracker;

  @override
  String get debugDescription => 'zoom_forward_interrupt';

  @override
  void addAllowedPointer(PointerDownEvent event) {
    if (_activePointer != null) return;
    if (event.position.dx > _edgeWidth) return;
    if (!(canInterrupt?.call() ?? false)) return;

    _activePointer = event.pointer;
    _downPos = event.position;
    _lastDelta = Offset.zero;
    _accepted = false;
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
      _lastDelta = delta;

      if (_accepted) {
        onUpdate?.call(delta);
        return;
      }

      if (!(canInterrupt?.call() ?? false)) {
        resolve(GestureDisposition.rejected);
        _reset();
        return;
      }

      final dx = delta.dx;
      final dy = delta.dy;
      if (dx > 6.0 && dx.abs() > dy.abs() * 0.80) {
        final started = onStart?.call(delta) ?? false;
        if (started) {
          _accepted = true;
          resolve(GestureDisposition.accepted);
        } else {
          resolve(GestureDisposition.rejected);
          _reset();
        }
        return;
      }

      if (delta.distance > 18.0) {
        resolve(GestureDisposition.rejected);
        _reset();
      }
    } else if (event is PointerUpEvent) {
      if (_accepted) {
        final vel = _velocityTracker?.getVelocity() ?? Velocity.zero;
        final delta = _lastDelta;
        _reset();
        onEnd?.call(delta, vel);
      } else {
        resolve(GestureDisposition.rejected);
        _reset();
      }
    } else if (event is PointerCancelEvent) {
      final wasAccepted = _accepted;
      _reset();
      if (wasAccepted) {
        onCancel?.call();
      }
    }
  }

  @override
  void rejectGesture(int pointer) {
    if (pointer == _activePointer) {
      final wasAccepted = _accepted;
      _reset();
      if (wasAccepted) {
        onCancel?.call();
      }
    }
    super.rejectGesture(pointer);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {}

  @override
  void dispose() {
    if (_accepted) {
      _reset();
      onCancel?.call();
    } else {
      _reset();
    }
    super.dispose();
  }

  void _reset() {
    if (_activePointer != null) {
      stopTrackingPointer(_activePointer!);
    }
    _activePointer = null;
    _accepted = false;
    _lastDelta = Offset.zero;
    _velocityTracker = null;
  }
}

/// 120fps swipe-synchronized iOS 26 Liquid Glass segmented tab bar bound
/// directly to [TabController.animation].
///
/// Unlike UIKit's discrete `UISegmentedControl` (which only jumps *after* a
/// horizontal swipe settles), this glass capsule tracks `controller.animation`
/// continuously every frame so the translucent glass thumb glides 1:1 in sync
/// with left/right page swipes, while letting live YouTube Ambient Mode glow
/// and top-fading comments shine softly behind it.
class LiquidGlassSyncedSegmentedTabBar extends StatelessWidget {
  const LiquidGlassSyncedSegmentedTabBar({
    super.key,
    required this.labels,
    required this.controller,
    this.onTap,
    this.height = 36.0,
  });

  final List<String> labels;
  final TabController controller;
  final ValueChanged<int>? onTap;
  final double height;

  @override
  Widget build(BuildContext context) {
    final count = labels.length;
    if (count == 0) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isTransitioning = LiquidGlassRouteTransitionScope.isTransitioningOf(
      context,
    );
    final trackRadius = BorderRadius.circular(height / 2);
    final thumbRadius = BorderRadius.circular((height - 6) / 2);

    // Translucent Liquid Glass palette: lets live ambient video light & softly
    // dissolving comments shine through the capsule without muddying text.
    final trackFill = isDark
        ? Colors.white.withValues(alpha: 0.13)
        : Colors.white.withValues(alpha: 0.48);
    final trackBorder = isDark
        ? Colors.white.withValues(alpha: 0.18)
        : Colors.white.withValues(alpha: 0.65);
    final thumbFill = isDark
        ? Colors.white.withValues(alpha: 0.24)
        : Colors.white.withValues(alpha: 0.86);
    final thumbBorder = isDark
        ? Colors.white.withValues(alpha: 0.28)
        : Colors.white.withValues(alpha: 0.92);
    final activeTextColor = isDark ? Colors.white : const Color(0xFF111113);
    final inactiveTextColor = isDark
        ? Colors.white.withValues(alpha: 0.70)
        : const Color(0xFF1C1C1E).withValues(alpha: 0.66);

    final Widget content = LayoutBuilder(
      builder: (context, constraints) {
        final totalW = constraints.maxWidth;
        const inset = 3.0;
        final innerW = math.max(0.0, totalW - inset * 2);
        final segW = innerW / count;

        return AnimatedBuilder(
          animation: controller.animation ?? controller,
          builder: (context, _) {
            final animVal =
                (controller.animation?.value ?? controller.index.toDouble())
                    .clamp(0.0, (count - 1).toDouble());
            // Subtle iOS 26 liquid-droplet horizontal stretch while sliding
            // between segments (peaks mid-way at 0.5, exact 0.0 when settled).
            final fracPart = animVal - animVal.floorToDouble();
            final stretch = math.sin(fracPart * math.pi) * 6.0;
            final thumbW = math.min(innerW, segW + stretch);
            final thumbLeft =
                inset +
                (animVal * segW - stretch * 0.5).clamp(
                  0.0,
                  math.max(0.0, innerW - thumbW),
                );

            return Stack(
              children: [
                Positioned(
                  left: thumbLeft,
                  top: inset,
                  width: thumbW,
                  height: height - inset * 2,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: thumbFill,
                      borderRadius: thumbRadius,
                      border: Border.all(color: thumbBorder, width: 0.6),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: isDark ? 0.26 : 0.09,
                          ),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),
                Row(
                  children: [
                    for (int i = 0; i < count; i++)
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            NativeIOSGlass.hapticSelection();
                            if (controller.index != i) {
                              controller.animateTo(i);
                            }
                            onTap?.call(i);
                          },
                          child: Center(
                            child: Builder(
                              builder: (_) {
                                final proximity =
                                    (1.0 - (animVal - i).abs()).clamp(0.0, 1.0);
                                final textColor = Color.lerp(
                                  inactiveTextColor,
                                  activeTextColor,
                                  proximity,
                                )!;
                                return Text(
                                  labels[i],
                                  maxLines: 1,
                                  softWrap: false,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: proximity > 0.5
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                    color: textColor,
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );

    final Widget decorated = DecoratedBox(
      decoration: BoxDecoration(
        color: trackFill,
        borderRadius: trackRadius,
        border: Border.all(color: trackBorder, width: 0.6),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.06),
            blurRadius: 14,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: content,
    );

    return SizedBox(
      width: double.infinity,
      height: height,
      child: ClipRRect(
        borderRadius: trackRadius,
        child: isTransitioning
            ? decorated
            : BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: decorated,
              ),
      ),
    );
  }
}

/// Smooth C2-continuous top-edge alpha dissolve (`BlendMode.dstIn`) so
/// scrolling content glides behind a floating Liquid Glass tab capsule and
/// softly vanishes instead of hitting a sharp hard-clip edge.
///
/// IMPORTANT: Wrap ONLY pure-Flutter `CustomScrollView`s (never `UiKitView`s).
class LiquidGlassTopEdgeFade extends StatelessWidget {
  const LiquidGlassTopEdgeFade({
    super.key,
    required this.child,
    this.fadeStart = 10.0,
    this.fadeEnd = 52.0,
  });

  final Widget child;
  final double fadeStart;
  final double fadeEnd;

  static const _curveSteps = 8;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (Rect bounds) {
        final h = bounds.height;
        if (h <= 1.0) {
          return const LinearGradient(
            colors: [Colors.white, Colors.white],
          ).createShader(bounds);
        }
        final s0 = (fadeStart / h).clamp(0.0, 0.95);
        final s1 = (fadeEnd / h).clamp(s0 + 0.001, 1.0);
        final stops = <double>[0.0];
        final colors = <Color>[Colors.transparent];
        if (s0 > 0.0) {
          stops.add(s0);
          colors.add(Colors.transparent);
        }
        for (int i = 1; i <= _curveSteps; i++) {
          final u = i / _curveSteps;
          // C2-continuous raised cosine ramp 0.0 -> 1.0
          final alpha = 0.5 * (1.0 - math.cos(math.pi * u));
          stops.add(s0 + (s1 - s0) * u);
          colors.add(Colors.white.withValues(alpha: alpha));
        }
        if (s1 < 1.0) {
          stops.add(1.0);
          colors.add(Colors.white);
        }
        return LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: stops,
          colors: colors,
        ).createShader(bounds);
      },
      child: child,
    );
  }
}
