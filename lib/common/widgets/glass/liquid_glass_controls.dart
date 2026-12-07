import 'dart:math' as math;

import 'package:PiliPlus/common/widgets/glass/liquid_glass_surface.dart';
import 'package:PiliPlus/common/widgets/glass/liquid_glass_theme.dart';
import 'package:PiliPlus/common/widgets/glass/native_ios_glass.dart';
import 'package:flutter/gestures.dart'
    show HorizontalDragGestureRecognizer, VerticalDragGestureRecognizer;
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

/// Tracks the screen-relative origin alignment of the last tapped video card
/// so [LiquidGlassZoomPageRoute] expands directly out of that card (App Store /
/// MiniBili iOS 26 zoom transition) and collapses back toward it on dismiss.
abstract final class LiquidGlassZoomOrigin {
  static Alignment? _pendingAlignment;
  static DateTime? _capturedAt;

  static void setFromContext(BuildContext context) {
    final renderObj = context.findRenderObject();
    if (renderObj is! RenderBox || !renderObj.hasSize) return;
    final screenSize = MediaQuery.sizeOf(context);
    if (screenSize.width <= 0 || screenSize.height <= 0) return;
    final center = renderObj.localToGlobal(
      Offset(renderObj.size.width / 2, renderObj.size.height / 2),
    );
    final ax = ((center.dx / screenSize.width) * 2.0 - 1.0).clamp(-0.9, 0.9);
    final ay = ((center.dy / screenSize.height) * 2.0 - 1.0).clamp(-0.9, 0.9);
    _pendingAlignment = Alignment(ax, ay);
    _capturedAt = DateTime.now();
  }

  static Alignment consumeAlignment() {
    final a = _pendingAlignment;
    final t = _capturedAt;
    _pendingAlignment = null;
    _capturedAt = null;
    if (a != null &&
        t != null &&
        DateTime.now().difference(t).inMilliseconds < 1500) {
      return a;
    }
    return Alignment.center;
  }
}

/// Apple iOS 26 App Store / MiniBili-style zoom-expand route extending
/// [GetPageRoute] so GetX `Get.arguments`, `RouterReportManager`,
/// `LocalHistoryEntry`, and `RouteAware` all behave 100% identically to
/// `Get.toNamed`, while keeping widget tree identity constant across the entire
/// transition (never unmounting or remounting the page child).
class LiquidGlassZoomPageRoute<T> extends GetPageRoute<T> {
  LiquidGlassZoomPageRoute({
    required super.page,
    super.settings,
    super.routeName,
    Alignment? originAlignment,
  }) : _originAlignment =
           originAlignment ?? LiquidGlassZoomOrigin.consumeAlignment();

  final Alignment _originAlignment;

