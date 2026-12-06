import 'package:PiliPlus/common/widgets/dialog/simple_dialog_option.dart';
import 'package:PiliPlus/common/widgets/glass/glass.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

Future<bool> showConfirmDialog({
  required BuildContext context,
  required Widget title,
  Widget? content,
  // @Deprecated('use `bool result = await showConfirmDialog()` instead')
  VoidCallback? onConfirm,
}) async {
  // Use Apple's native iOS 26/27 Liquid Glass UIAlertController when title &
  // content are plain Text widgets, keeping full Flutter modal fallback for
  // rich custom widgets (TextFields, forms, etc.).
  if (NativeIOSGlass.isIOS &&
      title is Text &&
      title.data != null &&
      (content == null || (content is Text && content.data != null))) {
    final theme = Theme.of(context);
    final nativeResult = await NativeIOSGlass.showConfirmDialog(
      title: title.data!,
      message: content is Text ? content.data : null,
      isDark: theme.brightness == Brightness.dark,
      tintColor: theme.colorScheme.primary,
    );
    if (nativeResult != null) {
      if (nativeResult) {
        onConfirm?.call();
      }
      return nativeResult;
    }
  }

  if (!context.mounted) return false;
  return await showDialog<bool>(
        context: context,
        builder: (context) {
          final theme = Theme.of(context);
          final colorScheme = theme.colorScheme;
          final glass = LiquidGlassTheme.of(context);

          return Dialog(
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 28,
              vertical: 24,
            ),
            child: LiquidGlassModalContainer(
              variant: LiquidGlassVariant.regular,
              borderRadius: const BorderRadius.all(Radius.circular(26)),
              constraints: const BoxConstraints(minWidth: 280, maxWidth: 400),
              child: Material(
                type: MaterialType.transparency,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DefaultTextStyle(
                        style:
                            theme.dialogTheme.titleTextStyle ??
                            TextStyle(
                              fontSize: 17.5,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.2,
                              color: colorScheme.onSurface,
                            ),
                        child: title,
                      ),
                      if (content != null) ...[
                        const SizedBox(height: 12),
                        Flexible(
                          child: DefaultTextStyle(
                            style: TextStyle(
                              fontSize: 14.5,
                              color: colorScheme.onSurfaceVariant,
                              height: 1.45,
                            ),
                            child: content,
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        spacing: 10,
                        children: [
                          TextButton(
                            onPressed: Get.back,
                            style: TextButton.styleFrom(
                              shape: const StadiumBorder(),
                              backgroundColor: glass.isDark
                                  ? Colors.white.withValues(alpha: 0.08)
                                  : Colors.black.withValues(alpha: 0.05),
                              foregroundColor: colorScheme.onSurfaceVariant,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 10,
                              ),
                            ),
                            child: const Text(
                              '取消',
                              style: TextStyle(fontWeight: FontWeight.w500),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              Get.back(result: true);
                              onConfirm?.call();
                            },
                            style: TextButton.styleFrom(
                              shape: const StadiumBorder(),
                              backgroundColor: colorScheme.primary.withValues(
                                alpha: glass.isDark ? 0.24 : 0.14,
                              ),
                              foregroundColor: colorScheme.primary,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 10,
                              ),
                            ),
                            child: const Text(
                              '确认',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ) ??
      false;
}

Widget _statusItem({
  required BuildContext context,
  required bool enabled,
  required String text,
  required VoidCallback onTap,
}) {
  final colorScheme = ColorScheme.of(context);
  return DialogOption(
    onPressed: enabled ? onTap : null,
    child: Row(
      children: [
        Expanded(
          child: Text(
            '标记为 $text',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: enabled ? FontWeight.w500 : FontWeight.w600,
              color: enabled ? colorScheme.onSurface : colorScheme.primary,
            ),
          ),
        ),
        if (!enabled)
          Icon(
            Icons.check_rounded,
            size: 20,
            color: colorScheme.primary,
          ),
      ],
    ),
  );
}

void showPgcFollowDialog({
  required BuildContext context,
  required String type,
  required int followStatus,
  required ValueChanged<int> onUpdateStatus,
}) {
  showDialog(
    context: context,
    builder: (context) {
      final colorScheme = ColorScheme.of(context);
      final glass = LiquidGlassTheme.of(context);
      return Dialog(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 36, vertical: 24),
        child: LiquidGlassModalContainer(
          variant: LiquidGlassVariant.regular,
          borderRadius: const BorderRadius.all(Radius.circular(24)),
          constraints: const BoxConstraints(minWidth: 260, maxWidth: 340),
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ...const [
                  (followStatus: 3, title: '看过'),
                  (followStatus: 2, title: '在看'),
                  (followStatus: 1, title: '想看'),
                ].map(
                  (item) => _statusItem(
                    context: context,
                    enabled: followStatus != item.followStatus,
                    text: item.title,
                    onTap: () {
                      Get.back();
                      onUpdateStatus(item.followStatus);
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  child: Divider(
                    height: 0.6,
                    thickness: 0.6,
                    color: glass.hairlineColor,
                  ),
                ),
                DialogOption(
                  onPressed: () {
                    Get.back();
                    onUpdateStatus(-1);
                  },
                  child: Text(
                    '取消$type',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                      color: colorScheme.error,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
