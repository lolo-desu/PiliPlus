import 'package:PiliPlus/common/widgets/glass/glass.dart';
import 'package:PiliPlus/utils/platform_utils.dart';
import 'package:material_ui/material_ui.dart';

final EdgeInsets _padding = PlatformUtils.isMobile
    ? const .symmetric(horizontal: 14, vertical: 13)
    : const .symmetric(horizontal: 14, vertical: 10);

const _kOptionRadius = BorderRadius.all(Radius.circular(12));

class DialogOption extends StatelessWidget {
  const DialogOption({
    super.key,
    this.onPressed,
    this.child,
  });

  final VoidCallback? onPressed;

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final glass = LiquidGlassTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
      child: InkWell(
        onTap: onPressed,
        borderRadius: _kOptionRadius,
        splashFactory: NoSplash.splashFactory,
        highlightColor: glass.pressHighlightColor,
        hoverColor: glass.pressHighlightColor.withValues(alpha: 0.65),
        child: Padding(
          padding: _padding,
          child: child,
        ),
      ),
    );
  }
}
