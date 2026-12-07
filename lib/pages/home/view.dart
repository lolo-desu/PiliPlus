import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:PiliPlus/common/style.dart';
import 'package:PiliPlus/common/widgets/custom_height_widget.dart';
import 'package:PiliPlus/common/widgets/glass/glass.dart';
import 'package:PiliPlus/common/widgets/image/network_img_layer.dart';
import 'package:PiliPlus/common/widgets/scroll_physics.dart' show tabBarView;
import 'package:PiliPlus/pages/common/common_page.dart';
import 'package:PiliPlus/pages/home/controller.dart';
import 'package:PiliPlus/pages/main/controller.dart';
import 'package:PiliPlus/pages/mine/controller.dart';
import 'package:PiliPlus/utils/extension/get_ext.dart';
import 'package:PiliPlus/utils/feed_back.dart';
import 'package:get/get.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends CommonPageState<HomePage>
    with AutomaticKeepAliveClientMixin {
  late ColorScheme _colorScheme;
  final _homeController = Get.putOrFind(HomeController.new);
  final _mainController = Get.find<MainController>();

  @override
  bool get needsCorrection => _homeController.hideTopBar;

  @override
  bool get wantKeepAlive => true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _colorScheme = ColorScheme.of(context);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final showTopBar =
        !_mainController.useSideBar && MediaQuery.isPortraitOf(context);
    Widget tabBar;
    if (_homeController.tabs.length > 1) {
      tabBar = Padding(
        padding: const EdgeInsets.only(top: 2, bottom: 8),
        child: SizedBox(
          height: 44,
          width: double.infinity,
          child: TabBar(
            controller: _homeController.tabController,
            tabs: _homeController.tabs.map((e) => Tab(text: e.label)).toList(),
            isScrollable: true,
            dividerColor: Colors.transparent,
            dividerHeight: 0,
            tabAlignment: TabAlignment.center,
            onTap: (_) {
              feedBack();
              if (!_homeController.tabController.indexIsChanging) {
                _homeController.animateToTop();
              }
            },
          ),
        ),
      );
      if (_homeController.hideTopBar &&
          _mainController.barHideType == .instant) {
        tabBar = Material(
          type: .transparency,
          child: tabBar,
        );
      }
    } else {
      tabBar = const SizedBox(height: 6);
    }
    if (NativeIOSGlass.isIOS && showTopBar) {
      // Apple iOS 26 / MiniBili full-bleed scrollEdgeEffect floating top bar:
      // video feed extends all the way behind the Dynamic Island / status bar
      // and floating UIGlassEffect category capsule, refracting live through
      // the glass and softly dissolving at the very top edge.
      final tabLabels = _homeController.tabs.map((e) => e.label).toList();
      final glass = LiquidGlassTheme.of(context);
      final mq = MediaQuery.of(context);
      final statusTop = mq.viewPadding.top;
      final topOverlayHeight = statusTop + 56.0;
      final naturalStripWidth = tabLabels.fold<double>(
        24.0,
        (sum, label) => sum + label.length * 16.0 + 28.0,
      );
      return Stack(
        fit: StackFit.expand,
        children: [
          MediaQuery(
            data: mq.copyWith(
              padding: mq.padding.copyWith(top: topOverlayHeight),
            ),
            child: onBuild(
              tabBarView(
                controller: _homeController.tabController,
                children: _homeController.tabs.map((e) => e.page).toList(),
              ),
            ),
          ),
          // Apple iOS 26 / MiniBili C2-continuous progressive scrollEdgeEffect
          // behind Dynamic Island & floating category capsule: 3 overlapping
          // cosine-feathered BackdropFilter bands + 9-stop smoothstep veil so
          // blur and tint dissolve to exact 0.0 with ZERO visible boundary line.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: statusTop + 72,
            child: IgnorePointer(
              child: _ProgressiveTopEdgeBlur(
                statusTop: statusTop,
                canvasColor: glass.canvasColor,
                isDark: glass.isDark,
              ),
            ),
          ),
          Positioned(
            top: statusTop + 6,
            left: 14,
            right: 14,
            child: Row(
              children: [
                if (_homeController.tabs.length > 1)
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: naturalStripWidth,
                        ),
                        child: NativeIOSGlassTabStrip(
                          labels: tabLabels,
                          controller: _homeController.tabController,
                          height: 44,
                          onTap: (_) {
                            feedBack();
                            if (!_homeController
                                .tabController
                                .indexIsChanging) {
                              _homeController.animateToTop();
                            }
                          },
                          fallback: const SizedBox.shrink(),
                        ),
                      ),
                    ),
                  )
                else
                  searchBar(),
                const SizedBox(width: 10),
                msgBadge(_mainController),
                if (_mainController.accountService.isLogin.value)
                  const SizedBox(width: 8),
                userAvatar(
                  colorScheme: _colorScheme,
                  mainController: _mainController,
                ),
              ],
            ),
          ),
        ],
      );
    }

    return Column(
      children: [
        if (showTopBar) customAppBar(),
        tabBar,
        Expanded(
          child: onBuild(
            tabBarView(
              controller: _homeController.tabController,
              children: _homeController.tabs.map((e) => e.page).toList(),
            ),
          ),
        ),
      ],
    );
  }

  Widget customAppBar() {
    const padding = EdgeInsets.fromLTRB(14, 9, 14, 9);
    final child = Row(
      children: [
        searchBar(),
        const SizedBox(width: 8),
        msgBadge(_mainController),
        const SizedBox(width: 8),
        userAvatar(colorScheme: _colorScheme, mainController: _mainController),
      ],
    );
    if (_homeController.hideTopBar) {
      if (_mainController.barOffset case final barOffset?) {
        return Obx(
          () {
            final offset = barOffset.value;
            return CustomHeightWidget(
              offset: Offset(0, -offset),
              height: Style.topBarHeight - offset,
              child: Padding(
                padding: padding,
                child: child,
              ),
            );
          },
        );
      }
      if (_homeController.showTopBar case final showTopBar?) {
        return Obx(() {
          final showSearchBar = showTopBar.value;
          return AnimatedOpacity(
            opacity: showSearchBar ? 1 : 0,
            duration: const Duration(milliseconds: 300),
            child: AnimatedContainer(
              curve: Curves.easeInOutCubicEmphasized,
              duration: const Duration(milliseconds: 500),
              height: showSearchBar ? Style.topBarHeight : 0,
              padding: padding,
              child: child,
            ),
          );
        });
      }
    }
    return Container(
      height: Style.topBarHeight,
      padding: padding,
      child: child,
    );
  }

  Widget searchBar() {
    return Expanded(
      child: LiquidGlassPill(
        variant: LiquidGlassVariant.prominent,
        height: 42,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        enableBlur: NativeIOSGlass.isIOS,
        showShadow: false,
        onTap: () => Get.toNamed(
          '/search',
          parameters: _homeController.enableSearchWord
              ? {'hintText': _homeController.defaultSearch.value}
              : null,
        ),
        child: Row(
          children: [
            Icon(
              Icons.search_rounded,
              size: 20,
              color: _colorScheme.onSurfaceVariant,
              semanticLabel: '搜索',
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Obx(
                () => Text(
                  _homeController.defaultSearch.value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    color: _colorScheme.outline,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }
}

Widget userAvatar({
  required ColorScheme colorScheme,
  required MainController mainController,
}) {
  return Semantics(
    label: "我的",
    child: Obx(
      () {
        if (mainController.accountService.isLogin.value) {
          return Builder(
            builder: (context) {
              final glass = LiquidGlassTheme.of(context);
              return Stack(
                clipBehavior: .none,
                children: [
                  LiquidGlassSurface(
                    variant: LiquidGlassVariant.regular,
                    isCapsule: true,
                    width: 38,
                    height: 38,
                    padding: const EdgeInsets.all(2),
                    enableBlur: NativeIOSGlass.isIOS,
                    showShadow: false,
                    onTap: mainController.toMinePage,
                    child: Center(
                      child: NetworkImgLayer(
                        type: .avatar,
                        width: 34,
                        height: 34,
                        src: mainController.accountService.face.value,
                      ),
                    ),
                  ),
                  Positioned(
                    right: -3,
                    bottom: -3,
                    child: Obx(
                      () => MineController.anonymity.value
                          ? IgnorePointer(
                              child: Container(
                                padding: const .all(2.5),
                                decoration: BoxDecoration(
                                  shape: .circle,
                                  color: colorScheme.secondaryContainer,
                                  border: Border.all(
                                    color: glass.cardBorderColor,
                                    width: 0.75,
                                  ),
                                ),
                                child: Icon(
                                  size: 13,
                                  MdiIcons.incognito,
                                  color: colorScheme.onSecondaryContainer,
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ),
                ],
              );
            },
          );
        }
        return NativeIOSGlassButton(
          symbol: 'person.fill',
          size: 38,
          style: NativeIOSButtonStyle.glass,
          foregroundColor: colorScheme.primary,
          onPressed: mainController.toMinePage,
          fallback: LiquidGlassIconButton(
            size: 38,
            variant: LiquidGlassVariant.subtle,
            enableBlur: false,
            tooltip: '点击登录',
            onPressed: mainController.toMinePage,
            icon: Icon(
              Icons.person_rounded,
              size: 20,
              color: colorScheme.primary,
            ),
          ),
        );
      },
    ),
  );
}

Widget msgBadge(MainController mainController) {
  return Obx(
    () {
      if (mainController.accountService.isLogin.value) {
        final count = mainController.msgUnReadCount.value;
        final isNumBadge = mainController.msgBadgeMode == .number;
        return Badge(
          isLabelVisible:
              mainController.msgBadgeMode != .hidden && count != null,
          alignment: isNumBadge
              ? const Alignment(0.55, -0.85)
              : const Alignment(0.85, -0.85),
          label: isNumBadge && count != null ? Text(count) : null,
          child: NativeIOSGlassButton(
            symbol: 'bell',
            size: 38,
            style: NativeIOSButtonStyle.glass,
            onPressed: () {
              mainController
                ..clearUnreadMsg()
                ..lastCheckUnreadAt = DateTime.now().millisecondsSinceEpoch;
              Get.toNamed('/whisper');
            },
            fallback: LiquidGlassIconButton(
              size: 38,
              variant: LiquidGlassVariant.subtle,
              enableBlur: false,
              tooltip: '消息',
              onPressed: () {
                mainController
                  ..clearUnreadMsg()
                  ..lastCheckUnreadAt = DateTime.now().millisecondsSinceEpoch;
                Get.toNamed('/whisper');
              },
              icon: const Icon(Icons.notifications_none_rounded, size: 20),
            ),
          ),
        );
      }
      return const SizedBox.shrink();
    },
  );
}

/// Seamless Apple iOS 26 C2-continuous progressive top scroll-edge blur.
///
/// Stacks 3 overlapping cosine-feathered `ShaderMask(dstIn)` + `BackdropFilter`
/// bands (whose alpha reaches exact `0.0` before the bottom clip boundary) plus
/// a 9-stop smoothstep canvas veil so neither the blur nor the atmospheric tint
/// ever creates a visible horizontal boundary line over scrolling cards.
class _ProgressiveTopEdgeBlur extends StatelessWidget {
  const _ProgressiveTopEdgeBlur({
    required this.statusTop,
    required this.canvasColor,
    required this.isDark,
  });

  final double statusTop;
  final Color canvasColor;
  final bool isDark;

  static const _stops = <double>[
    0.0,
    0.125,
    0.25,
    0.375,
    0.50,
    0.625,
    0.75,
    0.875,
    1.0,
  ];

  static final List<Color> _cosineMaskColors = List<Color>.unmodifiable([
    for (final s in _stops)
      Color.fromARGB(
        s >= 0.96
            ? 0
            : (255.0 * math.pow(0.5 * (1.0 + math.cos(math.pi * s)), 1.5))
                  .round()
                  .clamp(0, 255),
        255,
        255,
        255,
      ),
  ]);

  Widget _featheredBand({
    required double height,
    required double sigma,
  }) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: height,
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (bounds) => LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: _cosineMaskColors,
          stops: _stops,
        ).createShader(bounds),
        child: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: sigma,
              sigmaY: sigma,
              tileMode: TileMode.clamp,
            ),
            child: const ColoredBox(color: Colors.transparent),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final peakAlpha = isDark ? 0.62 : 0.54;
    final veilColors = <Color>[
      for (final s in _stops)
        canvasColor.withValues(
          alpha:
              peakAlpha * math.pow(0.5 * (1.0 + math.cos(math.pi * s)), 1.75),
        ),
    ];

    return Stack(
      fit: StackFit.expand,
      children: [
        _featheredBand(height: statusTop + 68, sigma: 3.5),
        _featheredBand(height: statusTop + 44, sigma: 8.5),
        _featheredBand(height: statusTop + 22, sigma: 16.0),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: veilColors,
              stops: _stops,
            ),
          ),
        ),
      ],
    );
  }
}
