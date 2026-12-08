import 'dart:math' as math;

import 'package:PiliPlus/common/style.dart';
import 'package:PiliPlus/common/widgets/glass/glass.dart';
import 'package:flutter/gestures.dart'
    show DeviceGestureSettings, VerticalDragGestureRecognizer;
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
          _VerticalDragGestureRecognizer(debugOwner: this)
            ..onStart = handleDragStart
            ..onUpdate = handleDragUpdate
            ..onEnd = _handleDragEnd
            ..onCancel = _handleDragCancel
            ..gestureSettings = const DeviceGestureSettings(touchSlop: 6.0)
            ..onlyAcceptDragOnThreshold = true;

  @override
  void dispose() {
    super.dispose();
    _verticalDragGestureRecognizer?.dispose();
    _verticalDragGestureRecognizer = null;
  }

  void _onPointerDown(PointerDownEvent event) {
    // Check drag zone in BottomSheet_'s LOCAL coordinates (0 = top edge of
    // sheet) instead of inside GestureRecognizer.isPointerAllowed where
    // coordinates can be global screen Y (which broke pull-down on iOS!).
    final effectiveDragH = NativeIOSGlass.isIOS
        ? math.max(widget.dragHeight, 108.0)
        : widget.dragHeight;
    if (event.localPosition.dy <= effectiveDragH) {
      verticalDragGestureRecognizer.addPointer(event);
    }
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

    Widget content = MediaQuery.removePadding(
      context: context,
      removeTop: true,
      child: widget.builder(context),
    );

    if (effectiveRadius != BorderRadius.zero) {
      final glass = LiquidGlassTheme.of(context);
      final spec = glass.regular;
      final sheetRadius = NativeIOSGlass.isIOS
          ? const BorderRadius.vertical(top: Radius.circular(28))
          : effectiveRadius;

      if (NativeIOSGlass.isIOS) {
        // Elevated Apple iOS 26 sheet surface (#FFFFFF Light / #1C1C1E Dark)
        // using standard ClipRRect (avoids Impeller ClipRSuperellipse narrow
        // horizontal strip corruption in nested scroll sheets) and clean 6pt
        // top clearance with zero clipped upward shadow so the rounded top
        // corners never pinch against the collapsed toolbar's straight edge.
        final sheetFill = glass.isDark
            ? const Color(0xFF1C1C1E)
            : Colors.white;
        final sheetRim = glass.isDark
            ? Colors.white.withValues(alpha: 0.12)
            : Colors.black.withValues(alpha: 0.08);
        const iosSheetRadius = BorderRadius.vertical(top: Radius.circular(24));
        content = Padding(
          padding: const EdgeInsets.only(top: 6),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: sheetFill,
              borderRadius: iosSheetRadius,
              border: Border(
                top: BorderSide(color: sheetRim, width: 0.5),
                left: BorderSide(color: sheetRim, width: 0.5),
                right: BorderSide(color: sheetRim, width: 0.5),
              ),
            ),
            child: ClipRRect(
              borderRadius: iosSheetRadius,
              child: content,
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
  _VerticalDragGestureRecognizer({super.debugOwner});
}
