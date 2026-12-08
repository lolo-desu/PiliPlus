import 'package:PiliPlus/common/widgets/glass/glass.dart';
import 'package:PiliPlus/common/widgets/loading_widget/http_error.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoActivityIndicator;
import 'package:material_ui/material_ui.dart';

const Widget m3eLoading = Center(child: _LiquidGlassLoadingPill());

const Widget linearLoading = SliverToBoxAdapter(
  child: _LiquidGlassLinearLoading(),
);

const Widget scrollableError = CustomScrollView(slivers: [HttpError()]);

Widget scrollErrorWidget({
  String? errMsg,
  VoidCallback? onReload,
  ScrollController? controller,
}) => CustomScrollView(
  controller: controller,
  slivers: [
    HttpError(
      errMsg: errMsg,
      onReload: onReload,
    ),
  ],
);

class _LiquidGlassLoadingPill extends StatelessWidget {
  const _LiquidGlassLoadingPill();

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    return LiquidGlassPill(
      variant: LiquidGlassVariant.regular,
      enableBlur: false,
      padding: const EdgeInsets.all(14),
      showShadow: true,
      child: CupertinoActivityIndicator(
        radius: 13,
        color: colorScheme.primary,
      ),
    );
  }
}

class _LiquidGlassLinearLoading extends StatelessWidget {
  const _LiquidGlassLinearLoading();

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    final isDark = colorScheme.brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(999)),
        child: LinearProgressIndicator(
          minHeight: 3,
          color: colorScheme.primary,
          backgroundColor: isDark
              ? Colors.white.withValues(alpha: 0.10)
              : Colors.black.withValues(alpha: 0.06),
        ),
      ),
    );
  }
}
