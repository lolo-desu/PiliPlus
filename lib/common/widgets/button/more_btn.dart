import 'package:PiliPlus/common/widgets/glass/glass.dart';
import 'package:material_ui/material_ui.dart';

Widget moreTextButton({
  String text = '查看更多',
  required VoidCallback onTap,
  EdgeInsets? padding,
  Color? color,
}) {
  return _LiquidGlassMoreButton(
    text: text,
    onTap: onTap,
    padding: padding,
    color: color,
  );
}

class _LiquidGlassMoreButton extends StatefulWidget {
  const _LiquidGlassMoreButton({
    required this.text,
    required this.onTap,
    this.padding,
    this.color,
  });

  final String text;
  final VoidCallback onTap;
  final EdgeInsets? padding;
  final Color? color;

  @override
  State<_LiquidGlassMoreButton> createState() => _LiquidGlassMoreButtonState();
}

class _LiquidGlassMoreButtonState extends State<_LiquidGlassMoreButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final glass = LiquidGlassTheme.of(context);
    final colorScheme = ColorScheme.of(context);
    final effectiveColor = widget.color ?? colorScheme.onSurfaceVariant;

    final restingFill = glass.isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.045);

    Widget child = AnimatedScale(
      scale: _pressed ? 0.94 : 1.0,
      duration: LiquidGlassMotion.fast,
      curve: LiquidGlassMotion.springCurve,
      child: AnimatedContainer(
        duration: LiquidGlassMotion.fast,
        curve: LiquidGlassMotion.springCurve,
        padding:
            widget.padding ??
            const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.all(Radius.circular(999)),
          color: _pressed
              ? Color.alphaBlend(glass.pressHighlightColor, restingFill)
              : restingFill,
          border: Border.all(color: glass.hairlineColor, width: 0.6),
        ),
        child: Text.rich(
          style: TextStyle(
            color: effectiveColor,
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            height: 1,
          ),
          strutStyle: const StrutStyle(leading: 0, height: 1),
          TextSpan(
            children: [
              TextSpan(text: widget.text),
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Icon(
                  size: 16,
                  color: effectiveColor,
                  Icons.chevron_right_rounded,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) {
          if (!_pressed) setState(() => _pressed = true);
        },
        onTapUp: (_) {
          if (_pressed) setState(() => _pressed = false);
        },
        onTapCancel: () {
          if (_pressed) setState(() => _pressed = false);
        },
        onTap: widget.onTap,
        child: child,
      ),
    );
  }
}
