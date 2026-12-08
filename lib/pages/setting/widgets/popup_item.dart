import 'package:PiliPlus/common/widgets/flutter/list_tile.dart';
import 'package:PiliPlus/common/widgets/glass/glass.dart';
import 'package:PiliPlus/models/common/enum_with_label.dart';
import 'package:PiliPlus/utils/platform_utils.dart';
import 'package:material_ui/material_ui.dart' hide ListTile;

typedef PopupMenuItemSelected<T> = void Function(
  T value,
  VoidCallback setState,
);

List<PopupMenuEntry<T>> enumItemBuilder<T extends EnumWithLabel>(
  Iterable<T> items,
) => items.map((e) => PopupMenuItem(value: e, child: Text(e.label))).toList();

enum DescPosType { subtitle, title, trailing }

class PopupListTile<T> extends StatefulWidget {
  const PopupListTile({
    super.key,
    this.dense,
    this.safeArea = true,
    this.enabled = true,
    this.leading,
    required this.title,
    this.descPosType = .subtitle,
    required this.value,
    required this.itemBuilder,
    required this.onSelected,
    this.titleStyle,
    this.descStyle,
  });

  final bool? dense;
  final bool safeArea;
  final bool enabled;
  final Widget? leading;
  final Widget title;

  final DescPosType descPosType;
  final ValueGetter<(T, String)> value;
  final PopupMenuItemBuilder<T> itemBuilder;
  final PopupMenuItemSelected<T> onSelected;
  final TextStyle? titleStyle;
  final TextStyle? descStyle;

  @override
  State<PopupListTile<T>> createState() => _PopupListTileState<T>();
}

class _PopupListTileState<T> extends State<PopupListTile<T>> {
  final _key = PlatformUtils.isDesktop ? null : GlobalKey();

  void _showButtonMenu(TapUpDetails details, T value) {
    if (NativeIOSGlass.isIOS) {
      final parentTheme = Theme.of(context);
      final entries = widget.itemBuilder(context);
      final popupItems = entries.whereType<PopupMenuItem<T>>().toList();
      if (popupItems.isNotEmpty) {
        NativeIOSGlass.hapticSelection();
        showDialog<T>(
          context: context,
          builder: (dialogContext) {
            final isDark = parentTheme.brightness == Brightness.dark;
            final colorScheme = parentTheme.colorScheme;
            return Theme(
              data: parentTheme,
              child: Dialog(
                backgroundColor: Colors.transparent,
                elevation: 0,
                child: LiquidGlassModalContainer(
                  borderRadius: const BorderRadius.all(Radius.circular(24)),
                  constraints: const BoxConstraints(
                    minWidth: 250,
                    maxWidth: 340,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 12,
                  ),
                  child: Material(
                    type: MaterialType.transparency,
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
                            child: DefaultTextStyle.merge(
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: colorScheme.onSurface,
                              ),
                              child: widget.title,
                            ),
                          ),
                          for (final item in popupItems)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 1.5),
                              child: Material(
                                color: item.value == value
                                    ? colorScheme.primary.withValues(
                                        alpha: isDark ? 0.24 : 0.14,
                                      )
                                    : Colors.transparent,
                                shape: const RoundedSuperellipseBorder(
                                  borderRadius: BorderRadius.all(
                                    Radius.circular(14),
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: InkWell(
                                  onTap: item.enabled
                                      ? () {
                                          NativeIOSGlass.hapticSelection();
                                          Navigator.of(dialogContext)
                                              .pop(item.value);
                                        }
                                      : null,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 11,
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: DefaultTextStyle.merge(
                                            style: TextStyle(
                                              fontSize: 14.5,
                                              fontWeight: item.value == value
                                                  ? FontWeight.w600
                                                  : FontWeight.w400,
                                              color: item.value == value
                                                  ? colorScheme.primary
                                                  : colorScheme.onSurface,
                                            ),
                                            child:
                                                item.child ??
                                                const SizedBox.shrink(),
                                          ),
                                        ),
                                        if (item.value == value)
                                          Icon(
                                            Icons.check_rounded,
                                            size: 19,
                                            color: colorScheme.primary,
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ).then<void>((newValue) {
          if (!mounted) return;
          if (newValue == null || newValue == value) return;
          widget.onSelected(newValue, _refresh);
        });
        return;
      }
    }

    final thisOffset = details.globalPosition - details.localPosition;
    final double dx;
    if (PlatformUtils.isDesktop) {
      dx = details.globalPosition.dx + 1;
    } else {
      final thisBox = context.findRenderObject();
      final titleBox = _key!.currentContext!.findRenderObject() as RenderBox;
      final titleOffset = titleBox.localToGlobal(.zero, ancestor: thisBox);
      dx = thisOffset.dx + titleOffset.dx;
    }
    showMenu<T>(
      context: context,
      position: RelativeRect.fromLTRB(dx, thisOffset.dy + 5, dx, 0),
      items: widget.itemBuilder(context),
      initialValue: value,
      requestFocus: false,
    ).then<void>((newValue) {
      if (!mounted) return;
      if (newValue == null || newValue == value) return;
      widget.onSelected(newValue, _refresh);
    });
  }

  void _refresh() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (value, descStr) = widget.value();
    Widget title = KeyedSubtree(key: _key, child: widget.title);
    Widget? subtitle;
    Widget? trailing;
    final desc = Text(
      descStr,
      style: (widget.descStyle ?? theme.textTheme.labelMedium!).copyWith(
        color: widget.enabled
            ? (NativeIOSGlass.isIOS
                  ? theme.colorScheme.onSurfaceVariant
                  : theme.colorScheme.secondary)
            : theme.disabledColor,
      ),
    );
    switch (widget.descPosType) {
      case DescPosType.subtitle:
        subtitle = desc;
        trailing = Icon(
          Icons.unfold_more_rounded,
          size: 18,
          color: widget.enabled
              ? theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.85)
              : theme.disabledColor,
        );
      case DescPosType.title:
        title = Row(
          spacing: 12,
          mainAxisSize: .min,
          children: [title, desc],
        );
      case DescPosType.trailing:
        trailing = desc;
    }
    return ListTile(
      dense: widget.dense,
      safeArea: widget.safeArea,
      enabled: widget.enabled,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      onTapUp: (details) => _showButtonMenu(details, value),
      leading: widget.leading != null
          ? IconTheme.merge(
              data: IconThemeData(
                size: 21,
                color: widget.enabled
                    ? theme.colorScheme.onSurfaceVariant
                    : theme.disabledColor,
              ),
              child: widget.leading!,
            )
          : null,
      title: title,
      titleTextStyle:
          widget.titleStyle ??
          theme.textTheme.titleMedium?.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w500,
          ),
      subtitle: subtitle,
      trailing: trailing,
    );
  }
}
