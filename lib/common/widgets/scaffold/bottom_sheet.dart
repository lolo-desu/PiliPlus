import 'dart:ui' as ui;

import 'package:PiliPlus/common/style.dart';
import 'package:PiliPlus/common/widgets/glass/glass.dart';
import 'package:flutter/gestures.dart' show VerticalDragGestureRecognizer;
import 'package:material_ui/material_ui.dart';

const double kBottomSheetDragHeight = 45.0;

// ignore: camel_case_types
class BottomSheet_ extends BottomSheet {
  const BottomSheet_({
    super.key,
    super.animationController,
    super.enableDrag = true,
    super.onDragStart,
    super.onDragEnd,
    super.constraints,
    required super.onClosing,
    required super.builder,
    this.dragHeight = kBottomSheetDragHeight,
    this.enableBackdropBlur = true,
    this.borderRadius,
  });

  final double dragHeight;
  final bool enableBackdropBlur;
  final BorderRadius? borderRadius;

  @override
  BottomSheetState<BottomSheet_> createState() => _MiniBottomSheetState();
}

class _MiniBottomSheetState extends BottomSheetState<BottomSheet_> {
  _VerticalDragGestureRecognizer? _verticalDragGestureRecognizer;

  void _handleDragEnd(DragEndDetails details) {
    final ctr = widget.animationController;
    if (ctr == null || ctr.status == AnimationStatus.reverse) {
      return;
    }
    final velocity = details.velocity.pixelsPerSecond.dy;
    if (velocity > 320 || (velocity >= -150 && ctr.value < 0.75)) {
      if (ctr.value > 0.0) {
        ctr.fling(velocity: velocity > 320 ? -velocity / 400.0 : -1.5);
      }
      widget.onDragEnd?.call(details, isClosing: true);
      widget.onClosing();
    } else {
      handleDragEnd(details);
    }
  }

  void _handleDragCancel() {
    _handleDragEnd(DragEndDetails());
  }

  _VerticalDragGestureRecognizer get verticalDragGestureRecognizer =>
      _verticalDragGestureRecognizer ??=
          _VerticalDragGestureRecognizer(
              debugOwner: this,
              dragHeight: widget.dragHeight,
            )
            ..onStart = handleDragStart
            ..onUpdate = handleDragUpdate
            ..onEnd = _handleDragEnd
            ..onCancel = _handleDragCancel
            ..gestureSettings = MediaQuery.maybeGestureSettingsOf(context)
            ..onlyAcceptDragOnThreshold = true;

  @override
  void dispose() {
    super.dispose();
    _verticalDragGestureRecognizer?.dispose();
    _verticalDragGestureRecognizer = null;
  }

  void _onPointerDown(PointerDownEvent event) {
    verticalDragGestureRecognizer.addPointer(event);
  }

  @override
  Widget build(BuildContext context) {
    final bool useMaterial3 = Theme.of(context).useMaterial3;
    late final defaults = useMaterial3
        ? BottomSheetDefaultsM3(context)
        : const BottomSheetThemeData();
    late final bottomSheetTheme = Theme.of(context).bottomSheetTheme;
    final BoxConstraints? constraints =
        widget.constraints ??
        bottomSheetTheme.constraints ??
        defaults.constraints;

    final effectiveRadius =
        widget.borderRadius ??
        (widget.enableDrag ? Style.bottomSheetRadius : BorderRadius.zero);

    Widget content = widget.builder(context);

    if (effectiveRadius != BorderRadius.zero) {
      final glass = LiquidGlassTheme.of(context);
      final spec = glass.regular;
      final reduce = LiquidGlassTheme.shouldReduceTransparency(context);
      final sheetRadius = NativeIOSGlass.isIOS
          ? const BorderRadius.vertical(top: Radius.circular(32))
          : effectiveRadius;

      if (NativeIOSGlass.isIOS && widget.enableBackdropBlur && !reduce) {
        // Use clean Apple iOS 26 frosted sheet material instead of UIGlassEffect
        // (UIGlassEffect is meant for small floating controls and casts a
        // strong refractive edge halo/glow around large content sheets).
        final sheetFill = glass.isDark
            ? const Color(0xEC18181C)
            : const Color(0xF2F2F2F7);
        final sheetRim = glass.isDark
            ? Colors.white.withValues(alpha: 0.14)
            : Colors.black.withValues(alpha: 0.06);
        content = DecoratedBox(
          decoration: ShapeDecoration(
            shape: RoundedSuperellipseBorder(
              borderRadius: sheetRadius,
              side: BorderSide(color: sheetRim, width: 0.5),
            ),
            shadows: [
              BoxShadow(
                color: Colors.black.withValues(alpha: glass.isDark ? 0.36 : 0.12),
                blurRadius: 20,
                offset: const Offset(0, -4),
                spreadRadius: -4,
              ),
            ],
          ),
          child: ClipRSuperellipse(
            borderRadius: sheetRadius,
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 28, sigmaY: 28),
              child: ColoredBox(
                color: sheetFill,
                child: content,
              ),
            ),
          ),
        );
      } else {
        content = DecoratedBox(
          decoration: ShapeDecoration(
            shape: RoundedSuperellipseBorder(borderRadius: sheetRadius),
            shadows: [
              BoxShadow(
                color: spec.shadowColor,
                blurRadius: spec.shadowBlurRadius,
                offset: const Offset(0, -4),
                spreadRadius: -2,
              ),
            ],
          ),
          child: ClipRSuperellipse(
            borderRadius: sheetRadius,
            child: ColoredBox(
              color: glass.canvasColor,
              child: content,
            ),
          ),
        );
      }
    }

    Widget bottomSheet = KeyedSubtree(
      key: childKey,
      child: content,
    );

    if (constraints != null && constraints != const BoxConstraints()) {
      bottomSheet = Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1.0,
        child: ConstrainedBox(constraints: constraints, child: bottomSheet),
      );
    }

    if (widget.enableDrag) {
      return Listener(
        onPointerDown: _onPointerDown,
        child: bottomSheet,
      );
    }

    return bottomSheet;
  }
}

class _VerticalDragGestureRecognizer extends VerticalDragGestureRecognizer {
  _VerticalDragGestureRecognizer({
    super.debugOwner,
    this.dragHeight = kBottomSheetDragHeight,
  });

  final double dragHeight;

  @override
  bool isPointerAllowed(PointerEvent event) {
    return event.localPosition.dy < dragHeight &&
        super.isPointerAllowed(event as PointerDownEvent);
  }
}
