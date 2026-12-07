import 'package:PiliPlus/common/widgets/custom_icon.dart';
import 'package:PiliPlus/common/widgets/flutter/list_tile.dart';
import 'package:PiliPlus/common/widgets/glass/glass.dart';
import 'package:PiliPlus/common/widgets/scaffold/simple_scaffold.dart';
import 'package:PiliPlus/common/widgets/view_safe_area.dart';
import 'package:PiliPlus/http/login.dart';
import 'package:PiliPlus/models/common/setting_type.dart';
import 'package:PiliPlus/pages/about/view.dart';
import 'package:PiliPlus/pages/login/controller.dart';
import 'package:PiliPlus/pages/setting/common_setting.dart';
import 'package:PiliPlus/pages/setting/widgets/multi_select_dialog.dart';
import 'package:PiliPlus/pages/webdav/view.dart';
import 'package:PiliPlus/utils/accounts.dart';
import 'package:PiliPlus/utils/accounts/account.dart';
import 'package:PiliPlus/utils/utils.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart' hide ListTile;

class _SettingsModel {
  final SettingType type;
  final String? subtitle;
  final Icon icon;

  const _SettingsModel({
    required this.type,
    this.subtitle,
    required this.icon,
  });
}

class SettingPage extends StatefulWidget {
  const SettingPage({super.key});

  @override
  State<SettingPage> createState() => _SettingPageState();
}

class _SettingPageState extends State<SettingPage> {
  late SettingType _type = .privacySetting;
  final RxBool _noAccount = Accounts.account.isEmpty.obs;
  late bool _isPortrait;
  late ThemeData theme;

  static const List<_SettingsModel> _items = [
    _SettingsModel(
      type: .privacySetting,
      subtitle: '账号、黑名单',
      icon: Icon(Icons.privacy_tip_outlined),
    ),
    _SettingsModel(
      type: .recommendSetting,
      subtitle: '推荐来源（web/app）、刷新保留内容、过滤器',
      icon: Icon(Icons.explore_outlined),
    ),
    _SettingsModel(
      type: .videoSetting,
      subtitle: '画质、音质、解码、缓冲、音频输出等',
      icon: Icon(Icons.video_settings_outlined),
    ),
    _SettingsModel(
      type: .playSetting,
      subtitle: '双击/长按、全屏、后台播放、弹幕、字幕、底部进度条等',
      icon: Icon(Icons.touch_app_outlined),
    ),
    _SettingsModel(
      type: .dmSetting,
      subtitle: '点击弹幕、弹幕行高、彩色弹幕、合并弹幕',
      icon: Icon(CustomIcons.dm_settings),
    ),
    _SettingsModel(
      type: .replySetting,
      subtitle: '过滤、屏蔽、记录、默认展示等',
      icon: Icon(Icons.comment_outlined),
    ),
    _SettingsModel(
      type: .dynSetting,
      subtitle: '过滤、屏蔽、默认展示等',
      icon: Icon(CustomIcons.motion_photos_on_outlined),
    ),
    _SettingsModel(
      type: .styleSetting,
      subtitle: '横屏适配（平板）、侧栏、列宽、首页、动态红点、主题、字号、图片、帧率等',
      icon: Icon(Icons.style_outlined),
    ),
    _SettingsModel(
      type: .extraSetting,
      subtitle: '震动、搜索、收藏、ai、评论、动态、代理、更新检查等',
      icon: Icon(Icons.extension_outlined),
    ),
    _SettingsModel(
      type: .webdavSetting,
      icon: Icon(MdiIcons.databaseCogOutline),
    ),
    _SettingsModel(
      type: .about,
      icon: Icon(Icons.info_outline),
    ),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    theme = Theme.of(context);
    _isPortrait = MediaQuery.isPortraitOf(context);
  }

