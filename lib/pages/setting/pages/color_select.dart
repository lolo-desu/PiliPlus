import 'dart:io' show Platform;

import 'package:PiliPlus/common/skeleton/video_card_h.dart';
import 'package:PiliPlus/common/skeleton/video_card_v.dart';
import 'package:PiliPlus/common/style.dart';
import 'package:PiliPlus/common/widgets/animated_height.dart';
import 'package:PiliPlus/common/widgets/color_palette.dart';
import 'package:PiliPlus/common/widgets/glass/glass.dart';
import 'package:PiliPlus/common/widgets/scaffold/simple_scaffold.dart';
import 'package:PiliPlus/main.dart' show MyApp;
import 'package:PiliPlus/models/common/home_tab_type.dart';
import 'package:PiliPlus/models/common/nav_bar_config.dart';
import 'package:PiliPlus/models/common/theme/theme_color_type.dart';
import 'package:PiliPlus/models/common/theme/theme_type.dart';
import 'package:PiliPlus/pages/mine/controller.dart';
import 'package:PiliPlus/pages/setting/slide_color_picker.dart';
import 'package:PiliPlus/pages/setting/widgets/popup_item.dart';
import 'package:PiliPlus/pages/setting/widgets/select_dialog.dart';
import 'package:PiliPlus/utils/extension/get_ext.dart';
import 'package:PiliPlus/utils/extension/theme_ext.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:PiliPlus/utils/theme_utils.dart';
import 'package:collection/collection.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoSwitch;
import 'package:flex_seed_scheme/flex_seed_scheme.dart';
import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

class ColorSelectPage extends StatefulWidget {
  const ColorSelectPage({super.key});

  @override
  State<ColorSelectPage> createState() => _ColorSelectPageState();
}

class Item {
  Item({
    required this.expandedValue,
    required this.headerValue,
    this.isExpanded = false,
  });

  String expandedValue;
  String headerValue;
  bool isExpanded;
}

class _ColorSelectPageState extends State<ColorSelectPage> {
  final ctr = Get.put(_ColorSelectController());
  FlexSchemeVariant _dynamicSchemeVariant = Pref.schemeVariant;

  Future<void> _onChanged([bool? val]) async {
    val ??= !ctr.dynamicColor.value;
    if (val && !await MyApp.initPlatformState()) {
      SmartDialog.showToast('设备可能不支持动态取色');
      if (kReleaseMode) {
        return;
      }
    }
    ctr.dynamicColor.value = val;
    await GStorage.setting.put(SettingBoxKey.dynamicColor, val);
    Get.updateMyAppTheme();
  }

