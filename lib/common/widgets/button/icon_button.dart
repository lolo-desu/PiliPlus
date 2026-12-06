import 'package:PiliPlus/common/widgets/glass/glass.dart';
import 'package:material_ui/material_ui.dart';

Widget iconButton({
  BuildContext? context,
  String? tooltip,
  required Widget icon,
  required VoidCallback? onPressed,
  double size = 36,
  double? iconSize,
  Color? bgColor,
  Color? iconColor,
}) {
  return _LiquidGlassCircleIconButton(
    useFilledTint: context != null,
    tooltip: tooltip,
    icon: icon,
    onPressed: onPressed,
    size: size,
    iconSize: iconSize,
    bgColor: bgColor,
    iconColor: iconColor,
  );
}

class _LiquidGlassCircleIconButton extends StatefulWidget {
  const _LiquidGlassCircleIconButton({
    required this.useFilledTint,
    required this.icon,
    required this.onPressed,
    required this.size,
    this.tooltip,
    this.iconSize,
    this.bgColor,
    this.iconColor,
  });

  final bool useFilledTint;
  final String? tooltip;
  final Widget icon;
  final VoidCallback? onPressed;
  final double size;
  final double? iconSize;
  final Color? bgColor;
  final Color? iconColor;

  @override
  State<_LiquidGlassCircleIconButton> createState() =>
      _LiquidGlassCircleIconButtonState();
}

class _LiquidGlassCircleIconButtonState
    extends State<_LiquidGlassCircleIconButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    final glass = LiquidGlassTheme.of(context);
    final isEnabled = widget.onPressed != null;

    final Color? restingBg;
    final Color? borderColor;
    final Color foregroundColor;

    if (widget.useFilledTint) {
      restingBg = glass.pillActiveColor;
      borderColor = glass.pillActiveBorderColor.withValues(
        alpha: glass.isDark ? 0.24 : 0.72,
      );
      foregroundColor = widget.iconColor ?? colorScheme.primary;
    } else if (widget.bgColor != null) {
      restingBg = widget.bgColor;
      borderColor = glass.isDark
          ? Colors.white.withValues(alpha: 0.14)
          : Colors.black.withValues(alpha: 0.06);
      foregroundColor = widget.iconColor ?? colorScheme.onSurface;
    } else {
      restingBg = Colors.transparent;
      borderColor = null;
      foregroundColor = widget.iconColor ?? colorScheme.onSurfaceVariant;
    }

    final effectiveBg = _pressed
        ? Color.alphaBlend(glass.pressHighlightColor, restingBg!)
        : restingBg;

    Widget child = AnimatedScale(
      scale: _pressed ? 0.92 : 1.0,
      duration: LiquidGlassMotion.fast,
      curve: LiquidGlassMotion.springCurve,
      child: AnimatedContainer(
        duration: LiquidGlassMotion.fast,
        curve: LiquidGlassMotion.springCurve,
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: effectiveBg,
          border: borderColor != null
              ? Border.all(color: borderColor, width: 0.75)
              : null,
        ),
        alignment: Alignment.center,
        child: IconTheme.merge(
          data: IconThemeData(
            size: widget.iconSize ?? widget.size / 2,
            color: isEnabled
                ? foregroundColor
                : foregroundColor.withValues(alpha: 0.38),
          ),
          child: widget.icon,
        ),
      ),
    );

    child = MouseRegion(
      cursor: isEnabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: isEnabled
            ? (_) {
                if (!_pressed) setState(() => _pressed = true);
              }
            : null,
        onTapUp: isEnabled
            ? (_) {
                if (_pressed) setState(() => _pressed = false);
              }
            : null,
        onTapCancel: isEnabled
            ? () {
                if (_pressed) setState(() => _pressed = false);
              }
            : null,
        onTap: widget.onPressed,
        child: child,
      ),
    );

    if (widget.tooltip != null && widget.tooltip!.isNotEmpty) {
      child = Tooltip(message: widget.tooltip!, child: child);
    }

    return child;
  }
}
