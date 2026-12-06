import 'dart:async';

import 'package:PiliPlus/common/assets.dart';
import 'package:PiliPlus/common/widgets/flutter/list_tile.dart';
import 'package:PiliPlus/common/widgets/flutter/refresh_indicator.dart';
import 'package:PiliPlus/common/widgets/glass/glass.dart';
import 'package:PiliPlus/common/widgets/image/network_img_layer.dart';
import 'package:PiliPlus/common/widgets/player_bar.dart';
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/models/common/mine_tab_type.dart';
import 'package:PiliPlus/models/common/nav_bar_config.dart';
import 'package:PiliPlus/pages/common/common_page.dart';
import 'package:PiliPlus/pages/home/view.dart';
import 'package:PiliPlus/pages/login/controller.dart';
import 'package:PiliPlus/pages/main/controller.dart';
import 'package:PiliPlus/pages/mine/controller.dart';
import 'package:PiliPlus/pages/mine/widgets/fav_item.dart';
import 'package:PiliPlus/pages/mine/widgets/history_item.dart';
import 'package:PiliPlus/pages/mine/widgets/later_item.dart';
import 'package:PiliPlus/pages/mine/widgets/sub_item.dart';
import 'package:PiliPlus/utils/bili_utils.dart';
import 'package:PiliPlus/utils/extension/get_ext.dart';
import 'package:PiliPlus/utils/extension/num_ext.dart';
import 'package:PiliPlus/utils/extension/theme_ext.dart';
import 'package:PiliPlus/utils/platform_utils.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart' hide ListTile;

class MinePage extends StatefulWidget {
  const MinePage({super.key, this.showBackBtn = false});

  final bool showBackBtn;

  @override
  State<MinePage> createState() => _MediaPageState();
}

