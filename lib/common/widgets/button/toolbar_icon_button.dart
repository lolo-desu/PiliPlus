import 'package:PiliPlus/common/widgets/glass/glass.dart';
import 'package:material_ui/material_ui.dart';

class ToolbarIconButton extends StatefulWidget {
  final VoidCallback? onPressed;
  final Icon icon;
  final bool selected;
  final String? tooltip;

  const ToolbarIconButton({
    super.key,
    this.onPressed,
    required this.icon,
    required this.selected,
    this.tooltip,
  });

  @override
  State<ToolbarIconButton> createState() => _ToolbarIconButtonState();
}

class _ToolbarIconButtonState extends State<ToolbarIconButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    final glass = LiquidGlassTheme.of(context);
    final isEnabled = widget.onPressed != null;

    final restingBg = widget.selected
        ? glass.pillActiveColor
        : Colors.transparent;
    final effectiveBg = _pressed
        ? Color.alphaBlend(glass.pressHighlightColor, restingBg)
        : restingBg;

    final iconColor = widget.selected
        ? colorScheme.primary
        : colorScheme.onSurfaceVariant;

    Widget button = AnimatedScale(
      scale: _pressed ? 0.92 : 1.0,
      duration: LiquidGlassMotion.fast,
      curve: LiquidGlassMotion.springCurve,
      child: AnimatedContainer(
        duration: LiquidGlassMotion.fast,
        curve: LiquidGlassMotion.springCurve,
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: effectiveBg,
          border: widget.selected
              ? Border.all(
                  color: glass.pillActiveBorderColor.withValues(
                    alpha: glass.isDark ? 0.28 : 0.85,
                  ),
                  width: 0.75,
                )
              : null,
        ),
        alignment: Alignment.center,
        child: IconTheme.merge(
          data: IconThemeData(
            color: isEnabled ? iconColor : iconColor.withValues(alpha: 0.38),
          ),
          child: widget.icon,
        ),
      ),
    );

    button = MouseRegion(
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
        child: button,
      ),
    );

    if (widget.tooltip != null && widget.tooltip!.isNotEmpty) {
      button = Tooltip(message: widget.tooltip!, child: button);
    }

    return button;
  }
}
