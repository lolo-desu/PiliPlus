import 'dart:ui' show ImageFilter;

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

  _VerticalDragGestureRecognizer get verticalDragGestureRecognizer =>
      _verticalDragGestureRecognizer ??=
          _VerticalDragGestureRecognizer(
              debugOwner: this,
              dragHeight: widget.dragHeight,
            )
            ..onStart = handleDragStart
            ..onUpdate = handleDragUpdate
            ..onEnd = handleDragEnd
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
      final shouldBlur = widget.enableBackdropBlur && !reduce;

      Widget sheetSurface = DecoratedBox(
        decoration: BoxDecoration(
          color: reduce ? spec.reducedFillColor : spec.fillColor,
        ),
        child: content,
      );

      if (shouldBlur) {
        sheetSurface = BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: spec.blurSigma,
            sigmaY: spec.blurSigma,
            tileMode: TileMode.clamp,
          ),
          child: sheetSurface,
        );
      }

      content = DecoratedBox(
        decoration: ShapeDecoration(
          shape: RoundedSuperellipseBorder(borderRadius: effectiveRadius),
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
          borderRadius: effectiveRadius,
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: ShapeDecoration(
              shape: RoundedSuperellipseBorder(
                borderRadius: effectiveRadius,
                side: BorderSide(
                  color: spec.rimHighlightColor.withValues(
                    alpha: glass.isDark ? 0.24 : 0.72,
                  ),
                  width: 0.85,
                ),
              ),
            ),
            child: sheetSurface,
          ),
        ),
      );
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