class _MediaPageState extends CommonPageState<MinePage>
    with AutomaticKeepAliveClientMixin {
  final MineController controller = Get.putOrFind(MineController.new);
  late final MainController _mainController = Get.find<MainController>();
  late ThemeData theme;

  @override
  bool get wantKeepAlive => true;

  bool get checkPage =>
      _mainController.navigationBars[0] != NavigationBarType.mine &&
      _mainController.selectedIndex.value == 0;

  @override
  bool onNotificationType1(UserScrollNotification notification) {
    if (checkPage) {
      return false;
    }
    return super.onNotificationType1(notification);
  }

  @override
  bool onNotificationType2(ScrollNotification notification) {
    if (checkPage) {
      return false;
    }
    return super.onNotificationType2(notification);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    theme = Theme.of(context);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final secondary = theme.colorScheme.secondary;
    return Column(
      children: [
        LiquidGlassHeader(
          variant: LiquidGlassVariant.regular,
          showBottomHairline: false,
          padding: const .symmetric(vertical: 8),
          child: _buildHeaderActions,
        ),
        Expanded(
          child: Material(
            type: .transparency,
            child: refreshIndicator(
              onRefresh: controller.onRefresh,
              child: onBuild(
                ListView(
                  padding: const .only(bottom: 150),
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    _buildUserInfo(theme, secondary),
                    _buildActions(secondary),
                    for (final tab in controller.mineTabs)
                      switch (tab) {
                        .favorite => Obx(_buildFav),
                        .history => Obx(_buildHistory),
                        .later => Obx(_buildLater),
                        .sub => Obx(_buildSub),
                      },
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActions(Color primary) {
    final colorScheme = theme.colorScheme;
    return Padding(
      padding: const .fromLTRB(14, 2, 14, 8),
      child: Row(
        spacing: 8,
        children: controller.list
            .map(
              (e) => Expanded(
                child: LiquidGlassCard(
                  useNativeGlass: true,
                  borderRadius: const .all(.circular(20)),
                  onTap: e.onTap,
                  padding: const .symmetric(vertical: 14, horizontal: 4),
                  child: Column(
                    spacing: 8,
                    mainAxisSize: .min,
                    mainAxisAlignment: .center,
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          shape: .circle,
                          color: colorScheme.primary.withValues(alpha: 0.14),
                        ),
                        child: Icon(e.icon, size: 19, color: colorScheme.primary),
                      ),
                      Text(
                        e.title,
                        maxLines: 1,
                        overflow: .ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  Widget get _buildHeaderActions {
    const iconSize = 19.0;
    const btnSize = 38.0;
    final iconColor = theme.colorScheme.onSurfaceVariant;
    return PlayerBar(
      left: widget.showBackBtn
          ? Padding(
              padding: const EdgeInsets.only(left: 14),
              child: LiquidGlassIconButton(
                size: btnSize,
                sfSymbol: 'chevron.left',
                symbolSize: 16,
                variant: LiquidGlassVariant.regular,
                tooltip: '返回',
                onPressed: Get.back,
                icon: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 17,
                  color: iconColor,
                ),
              ),
            )
          : const SizedBox.shrink(),
      right: Row(
        spacing: 9,
        mainAxisSize: .min,
        children: [
          if (!_mainController.hasHome) ...[
            LiquidGlassIconButton(
              size: btnSize,
              sfSymbol: 'magnifyingglass',
              symbolSize: 16,
              variant: LiquidGlassVariant.regular,
              tooltip: '搜索',
              onPressed: () => Get.toNamed('/search'),
              icon: Icon(Icons.search_rounded, size: iconSize, color: iconColor),
            ),
            msgBadge(_mainController),
          ],
          if (GStorage.reply != null)
            LiquidGlassIconButton(
              size: btnSize,
              sfSymbol: 'text.bubble',
              symbolSize: 16,
              variant: LiquidGlassVariant.regular,
              tooltip: '评论记录',
              onPressed: () => Get.toNamed('/myReply'),
              icon: Icon(
                Icons.message_outlined,
                size: iconSize,
                color: iconColor,
              ),
            ),
          Obx(
            () {
              final anonymity = MineController.anonymity.value;
              return LiquidGlassIconButton(
                size: btnSize,
                sfSymbol: anonymity ? 'eye.slash.fill' : 'eye.slash',
                symbolSize: 16,
                variant: anonymity
                    ? LiquidGlassVariant.prominent
                    : LiquidGlassVariant.regular,
                tintColor: anonymity ? theme.colorScheme.primary : null,
                foregroundColor: anonymity ? Colors.white : null,
                tooltip: "${anonymity ? '退出' : '进入'}无痕模式",
                onPressed: MineController.onChangeAnonymity,
                icon: Icon(
                  anonymity ? MdiIcons.incognito : MdiIcons.incognitoOff,
                  size: iconSize,
                  color: anonymity ? theme.colorScheme.primary : iconColor,
                ),
              );
            },
          ),
          LiquidGlassIconButton(
            size: btnSize,
            sfSymbol: 'person.2',
            symbolSize: 16,
            variant: LiquidGlassVariant.regular,
            tooltip: '切换账号',
            onPressed: () => LoginPageController.switchAccountDialog(context),
            icon: Icon(
              Icons.switch_account_outlined,
              size: iconSize,
              color: iconColor,
            ),
          ),
          Obx(
            () {
              final themeType = controller.themeType.value;
              final symbol = switch (themeType) {
                .light => 'sun.max',
                .dark => 'moon.stars',
                .system => 'circle.lefthalf.filled',
              };
              return LiquidGlassIconButton(
                size: btnSize,
                sfSymbol: symbol,
                symbolSize: 16,
                variant: LiquidGlassVariant.regular,
                tooltip: '切换至${controller.nextThemeType.label}主题',
                onPressed: controller.onChangeTheme,
                icon: IconTheme(
                  data: IconThemeData(size: iconSize, color: iconColor),
                  child: themeType.icon,
                ),
              );
            },
          ),
          LiquidGlassIconButton(
            size: btnSize,
            sfSymbol: 'gearshape',
            symbolSize: 16,
            variant: LiquidGlassVariant.regular,
            tooltip: '设置',
            onPressed: () => Get.toNamed('/setting', preventDuplicates: false),
            icon: Icon(
              Icons.settings_outlined,
              size: iconSize,
              color: iconColor,
            ),
          ),
          const SizedBox(width: 14),
        ],
      ),
    );
  }

  Widget _buildUserInfo(ThemeData theme, Color secondary) {
    final glass = LiquidGlassTheme.of(context);
    final style = TextStyle(
      fontSize: theme.textTheme.titleMedium!.fontSize,
      fontWeight: FontWeight.w700,
    );
    final labelStyle = theme.textTheme.labelMedium!.copyWith(
      color: theme.colorScheme.outline,
    );
    final coinLabelStyle = TextStyle(
      fontSize: theme.textTheme.labelMedium!.fontSize,
      color: theme.colorScheme.outline,
    );
    final coinValStyle = TextStyle(
      fontSize: theme.textTheme.labelMedium!.fontSize,
      fontWeight: FontWeight.w600,
      color: secondary,
    );
    return Obx(() {
      final userInfo = controller.userInfo.value;
      final levelInfo = userInfo.levelInfo;
      final hasLevel = levelInfo != null;
      final isVip = userInfo.vipStatus != null && userInfo.vipStatus! > 0;
      final userStat = controller.userStat.value;
      return LiquidGlassCard(
        useNativeGlass: true,
        margin: const .fromLTRB(14, 6, 14, 12),
        borderRadius: const .all(.circular(24)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              borderRadius: const .vertical(top: .circular(20)),
              onTap: controller.onLogin,
              onLongPress: () {
                Feedback.forLongPress(context);
                controller.onLogin(true);
              },
              onSecondaryTap: PlatformUtils.isMobile
                  ? null
                  : () => controller.onLogin(true),
              child: Padding(
                padding: const .fromLTRB(18, 18, 18, 14),
                child: Row(
                  mainAxisSize: .min,
                  children: [
                    Container(
                      padding: const .all(2.5),
                      decoration: BoxDecoration(
                        shape: .circle,
                        border: Border.all(
                          color: isVip
                              ? theme.colorScheme.vipColor.withValues(
                                  alpha: 0.75,
                                )
                              : glass.cardBorderColor,
                          width: isVip ? 1.8 : 1,
                        ),
                      ),
                      child: userInfo.face != null
                          ? Stack(
                              clipBehavior: .none,
                              children: [
                                NetworkImgLayer(
                                  src: userInfo.face,
                                  type: .avatar,
                                  width: 56,
                                  height: 56,
                                ),
                                if (isVip)
                                  Positioned(
                                    right: -1,
                                    bottom: -2,
                                    child: SvgPicture.asset(
                                      Assets.vipIcon,
                                      height: 19,
                                      semanticsLabel: "大会员",
                                    ),
                                  ),
                              ],
                            )
                          : ClipOval(
                              child: Image.asset(
                                width: 56,
                                height: 56,
                                cacheHeight: 56.cacheSize(context),
                                Assets.avatarPlaceHolder,
                                semanticLabel: "默认头像",
                              ),
                            ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        mainAxisSize: .min,
                        mainAxisAlignment: .center,
                        crossAxisAlignment: .start,
                        children: [
                          Row(
                            spacing: 6,
                            children: [
                              Flexible(
                                child: Text(
                                  userInfo.uname ?? '点击登录',
                                  style: theme.textTheme.titleMedium!.copyWith(
                                    height: 1.1,
                                    fontWeight: FontWeight.w600,
                                    color: isVip && userInfo.vipType == 2
                                        ? theme.colorScheme.vipColor
                                        : null,
                                  ),
                                  maxLines: 1,
                                  overflow: .ellipsis,
                                ),
                              ),
                              BiliUtils.levelPicture(
                                levelInfo?.currentLevel ?? 0,
                                isSeniorMember: userInfo.isSeniorMember == 1,
                                height: 11,
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: '硬币 ',
                                  style: coinLabelStyle,
                                ),
                                TextSpan(
                                  text: userInfo.money?.toString() ?? '-',
                                  style: coinValStyle,
                                ),
                                TextSpan(
                                  text: "    经验 ",
                                  style: coinLabelStyle,
                                ),
                                TextSpan(
                                  text: levelInfo?.currentExp?.toString() ?? '-',
                                  style: coinValStyle,
                                ),
                                TextSpan(
                                  text: "/${levelInfo?.nextExp ?? '-'}",
                                  style: coinLabelStyle,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 7),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 225),
                            child: ClipRRect(
                              borderRadius: const .all(.circular(999)),
                              child: LinearProgressIndicator(
                                minHeight: 4,
                                value: hasLevel
                                    ? (levelInfo.currentExp! /
                                              levelInfo.nextExp!)
                                          .clamp(0.0, 1.0)
                                    : 0,
                                backgroundColor: theme.colorScheme.outline
                                    .withValues(alpha: 0.22),
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  secondary,
                                ),
                                stopIndicatorColor: Colors.transparent,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Divider(
              height: 0.6,
              thickness: 0.6,
              indent: 16,
              endIndent: 16,
              color: glass.hairlineColor,
            ),
            Padding(
              padding: const .symmetric(horizontal: 8, vertical: 6),
              child: Row(
                children: [
                  _btn(
                    count: userStat.dynamicCount,
                    countStyle: style,
                    name: '动态',
                    labelStyle: labelStyle,
                    onTap: () => controller.push('memberDynamics'),
                  ),
                  _btn(
                    count: userStat.following,
                    countStyle: style,
                    name: '关注',
                    labelStyle: labelStyle,
                    onTap: () => controller.push('follow'),
                  ),
                  _btn(
                    count: userStat.follower,
                    countStyle: style,
                    name: '粉丝',
                    labelStyle: labelStyle,
                    onTap: () => controller.push('fan'),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _btn({
    required int? count,
    required TextStyle countStyle,
    required String name,
    required TextStyle? labelStyle,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: const .all(.circular(14)),
        child: Padding(
          padding: const .symmetric(vertical: 10),
          child: Column(
            spacing: 4,
            mainAxisSize: .min,
            mainAxisAlignment: .center,
            children: [
              Text(
                count?.toString() ?? '-',
                style: countStyle,
              ),
              Text(
                name,
                style: labelStyle,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _autoRefresh(MineRefreshMixin tabCtr) => Timer(
    const Duration(milliseconds: 150),
    () => tabCtr.onRefresh(isManual: false),
  );

  Widget _buildFav() {
    return _buildTab(
      .favorite,
      controller.favCtr!,
      itemBuilder: (element) => FavFolderItem(
        item: element,
        onPop: () => _autoRefresh(controller.favCtr!),
      ),
      onPushDetail: () => Get.toNamed(
        '/fav',
      )?.whenComplete(() => _autoRefresh(controller.favCtr!)),
    );
  }

  Widget _buildHistory() {
    return _buildTab(
      .history,
      controller.historyCtr!,
      itemBuilder: (element) => MineHistoryItem(
        item: element,
        onPop: () => _autoRefresh(controller.historyCtr!),
      ),
      onPushDetail: () => Get.toNamed(
        '/history',
      )?.whenComplete(() => _autoRefresh(controller.historyCtr!)),
    );
  }

  Widget _buildLater() {
    return _buildTab(
      .later,
      controller.laterCtr!,
      itemBuilder: (element) => MineLaterItem(
        item: element,
        onPop: () => _autoRefresh(controller.laterCtr!),
      ),
      onPushDetail: () => Get.toNamed(
        '/later',
      )?.whenComplete(() => _autoRefresh(controller.laterCtr!)),
    );
  }

  Widget _buildSub() {
    return _buildTab(
      .sub,
      controller.subCtr!,
      itemBuilder: (element) => MineSubItem(
        item: element,
        onPop: () => _autoRefresh(controller.subCtr!),
      ),
      onPushDetail: () => Get.toNamed(
        '/subscription',
      )?.whenComplete(() => _autoRefresh(controller.subCtr!)),
    );
  }

  Widget _buildTab<R, T>(
    MineTabType tab,
    MineRefreshMixin<R, T> tabCtr, {
    required Widget Function(T element) itemBuilder,
    required VoidCallback onPushDetail,
  }) {
    final Widget child;
    switch (tabCtr.loadingState.value) {
      case Loading():
        return const SizedBox.shrink();
      case Success(:final response):
        if (response == null || response.isEmpty) {
          return const SizedBox.shrink();
        }
        child = SizedBox(
          height: 180,
          child: ListView.separated(
            itemCount: response.length,
            controller: tabCtr.scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const .only(left: 20, top: 10, right: 20),
            itemBuilder: (context, index) {
              if (index == response.length - 1) {
                tabCtr.onLoadMore();
              }
              return SizedBox(width: 180, child: itemBuilder(response[index]));
            },
            scrollDirection: .horizontal,
            separatorBuilder: (_, _) => const SizedBox(width: 14),
          ),
        );
      case Error(:final errMsg):
        if (errMsg == null) return const SizedBox.shrink();
        child = SizedBox(
          height: 160,
          child: Center(child: Text(errMsg, textAlign: .center)),
        );
    }
    final secondary = theme.colorScheme.secondary;
    return Column(
      children: [
        const SizedBox(height: 12),
        ListTile(
          dense: true,
          onTap: onPushDetail,
          title: Padding(
            padding: const EdgeInsets.only(left: 10),
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${tab.label}  ',
                    style: const TextStyle(fontSize: 16, fontWeight: .bold),
                  ),
                  if (tabCtr.count != null)
                    TextSpan(
                      text: '${tabCtr.count}  ',
                      style: TextStyle(color: secondary),
                    ),
                  WidgetSpan(
                    child: Icon(
                      Icons.arrow_forward_ios,
                      size: 16,
                      color: secondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          trailing: LiquidGlassIconButton(
            size: 34,
            sfSymbol: 'arrow.clockwise',
            symbolSize: 15,
            variant: LiquidGlassVariant.regular,
            tooltip: '刷新',
            onPressed: tabCtr.onRefresh,
            icon: Icon(
              Icons.refresh_rounded,
              size: 18,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        child,
      ],
    );
  }
}