  @override
  Widget build(BuildContext context) {
    return SimpleScaffold(
      appBar: AppBar(
        title: _isPortrait ? const Text('设置') : Text(_type.title),
      ),
      body: ViewSafeArea(
        child: _isPortrait
            ? _buildList(theme)
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 4,
                    child: LiquidGlassSurface(
                      variant: LiquidGlassVariant.regular,
                      borderRadius: const .all(.circular(22)),
                      margin: const .fromLTRB(12, 6, 6, 12),
                      showShadow: true,
                      child: _buildList(theme, isSidebar: true),
                    ),
                  ),
                  Expanded(
                    flex: 6,
                    child: switch (_type) {
                      .webdavSetting => const WebDavSettingPage(
                        showAppBar: false,
                      ),
                      .about => const AboutPage(showAppBar: false),
                      _ => CommonSetting(settingType: _type, showAppBar: false),
                    },
                  ),
                ],
              ),
      ),
    );
  }

  @override
  void dispose() {
    _noAccount.close();
    super.dispose();
  }

  void _toPage(SettingType type) {
    if (_isPortrait) {
      Get.to(
        () => switch (type) {
          .webdavSetting => const WebDavSettingPage(),
          .about => const AboutPage(),
          _ => CommonSetting(settingType: type),
        },
      );
    } else {
      _type = type;
      setState(() {});
    }
  }

  Widget _buildCategoryTile(
    ThemeData theme,
    LiquidGlassTheme glass,
    _SettingsModel item, {
    required bool isSidebar,
  }) {
    final selected = !isSidebar ? false : item.type == _type;
    final titleStyle = theme.textTheme.titleMedium!.copyWith(
      fontSize: 15,
      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
      color: selected ? theme.colorScheme.primary : null,
    );
    final subTitleStyle = theme.textTheme.labelMedium!.copyWith(
      color: theme.colorScheme.outline,
    );
    return ListTile(
      contentPadding: const .symmetric(horizontal: 16, vertical: 2),
      tileColor: selected ? glass.pillActiveColor : null,
      onTap: () => _toPage(item.type),
      leading: IconTheme(
        data: IconThemeData(
          size: 21,
          color: selected
              ? theme.colorScheme.primary
              : theme.colorScheme.onSurfaceVariant,
        ),
        child: item.icon,
      ),
      title: Text(item.type.title, style: titleStyle),
      subtitle: item.subtitle == null
          ? null
          : Text(item.subtitle!, style: subTitleStyle),
      trailing: isSidebar
          ? null
          : Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: theme.colorScheme.outline.withValues(alpha: 0.7),
            ),
    );
  }

  Widget _buildList(ThemeData theme, {bool isSidebar = false}) {
    final glass = LiquidGlassTheme.of(context);
    final padding = MediaQuery.viewPaddingOf(context);
    final titleStyle = theme.textTheme.titleMedium!.copyWith(
      fontSize: 15,
      fontWeight: FontWeight.w500,
    );
    final primaryItems = _items.take(_items.length - 2).toList();
    final webdavItem = _items[_items.length - 2];
    final aboutItem = _items.last;

    if (isSidebar) {
      return ListView(
        padding: EdgeInsets.fromLTRB(8, 10, 8, padding.bottom + 24),
        children: [
          _buildSearchItem(theme, isSidebar: true),
          for (final item in primaryItems)
            Padding(
              padding: const .symmetric(vertical: 1),
              child: _buildCategoryTile(theme, glass, item, isSidebar: true),
            ),
          Divider(height: 16, indent: 12, endIndent: 12, color: glass.hairlineColor),
          _buildCategoryTile(theme, glass, webdavItem, isSidebar: true),
          ListTile(
            contentPadding: const .symmetric(horizontal: 16, vertical: 2),
            onTap: () => LoginPageController.switchAccountDialog(context),
            leading: Icon(
              Icons.switch_account_outlined,
              size: 21,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            title: Text('切换账号', style: titleStyle),
          ),
          Obx(
            () => _noAccount.value
                ? const SizedBox.shrink()
                : ListTile(
                    contentPadding: const .symmetric(horizontal: 16, vertical: 2),
                    leading: Icon(
                      Icons.logout_outlined,
                      size: 21,
                      color: theme.colorScheme.error,
                    ),
                    onTap: () => _logoutDialog(context),
                    title: Text(
                      '退出登录',
                      style: titleStyle.copyWith(color: theme.colorScheme.error),
                    ),
                  ),
          ),
          _buildCategoryTile(theme, glass, aboutItem, isSidebar: true),
        ],
      );
    }

    return ListView(
      padding: EdgeInsets.only(top: 6, bottom: padding.bottom + 100),
      children: [
        _buildSearchItem(theme),
        LiquidGlassSection(
          children: primaryItems
              .map(
                (item) => _buildCategoryTile(
                  theme,
                  glass,
                  item,
                  isSidebar: false,
                ),
              )
              .toList(),
        ),
        Obx(
          () => LiquidGlassSection(
            children: [
              _buildCategoryTile(theme, glass, webdavItem, isSidebar: false),
              ListTile(
                contentPadding: const .symmetric(horizontal: 16, vertical: 2),
                onTap: () => LoginPageController.switchAccountDialog(context),
                leading: Icon(
                  Icons.switch_account_outlined,
                  size: 21,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                title: Text('切换账号', style: titleStyle),
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: theme.colorScheme.outline.withValues(alpha: 0.7),
                ),
              ),
              if (!_noAccount.value)
                ListTile(
                  contentPadding: const .symmetric(horizontal: 16, vertical: 2),
                  leading: Icon(
                    Icons.logout_outlined,
                    size: 21,
                    color: theme.colorScheme.error,
                  ),
                  onTap: () => _logoutDialog(context),
                  title: Text(
                    '退出登录',
                    style: titleStyle.copyWith(color: theme.colorScheme.error),
                  ),
                ),
              _buildCategoryTile(theme, glass, aboutItem, isSidebar: false),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _removeAccounts(Set<LoginAccount> accounts) async {
    await Accounts.deleteAll(accounts);
    if (mounted) _noAccount.value = Accounts.account.isEmpty;
  }

  static Future<LoginAccount?> _logoutWrapper(LoginAccount account) async {
    try {
      final res = await LoginHttp.logout(account);
      return res.isSuccess ? account : null;
    } catch (e, s) {
      Utils.reportError(e, s);
      return null;
    }
  }

  Future<void> _logoutDialog(BuildContext context) async {
    final result = await showDialog<Set<LoginAccount>>(
      context: context,
      builder: (context) => MultiSelectDialog<LoginAccount>(
        title: '选择要登出的账号uid',
        initValues: const Iterable.empty(),
        values: {
          for (final i in Accounts.account.values) i: i.mid.toString(),
        },
      ),
    );
    if (!context.mounted || result == null || result.isEmpty) return;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('提示'),
          content: Text(
            "确认要退出以下账号登录吗\n\n${result.map((i) => i.mid).join('\n')}",
          ),
          actions: [
            TextButton(
              onPressed: Get.back,
              child: Text(
                '点错了',
                style: TextStyle(color: theme.colorScheme.outline),
              ),
            ),
            TextButton(
              onPressed: () {
                Get.back();
                _removeAccounts(result);
              },
              child: Text(
                '仅登出',
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
            TextButton(
              onPressed: () async {
                SmartDialog.showLoading();
                final res = await Future.wait(result.map(_logoutWrapper));
                SmartDialog.dismiss();
                final logoutAccounts = res.nonNulls.toSet();
                if (logoutAccounts.isEmpty) {
                  SmartDialog.showToast('所选账号均退出登录失败');
                } else {
                  Get.back();
                  _removeAccounts(logoutAccounts);
                  if (logoutAccounts.length != result.length) {
                    result.removeWhere(logoutAccounts.contains);
                    SmartDialog.showToast(
                      '账号 ${result.map((i) => i.mid).join(",")} 退出登录失败',
                    );
                  }
                }
              },
              child: const Text('确认'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSearchItem(ThemeData theme, {bool isSidebar = false}) => Padding(
    padding: isSidebar
        ? const EdgeInsets.fromLTRB(6, 2, 6, 10)
        : const EdgeInsets.fromLTRB(14, 4, 14, 10),
    child: LiquidGlassPill(
      variant: LiquidGlassVariant.regular,
      height: 40,
      enableBlur: NativeIOSGlass.isIOS,
      showShadow: false,
      onTap: () => Get.toNamed('/settingsSearch'),
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              size: 18,
              applyTextScaling: true,
              Icons.search_rounded,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Text(
              '搜索设置',
              style: TextStyle(
                height: 1,
                fontSize: 14,
                color: theme.colorScheme.outline,
              ),
              strutStyle: const StrutStyle(height: 1, leading: 0),
            ),
          ],
        ),
      ),
    ),
  );
}
