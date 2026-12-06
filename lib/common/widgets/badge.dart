import 'package:PiliPlus/models/common/badge_type.dart';
import 'package:PiliPlus/utils/extension/string_ext.dart';
import 'package:PiliPlus/utils/extension/theme_ext.dart';
import 'package:material_ui/material_ui.dart';

class PBadge extends StatelessWidget {
  final String? text;

  final bool isStack;
  final double? top;
  final double? right;
  final double? bottom;
  final double? left;
  final EdgeInsets? padding;

  final PBadgeType type;
  final PBadgeSize size;

  final double fontSize;
  final bool isBold;
  final double? textScaleFactor;

  const PBadge({
    super.key,
    required this.text,
    this.top,
    this.right,
    this.bottom,
    this.left,
    this.type = PBadgeType.primary,
    this.size = PBadgeSize.medium,
    this.isStack = true,
    this.fontSize = 11,
    this.isBold = true,
    this.textScaleFactor,
    this.padding,
  });

  static const _capsuleRadius = BorderRadius.all(Radius.circular(999));

  @override
  Widget build(BuildContext context) {
    if (text.isNullOrEmpty) {
      return const SizedBox.shrink();
    }

    final colorScheme = ColorScheme.of(context);
    final isDark = colorScheme.isDark;

    final Color bgColor;
    final Color color;
    final Color borderColor;
    double borderWidth = 0.5;

    switch (type) {
      case PBadgeType.primary:
        bgColor = colorScheme.primary.withValues(alpha: 0.90);
        color = colorScheme.onPrimary;
        borderColor = Colors.white.withValues(alpha: 0.28);
      case PBadgeType.secondary:
        bgColor = colorScheme.secondaryContainer.withValues(
          alpha: isDark ? 0.62 : 0.72,
        );
        color = colorScheme.onSecondaryContainer;
        borderColor = isDark
            ? Colors.white.withValues(alpha: 0.14)
            : colorScheme.primary.withValues(alpha: 0.16);
      case PBadgeType.gray:
        bgColor = const Color(0x8A101116);
        color = Colors.white;
        borderColor = Colors.white.withValues(alpha: 0.22);
      case PBadgeType.error:
        if (isDark) {
          bgColor = colorScheme.errorContainer.withValues(alpha: 0.90);
          color = colorScheme.onErrorContainer;
        } else {
          bgColor = colorScheme.error.withValues(alpha: 0.90);
          color = colorScheme.onError;
        }
        borderColor = Colors.white.withValues(alpha: 0.22);
      case PBadgeType.line_primary:
        color = colorScheme.primary;
        bgColor = colorScheme.primary.withValues(alpha: isDark ? 0.14 : 0.08);
        borderColor = colorScheme.primary.withValues(alpha: 0.55);
        borderWidth = 0.7;
      case PBadgeType.line_secondary:
        color = colorScheme.secondary;
        bgColor = colorScheme.secondary.withValues(alpha: isDark ? 0.14 : 0.08);
        borderColor = colorScheme.secondary.withValues(alpha: 0.55);
        borderWidth = 0.7;
      case PBadgeType.free:
        bgColor = colorScheme.freeColor.withValues(alpha: 0.92);
        color = Colors.white;
        borderColor = Colors.white.withValues(alpha: 0.28);
      case PBadgeType.shop:
        bgColor = colorScheme.secondaryContainer.withValues(
          alpha: isDark ? 0.55 : 0.65,
        );
        color = colorScheme.onSurfaceVariant;
        borderColor = isDark
            ? Colors.white.withValues(alpha: 0.12)
            : Colors.black.withValues(alpha: 0.08);
    }

    final defPaddingStyle = size == .small
        ? const EdgeInsets.symmetric(vertical: 2, horizontal: 5)
        : const EdgeInsets.symmetric(vertical: 2.5, horizontal: 6);

    final Widget content = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: _capsuleRadius,
        color: bgColor,
        border: Border.all(color: borderColor, width: borderWidth),
      ),
      child: Padding(
        padding: padding ?? defPaddingStyle,
        child: Text(
          text!,
          textScaler: textScaleFactor != null
              ? .linear(textScaleFactor!)
              : null,
          style: TextStyle(
            height: 1,
            fontSize: fontSize,
            color: color,
            fontWeight: isBold ? FontWeight.w600 : null,
          ),
          strutStyle: StrutStyle(
            leading: 0,
            height: 1,
            fontSize: fontSize,
            fontWeight: isBold ? FontWeight.w600 : null,
          ),
        ),
      ),
    );
    if (isStack) {
      return Positioned(
        top: top,
        left: left,
        right: right,
        bottom: bottom,
        child: content,
      );
    } else {
      return content;
    }
  }
}