  late ThemeData theme;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    theme = Theme.of(context);
  }

  @override
  Widget build(BuildContext context) {
    final titleStyle = theme.textTheme.titleMedium!.copyWith(
      fontSize: 15,
      fontWeight: FontWeight.w500,
    );
    final subTitleStyle = theme.textTheme.labelMedium!.copyWith(
      color: theme.colorScheme.outline,
    );
    final padding = MediaQuery.viewPaddingOf(
      context,
    ).copyWith(top: 0, bottom: 0);
    return SimpleScaffold(
      appBar: AppBar(title: const Text('选择应用主题')),
      body: ListView(
        padding: .only(
          top: 8,
          bottom: MediaQuery.viewPaddingOf(context).bottom + 100,
        ),
        children: [
          LiquidGlassSection(
            margin: padding + const .symmetric(horizontal: 14, vertical: 6),
            children: [
              if (NativeIOSGlass.isIOS)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 10,
                    children: [
                      Text('主题模式', style: titleStyle),
                      Obx(
                        () => NativeIOSSegmentedControl(
                          labels: ThemeType.values.map((e) => e.label).toList(),
                          selectedIndex: ctr.themeType.value.index,
                          onChanged: (index) {
                            final result = ThemeType.values[index];
                            try {
                              Get.find<MineController>().themeType.value =
                                  result;
                            } catch (_) {}
                            ctr.themeType.value = result;
                            GStorage.setting.put(
                              SettingBoxKey.themeMode,
                              result.index,
                            );
                            Get.changeThemeMode(
                              ThemeUtils.themeMode = result.toThemeMode,
                            );
                          },
                          fallback: const SizedBox.shrink(),
                        ),
                      ),
                    ],
                  ),
                )
              else
                ListTile(
                contentPadding: const .symmetric(horizontal: 16, vertical: 2),
                onTap: () async {
                  final result = await showDialog<ThemeType>(
                    context: context,
                    builder: (context) => SelectDialog<ThemeType>(
                      title: '主题模式',
                      value: ctr.themeType.value,
                      values: ThemeType.values
                          .map((e) => (e, e.label))
                          .toList(),
                    ),
                  );
                  if (result != null) {
                    try {
                      Get.find<MineController>().themeType.value = result;
                    } catch (_) {}
                    ctr.themeType.value = result;
                    GStorage.setting.put(SettingBoxKey.themeMode, result.index);
                    Get.changeThemeMode(
                      ThemeUtils.themeMode = result.toThemeMode,
                    );
                  }
                },
                leading: const Icon(Icons.flashlight_on_outlined, size: 21),
                title: Text('主题模式', style: titleStyle),
                subtitle: Obx(
                  () => Text(
                    '当前模式：${ctr.themeType.value.label}',
                    style: subTitleStyle,
                  ),
                ),
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: theme.colorScheme.outline.withValues(alpha: 0.7),
                ),
              ),
              Obx(
                () => PopupListTile<FlexSchemeVariant>(
                  safeArea: false,
                  enabled: !ctr.dynamicColor.value,
                  leading: const Icon(Icons.palette_outlined, size: 21),
                  title: const Text('调色板风格'),
                  value: () => (
                    _dynamicSchemeVariant,
                    _dynamicSchemeVariant.variantName,
                  ),
                  itemBuilder: (_) => FlexSchemeVariant.values
                      .map(
                        (e) =>
                            PopupMenuItem(value: e, child: Text(e.variantName)),
                      )
                      .toList(),
                  onSelected: (value, setState) {
                    _dynamicSchemeVariant = value;
                    GStorage.setting
                        .put(SettingBoxKey.schemeVariant, value.index)
                        .whenComplete(Get.updateMyAppTheme);
                  },
                ),
              ),
              if (!Platform.isIOS)
                Obx(
                  () => ListTile(
                    contentPadding: const .symmetric(
                      horizontal: 16,
                      vertical: 2,
                    ),
                    leading: const Icon(Icons.auto_awesome_outlined, size: 21),
                    title: Text('动态取色', style: titleStyle),
                    trailing: Transform.scale(
                      scale: 0.86,
                      alignment: .centerRight,
                      child: CupertinoSwitch(
                        value: ctr.dynamicColor.value,
                        activeTrackColor: theme.colorScheme.primary,
                        onChanged: _onChanged,
                      ),
                    ),
                    onTap: _onChanged,
                  ),
                ),
            ],
          ),
          Padding(
            padding: padding + const .symmetric(horizontal: 14, vertical: 6),
            child: Obx(_buildColorPanel),
          ),
          Padding(
            padding: padding + const .fromLTRB(14, 6, 14, 12),
            child: const _Preview(),
          ),
        ],
      ),
    );
  }

  Widget _buildColorPanel() {
    final currentColor = ctr.currentColor.value;
    return AnimatedHeightWidgetExt(
      expand: !ctr.dynamicColor.value,
      duration: const Duration(milliseconds: 200),
      child: LiquidGlassCard(
        borderRadius: const .all(.circular(18)),
        padding: const .symmetric(horizontal: 12, vertical: 16),
        child: Wrap(
          spacing: 22,
          runSpacing: 18,
          alignment: .center,
          children: [
          Builder(
            builder: (context) {
              final isCurr = currentColor > colorThemeTypes.length;
              final color = isCurr
                  ? Color(currentColor)
                  : colorThemeTypes[currentColor].color;
              return GestureDetector(
                behavior: .opaque,
                onTap: () {
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      clipBehavior: .hardEdge,
                      contentPadding: const .symmetric(vertical: 16),
                      title: const Text('Color Picker'),
                      content: SlideColorPicker(
                        color: color,
                        onChanged: (Color? color) {
                          if (color != null) {
                            final res = color.toARGB32();
                            ctr.currentColor.value = res;
                            GStorage.setting
                                .put(SettingBoxKey.customColor, res)
                                .whenComplete(Get.updateMyAppTheme);
                          }
                        },
                      ),
                    ),
                  );
                },
                child: Column(
                  spacing: 3,
                  children: [
                    ColorPalette(
                      colorScheme: color.asColorSchemeSeed(
                        _dynamicSchemeVariant,
                        theme.brightness,
                      ),
                      selected: isCurr,
                    ),
                    Text(
                      '自定义',
                      style: TextStyle(
                        fontSize: 12,
                        color: isCurr
                            ? null
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          ...colorThemeTypes.mapIndexed(
            (i, e) {
              final color = e.color;
              final isCurr = currentColor == i;
              return GestureDetector(
                behavior: .opaque,
                onTap: () {
                  ctr.currentColor.value = i;
                  GStorage.setting
                      .put(SettingBoxKey.customColor, i)
                      .whenComplete(Get.updateMyAppTheme);
                },
                child: Column(
                  spacing: 3,
                  children: [
                    ColorPalette(
                      colorScheme: color.asColorSchemeSeed(
                        _dynamicSchemeVariant,
                        theme.brightness,
                      ),
                      selected: isCurr,
                    ),
                    Text(
                      e.label,
                      style: TextStyle(
                        fontSize: 12,
                        color: isCurr ? null : theme.colorScheme.outline,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
        ),
      ),
    );
  }
}

class _ColorSelectController extends GetxController {
  final RxBool dynamicColor = Pref.dynamicColor.obs;
  final RxInt currentColor = Pref.customColor.obs;
  final Rx<ThemeType> themeType = Pref.themeType.obs;
}

class _Preview extends StatelessWidget {
  const _Preview();

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    final glass = LiquidGlassTheme.of(context);
    const cardH = LiquidGlassCard(
      margin: .symmetric(horizontal: Style.safeSpace, vertical: 3.5),
      borderRadius: .all(.circular(14)),
      child: SizedBox(
        height: 102,
        child: VideoCardHSkeleton(skeleton: false),
      ),
    );
    const cardV = Expanded(
      child: SizedBox(
        height: 196,
        child: LiquidGlassCard(
          borderRadius: .all(.circular(14)),
          child: VideoCardVSkeleton(skeleton: false),
        ),
      ),
    );
    final child = LiquidGlassCard(
      color: glass.canvasColor,
      borderRadius: const .all(.circular(24)),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          LiquidGlassHeader(
            variant: LiquidGlassVariant.regular,
            enableBlur: false,
            showBottomHairline: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const .fromLTRB(12, 10, 12, 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: LiquidGlassPill(
                          variant: LiquidGlassVariant.prominent,
                          height: 38,
                          padding: const .symmetric(horizontal: 12),
                          enableBlur: false,
                          showShadow: false,
                          child: Row(
                            children: [
                              Icon(
                                Icons.search_rounded,
                                size: 18,
                                color: colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '搜索视频、番剧或 UP 主',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: colorScheme.outline,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      const LiquidGlassIconButton(
                        size: 34,
                        variant: LiquidGlassVariant.subtle,
                        enableBlur: false,
                        icon: Icon(
                          Icons.notifications_none_rounded,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 6),
                      LiquidGlassIconButton(
                        size: 34,
                        variant: LiquidGlassVariant.subtle,
                        enableBlur: false,
                        icon: Icon(
                          Icons.person_rounded,
                          size: 18,
                          color: colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                DefaultTabController(
                  initialIndex: 1,
                  length: HomeTabType.values.length,
                  child: Padding(
                    padding: const .only(bottom: 4),
                    child: SizedBox(
                      height: 36,
                      child: TabBar(
                        dividerHeight: 0,
                        isScrollable: true,
                        tabAlignment: TabAlignment.center,
                        tabs: HomeTabType.values
                            .map((e) => Tab(text: e.label))
                            .toList(),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Padding(
            padding: .fromLTRB(Style.safeSpace, 8, Style.safeSpace, 5),
            child: Row(
              spacing: 8,
              children: [cardV, cardV],
            ),
          ),
          cardH,
          cardH,
          // Floating iOS 27 Liquid Glass bottom capsule bar preview
          Padding(
            padding: const .fromLTRB(16, 10, 16, 12),
            child: LiquidGlassPill(
              variant: LiquidGlassVariant.prominent,
              height: 56,
              padding: const .symmetric(horizontal: 6, vertical: 5),
              enableBlur: false,
              showShadow: true,
              child: Row(
                children: NavigationBarType.values.mapIndexed((index, item) {
                  final selected = index == 0;
                  return Expanded(
                    child: Container(
                      height: double.infinity,
                      decoration: selected
                          ? BoxDecoration(
                              color: glass.pillActiveColor,
                              borderRadius: const .all(.circular(999)),
                              border: Border.all(
                                color: glass.pillActiveBorderColor,
                                width: 0.7,
                              ),
                            )
                          : null,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconTheme(
                            data: IconThemeData(
                              size: 19,
                              color: selected
                                  ? colorScheme.primary
                                  : colorScheme.onSurfaceVariant,
                            ),
                            child: selected ? item.selectIcon : item.icon,
                          ),
                          const SizedBox(height: 1),
                          Text(
                            item.label,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: selected
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                              color: selected
                                  ? colorScheme.primary
                                  : colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );

    return ExcludeFocus(
      child: IgnorePointer(
        child: Center(
          child: ConstrainedBox(
            constraints: const .new(maxWidth: 380),
            child: child,
          ),
        ),
      ),
    );
  }
}
