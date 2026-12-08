import 'package:PiliPlus/common/widgets/glass/glass.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoActivityIndicator;
import 'package:material_ui/material_ui.dart';

class CustomToast extends StatelessWidget {
  const CustomToast(this.msg, {super.key});

  final String msg;

  static double toastOpacity = Pref.defaultToastOp;

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    final pill = LiquidGlassPill(
      variant: LiquidGlassVariant.prominent,
      enableBlur: false,
      margin: .only(
        bottom: MediaQuery.viewPaddingOf(context).bottom + 30,
      ),
      padding: const .symmetric(horizontal: 18, vertical: 10),
      showShadow: true,
      child: Text(
        msg,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
          color: colorScheme.onSurface,
        ),
      ),
    );
    if (toastOpacity < 0.99) {
      return Opacity(
        opacity: toastOpacity.clamp(0.15, 1.0),
        child: pill,
      );
    }
    return pill;
  }
}

class LoadingWidget extends StatelessWidget {
  const LoadingWidget(this.msg, {super.key});

  /// loading msg
  final String msg;

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    return LiquidGlassModalContainer(
      variant: LiquidGlassVariant.prominent,
      borderRadius: const .all(.circular(22)),
      padding: const .symmetric(horizontal: 28, vertical: 22),
      child: Column(
        spacing: 14,
        mainAxisSize: .min,
        children: [
          CupertinoActivityIndicator(
            radius: 13,
            color: colorScheme.onSurface,
          ),
          Text(
            msg,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class NotifyWarning extends StatelessWidget {
  const NotifyWarning(this.msg, {super.key});

  final String msg;

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    const amber = Color(0xFFFF9F0A);
    return LiquidGlassModalContainer(
      variant: LiquidGlassVariant.prominent,
      borderRadius: const .all(.circular(20)),
      padding: const .symmetric(horizontal: 22, vertical: 14),
      child: Column(
        spacing: 8,
        mainAxisSize: .min,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: amber.withValues(alpha: 0.16),
            ),
            child: const Padding(
              padding: EdgeInsets.all(7),
              child: Icon(
                Icons.warning_amber_rounded,
                size: 22,
                color: amber,
              ),
            ),
          ),
          Text(
            msg,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
