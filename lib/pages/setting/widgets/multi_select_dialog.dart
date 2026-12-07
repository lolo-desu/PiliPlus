import 'package:PiliPlus/common/widgets/glass/glass.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

class MultiSelectDialog<T> extends StatefulWidget {
  final Iterable<T> initValues;
  final String title;
  final Map<T, String> values;

  const MultiSelectDialog({
    super.key,
    required this.initValues,
    required this.values,
    required this.title,
  });

  @override
  State<MultiSelectDialog<T>> createState() => _MultiSelectDialogState<T>();
}

class _MultiSelectDialogState<T> extends State<MultiSelectDialog<T>> {
  late Set<T> _tempValues;

  @override
  void initState() {
    super.initState();
    _tempValues = widget.initValues.toSet();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final glass = LiquidGlassTheme.of(context);
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: LiquidGlassModalContainer(
        borderRadius: const BorderRadius.all(Radius.circular(26)),
        constraints: const BoxConstraints(minWidth: 280, maxWidth: 360),
        padding: const EdgeInsets.only(top: 20, bottom: 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 0, 22, 12),
              child: Text(
                widget.title,
                style:
                    theme.dialogTheme.titleTextStyle ??
                    theme.textTheme.titleLarge?.copyWith(
                      fontSize: 17.5,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
            Divider(height: 0.6, thickness: 0.6, color: glass.hairlineColor),
            Flexible(
              child: Material(
                type: .transparency,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: widget.values.entries.map((i) {
                      return Builder(
                        builder: (context) {
                          bool isChecked = _tempValues.contains(i.key);
                          return CheckboxListTile(
                            dense: true,
                            value: isChecked,
                            title: Text(
                              i.value,
                              style: theme.textTheme.titleMedium!,
                            ),
                            onChanged: (value) {
                              isChecked
                                  ? _tempValues.remove(i.key)
                                  : _tempValues.add(i.key);
                              (context as Element).markNeedsBuild();
                            },
                          );
                        },
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 16, right: 16, top: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: Get.back,
                    child: Text(
                      '取消',
                      style: TextStyle(color: theme.colorScheme.outline),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Get.back(result: _tempValues),
                    child: const Text('确定'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
