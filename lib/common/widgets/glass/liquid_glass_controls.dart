import 'dart:async' show Completer;
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:PiliPlus/common/widgets/glass/liquid_glass_surface.dart';
import 'package:PiliPlus/common/widgets/glass/liquid_glass_theme.dart';
import 'package:PiliPlus/common/widgets/glass/native_ios_glass.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:get/get.dart' show GetPageRoute;
import 'package:material_ui/material_ui.dart';
import 'package:swift_transitions/swift_transitions.dart';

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

/// Apple iOS 26 matched-source zoom page route powered by `swift_transitions`
/// ([ZoomRouteTransitionMixin]) + [GetPageRoute].
///
/// Uses iOS 26/27 frame-measured spring physics (`kZoomPushSpring`,
/// `ZoomDismissPhysics.ios26`), GPU-only [ZoomTransitionLayer] matrix morphs,
/// superellipse display-corner interpolation, single-frame page snapshotting
/// (`snapshotDuringTransition: true`), and covered-page PlatformView-safe
/// snapshots so opening, interrupting, pinching, and dismissing run at locked
/// 120fps with zero layout thrash.
class LiquidGlassZoomPageRoute<T> extends GetPageRoute<T>
    with ZoomRouteTransitionMixin<T> {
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
               : LiquidGlassZoomOrigin.consume()),
       sourceTag = Object() {
    final key = _originData?.cardKey;
    if (key != null) {
      sourceTag = key;
      LiquidGlassZoomOrigin.activeHiddenCardKey.value = key;
    }
  }

  final LiquidGlassZoomOriginData? _originData;
  final ValueNotifier<bool> _isTransitioning = ValueNotifier<bool>(true);
  final Completer<void> _settledCompleter = Completer<void>();
  ValueListenable<bool>? _userGestureNotifier;

  @override
  Object sourceTag;

  LiquidGlassZoomOriginData? get zoomOrigin => _originData;

  /// Whether this zoom route is currently flying or being interactively dragged.
  ValueListenable<bool> get isTransitioning => _isTransitioning;

  /// Completes once the opening zoom spring finishes settling (or immediately
  /// if dismissed/disposed early), allowing heavy native player init and
  /// off-screen tab queries to run cleanly after the 120Hz flight without
  /// dropping frames.
  Future<void> get whenSettled => _settledCompleter.future;

  /// Controlled by [LiquidGlassDismissiblePage] to disable zoom dismiss in
  /// fullscreen landscape or when a nested bottom sheet is active.
  bool allowInteractiveDismiss = true;
  double topPullBand = 60.0;
  double Function()? videoBottomResolver;
  bool Function()? canPullDownFromBody;
  bool Function()? isBodySheetOpen;

  bool _shouldBeginInteractiveDismiss(ZoomInteractionContext ctx) {
    if (!allowInteractiveDismiss) return false;
    if (isBodySheetOpen?.call() ?? false) return false;
    if (ctx.gesture == ZoomGesture.pan) {
      final liveVideoBottom = videoBottomResolver?.call();
      if (liveVideoBottom != null) {
        final downY = ctx.location.dy;
        final inTopOrTabBar =
            downY <= topPullBand ||
            (downY >= liveVideoBottom && downY <= liveVideoBottom + 56.0);
        final inBody = downY > liveVideoBottom + 56.0;
        if (inBody) {
          return canPullDownFromBody?.call() ?? false;
        }
        return inTopOrTabBar;
      }
    }
    return true;
  }

  @override
  late final ZoomTransitionOptions options = ZoomTransitionOptions(
    dismissGestures: ZoomDismissGestures.all,
    backGestureRegion: BackGestureRegion.leadingEdge,
    dismissPhysics: ZoomDismissPhysics.ios26,
    dimmingColor: const Color(0x38000000),
    snapshotDuringTransition: true,
    interactiveDismissShouldBegin: _shouldBeginInteractiveDismiss,
  );

  @override
  void install() {
    super.install();
    animation?.addListener(_syncTransitionState);
    animation?.addStatusListener(_syncStatusState);
    _attachGestureNotifier();
  }

  void _attachGestureNotifier() {
    final notifier = navigator?.userGestureInProgressNotifier;
    if (notifier == _userGestureNotifier) return;
    _userGestureNotifier?.removeListener(_syncTransitionState);
    _userGestureNotifier = notifier;
    _userGestureNotifier?.addListener(_syncTransitionState);
  }

  void _completeSettled() {
    if (!_settledCompleter.isCompleted) {
      _settledCompleter.complete();
    }
  }

  void _syncTransitionState() {
    _attachGestureNotifier();
    final anim = animation;
    final gestureActive = _userGestureNotifier?.value ?? false;
    final settled =
        anim != null &&
        anim.status == AnimationStatus.completed &&
        !gestureActive;
    final transitioning = !settled;
    if (_isTransitioning.value != transitioning) {
      _isTransitioning.value = transitioning;
    }
    if (settled) {
      _completeSettled();
    }
    final key = _originData?.cardKey;
    if (key != null && anim?.status != AnimationStatus.dismissed) {
      if (LiquidGlassZoomOrigin.activeHiddenCardKey.value != key) {
        LiquidGlassZoomOrigin.activeHiddenCardKey.value = key;
      }
    }
  }

  void _syncStatusState(AnimationStatus status) {
    _syncTransitionState();
    if (status == AnimationStatus.completed ||
        status == AnimationStatus.dismissed) {
      _completeSettled();
    }
    final key = _originData?.cardKey;
    if (status == AnimationStatus.dismissed &&
        key != null &&
        LiquidGlassZoomOrigin.activeHiddenCardKey.value == key) {
      LiquidGlassZoomOrigin.activeHiddenCardKey.value = null;
    }
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return LiquidGlassRouteTransitionScope(
      isTransitioning: _isTransitioning,
      child: super.buildPage(context, animation, secondaryAnimation),
    );
  }

  @override
  void dispose() {
    _completeSettled();
    _userGestureNotifier?.removeListener(_syncTransitionState);
    _userGestureNotifier = null;
    animation?.removeListener(_syncTransitionState);
    animation?.removeStatusListener(_syncStatusState);
    final key = _originData?.cardKey;
    if (key != null &&
        LiquidGlassZoomOrigin.activeHiddenCardKey.value == key) {
      LiquidGlassZoomOrigin.activeHiddenCardKey.value = null;
    }
    _isTransitioning.dispose();
    super.dispose();
  }
}