  @override
  bool get opaque => false;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 340);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 260);

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final raw = animation.value.clamp(0.0, 1.0);
        final t = animation.status == AnimationStatus.reverse
            ? Curves.easeInCubic.transform(raw)
            : LiquidGlassMotion.fluidCurve.transform(raw);
        final scale = 0.56 + 0.44 * t;
        final radius = (1.0 - t) * 32.0;
        final opacity = (t * 2.4).clamp(0.0, 1.0);
        return Stack(
          fit: StackFit.expand,
          children: [
            IgnorePointer(
              child: ColoredBox(
                color: Colors.black.withValues(alpha: 0.36 * t),
              ),
            ),
            Opacity(
              opacity: opacity,
              child: Transform.scale(
                alignment: _originAlignment,
                scale: scale,
                child: ClipRRect(
                  borderRadius: BorderRadius.all(Radius.circular(radius)),
                  clipBehavior: radius > 0.5 ? Clip.antiAlias : Clip.none,
                  child: child,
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

/// Interactive App Store-style 3-way zoom-dismiss wrapper:
/// - Left edge swipe right
/// - Right edge swipe left
/// - Top center band pull down
class LiquidGlassDismissiblePage extends StatefulWidget {
  const LiquidGlassDismissiblePage({
    super.key,
    required this.child,
    required this.onDismiss,
    this.enabled = true,
    this.edgeWidth = 28.0,
    this.topPullBand = 120.0,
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

class _LiquidGlassDismissiblePageState extends State<LiquidGlassDismissiblePage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _resetController;
  HorizontalDragGestureRecognizer? _hRecognizer;
  VerticalDragGestureRecognizer? _vRecognizer;

  _DismissAxis _axis = _DismissAxis.none;
  double _progress = 0.0;
  Offset _offset = Offset.zero;
  double _startProgress = 0.0;
  Offset _startOffset = Offset.zero;
  double _screenWidth = 390.0;
  double _screenHeight = 844.0;

  @override
  void initState() {
    super.initState();
    _resetController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 240),
        )..addListener(() {
          final t = Curves.easeOutCubic.transform(_resetController.value);
          setState(() {
            _progress = _startProgress * (1.0 - t);
            _offset = Offset.lerp(_startOffset, Offset.zero, t)!;
          });
        });

    _hRecognizer = HorizontalDragGestureRecognizer(debugOwner: this)
      ..onUpdate = _onHorizontalUpdate
      ..onEnd = _onDragEnd
      ..onCancel = _onDragCancel;
    _vRecognizer = VerticalDragGestureRecognizer(debugOwner: this)
      ..onUpdate = _onVerticalUpdate
      ..onEnd = _onDragEnd
      ..onCancel = _onDragCancel;
  }

  @override
  void dispose() {
    _resetController.dispose();
    _hRecognizer?.dispose();
    _vRecognizer?.dispose();
    super.dispose();
  }

  void _onPointerDown(PointerDownEvent event) {
    if (!widget.enabled) return;
    final pos = event.position;
    if (pos.dx <= widget.edgeWidth) {
      _axis = _DismissAxis.leftEdge;
      _hRecognizer?.addPointer(event);
    } else if (pos.dx >= _screenWidth - widget.edgeWidth) {
      _axis = _DismissAxis.rightEdge;
      _hRecognizer?.addPointer(event);
    } else if (pos.dy <= widget.topPullBand &&
        pos.dx >= _screenWidth * 0.22 &&
        pos.dx <= _screenWidth * 0.78) {
      _axis = _DismissAxis.topDown;
      _vRecognizer?.addPointer(event);
    } else {
      _axis = _DismissAxis.none;
    }
  }

  void _onHorizontalUpdate(DragUpdateDetails details) {
    if (!widget.enabled) return;
    final dx = details.primaryDelta ?? 0.0;
    if (_axis == _DismissAxis.leftEdge) {
      final nextX = math.max(0.0, _offset.dx + dx);
      setState(() {
        _offset = Offset(nextX * 0.45, 0);
        _progress = (nextX / (_screenWidth * 0.65)).clamp(0.0, 1.0);
      });
    } else if (_axis == _DismissAxis.rightEdge) {
      final nextX = math.min(0.0, _offset.dx + dx);
      setState(() {
        _offset = Offset(nextX * 0.45, 0);
        _progress = (-nextX / (_screenWidth * 0.65)).clamp(0.0, 1.0);
      });
    }
  }

  void _onVerticalUpdate(DragUpdateDetails details) {
    if (!widget.enabled || _axis != _DismissAxis.topDown) return;
    final dy = details.primaryDelta ?? 0.0;
    final nextY = math.max(0.0, _offset.dy + dy);
    setState(() {
      _offset = Offset(0, nextY * 0.55);
      _progress = (nextY / (_screenHeight * 0.35)).clamp(0.0, 1.0);
    });
  }

  void _onDragEnd(DragEndDetails details) {
    if (_axis == _DismissAxis.none) return;
    final v = details.primaryVelocity ?? 0.0;
    final flingDismiss = switch (_axis) {
      _DismissAxis.leftEdge => v > 480,
      _DismissAxis.rightEdge => v < -480,
      _DismissAxis.topDown => v > 480,
      _DismissAxis.none => false,
    };
    _axis = _DismissAxis.none;
    if (_progress >= 0.28 || flingDismiss) {
      NativeIOSGlass.hapticImpact('light');
      widget.onDismiss();
    } else {
      _animateBack();
    }
  }

  void _onDragCancel() {
    _axis = _DismissAxis.none;
    if (_progress > 0) {
      _animateBack();
    }
  }

  void _animateBack() {
    _startProgress = _progress;
    _startOffset = _offset;
    _resetController.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    _screenWidth = size.width;
    _screenHeight = size.height;

    final scale = 1.0 - 0.16 * _progress;
    final radius = 34.0 * _progress;

    // Keep constant widget tree structure regardless of _progress so
    // starting or ending an interactive dismiss NEVER unmounts widget.child.
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _onPointerDown,
      child: Transform.translate(
        offset: _offset,
        child: Transform.scale(
          scale: scale,
          child: ClipRRect(
            borderRadius: BorderRadius.all(Radius.circular(radius)),
            clipBehavior: radius > 0.5 ? Clip.antiAlias : Clip.none,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
