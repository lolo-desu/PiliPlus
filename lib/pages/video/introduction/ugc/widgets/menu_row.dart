import 'package:PiliPlus/common/widgets/glass/native_ios_glass.dart';
import 'package:PiliPlus/utils/feed_back.dart';
import 'package:material_ui/material_ui.dart';

class ActionRowLineItem extends StatelessWidget {
  const ActionRowLineItem({
    super.key,
    required this.selectStatus,
    this.onTap,
    this.text,
    this.iconData,
    this.icon,
  });
  final bool selectStatus;
  final VoidCallback? onTap;
  final String? text;
  final IconData? iconData;
  final Widget? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final isIOS = NativeIOSGlass.isIOS;
    final Color? fillColor = isIOS
        ? (selectStatus
              ? colorScheme.primary.withValues(alpha: isDark ? 0.30 : 0.16)
              : (isDark
                    ? Colors.white.withValues(alpha: 0.12)
                    : Colors.black.withValues(alpha: 0.06)))
        : (selectStatus ? colorScheme.secondaryContainer : null);
    final Color borderColor = isIOS
        ? (selectStatus
              ? colorScheme.primary.withValues(alpha: isDark ? 0.55 : 0.36)
              : (isDark
                    ? Colors.white.withValues(alpha: 0.24)
                    : Colors.black.withValues(alpha: 0.12)))
        : (selectStatus ? Colors.transparent : colorScheme.secondaryContainer);
    final Color fgColor = isIOS
        ? (selectStatus
              ? (isDark ? Colors.white : colorScheme.primary)
              : colorScheme.onSurface)
        : (selectStatus
              ? colorScheme.onSecondaryContainer
              : colorScheme.outline);

    return Material(
      color: fillColor,
      type: fillColor != null ? MaterialType.canvas : MaterialType.transparency,
      borderRadius: const BorderRadius.all(Radius.circular(30)),
      child: InkWell(
        borderRadius: const BorderRadius.all(Radius.circular(30)),
        onTap: () => {
          feedBack(),
          onTap?.call(),
        },
        child: Container(
          padding: const EdgeInsets.fromLTRB(13, 5.5, 13, 4.5),
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.all(Radius.circular(30)),
            border: Border.all(
              color: borderColor,
              width: isIOS ? 0.6 : 1.0,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (iconData != null)
                Icon(
                  iconData,
                  size: 13,
                  color: fgColor,
                )
              else
                ?icon,
              Text(
                text!,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selectStatus && isIOS ? FontWeight.w600 : null,
                  color: fgColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ActionIconItem extends StatelessWidget {
  const ActionIconItem({
    super.key,
    required this.tooltip,
    required this.onTap,
    required this.iconData,
  });

  final String tooltip;
  final VoidCallback onTap;
  final IconData iconData;

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    return Tooltip(
      message: tooltip,
      child: Material(
        type: .transparency,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => {
            feedBack(),
            onTap(),
          },
          child: Container(
            padding: const .all(5),
            decoration: BoxDecoration(
              shape: .circle,
              border: Border.all(color: colorScheme.secondaryContainer),
            ),
            child: Icon(
              iconData,
              size: 20,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}