/// Coordinates page-level interactive zoom-dismiss rules (fullscreen lock,
/// nested bottom sheet lock, video player / tab bar / scroll-top pan regions)
/// with the enclosing [LiquidGlassZoomPageRoute] (`swift_transitions`).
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

class _LiquidGlassDismissiblePageState
    extends State<LiquidGlassDismissiblePage> {
  LiquidGlassZoomPageRoute<dynamic>? _boundRoute;

  void _syncRoute() {
    final route = ModalRoute.of(context);
    final zoomRoute = route is LiquidGlassZoomPageRoute ? route : null;
    if (!identical(_boundRoute, zoomRoute)) {
      _clearRoute(_boundRoute);
      _boundRoute = zoomRoute;
    }
    if (zoomRoute != null) {
      zoomRoute
        ..allowInteractiveDismiss = widget.enabled
        ..topPullBand = widget.topPullBand
        ..videoBottomResolver =
            widget.videoBottomResolver ??
            (widget.videoBottom != null ? () => widget.videoBottom! : null)
        ..canPullDownFromBody = widget.canPullDownFromBody
        ..isBodySheetOpen = widget.isBodySheetOpen;
    }
  }

  void _clearRoute(LiquidGlassZoomPageRoute<dynamic>? route) {
    if (route == null) return;
    route
      ..allowInteractiveDismiss = true
      ..videoBottomResolver = null
      ..canPullDownFromBody = null
      ..isBodySheetOpen = null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncRoute();
  }

  @override
  void didUpdateWidget(LiquidGlassDismissiblePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncRoute();
  }

  @override
  void dispose() {
    _clearRoute(_boundRoute);
    _boundRoute = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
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
