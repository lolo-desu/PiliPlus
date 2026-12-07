import 'dart:io';
import 'dart:ui' show ImageFilter;

import 'package:PiliPlus/common/style.dart';
import 'package:PiliPlus/common/widgets/floating_navigation_bar.dart';
import 'package:PiliPlus/common/widgets/flutter/pop_scope.dart';
import 'package:PiliPlus/common/widgets/glass/glass.dart';
import 'package:PiliPlus/common/widgets/image/network_img_layer.dart';
import 'package:PiliPlus/common/widgets/main_layout.dart';
import 'package:PiliPlus/common/widgets/route_aware_mixin.dart';
import 'package:PiliPlus/models/common/nav_bar_config.dart';
import 'package:PiliPlus/pages/home/view.dart';
import 'package:PiliPlus/pages/main/controller.dart';
import 'package:PiliPlus/utils/android/bindings.g.dart';
import 'package:PiliPlus/utils/app_scheme.dart';
import 'package:PiliPlus/utils/desktop/tray_controller.dart';
import 'package:PiliPlus/utils/desktop/window_controller.dart';
import 'package:PiliPlus/utils/extension/theme_ext.dart';
import 'package:PiliPlus/utils/mobile_observer.dart';
import 'package:PiliPlus/utils/page_utils.dart';
import 'package:PiliPlus/utils/platform_utils.dart';
import 'package:PiliPlus/utils/sim_demo_driver.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nativeapi/nativeapi.dart' as nativeapi;

class MainApp extends StatefulWidget {
  const MainApp({super.key});

  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends PopScopeState<MainApp>
    with RouteAware, RouteAwareMixin, WidgetsBindingObserver {
  final _mainController = Get.put(MainController());
  late EdgeInsets _padding;
  late ColorScheme _colorScheme;
  Brightness? _brightness;

  @override
  bool get initCanPop => false;

  @override
  void initState() {
    super.initState();
    addObserverMobile(this);
    if (Platform.isMacOS) {
      HardwareKeyboard.instance.addHandler(_handleKeyEvent);
    }
    if (PlatformUtils.isDesktop) {
      WindowController.instance.init();
      TrayController.instance.init();
    }
    if (!Platform.isMacOS) {
      PiliScheme.init();
    }
    if (const bool.fromEnvironment('SIM_DEMO_SCRIPT')) {
      SimDemoDriver.startIfEnabled();
    } else if (const bool.fromEnvironment('SIM_SMOKE_OPEN_VIDEO')) {
      Future<void>.delayed(const Duration(seconds: 11), () {
        if (!mounted) return;
        PageUtils.toVideoPage(
          bvid: 'BV1GJ411x7h7',
          cid: 137649199,
          cover:
              'https://i0.hdslb.com/bfs/archive/2270387105f7b44f72c3a447c185e962d50f36b1.jpg',
          title: 'MiniBili iOS 26 Liquid Glass Verification',
        );
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _padding = MediaQuery.viewPaddingOf(context);
    _colorScheme = ColorScheme.of(context);
    final brightness = _colorScheme.brightness;
    NetworkImgLayer.reduce =
        NetworkImgLayer.reduceLuxColor != null && brightness.isDark;
    if (PlatformUtils.isDesktop) {
      if (_brightness != brightness) {
        _brightness = brightness;
        nativeapi.Application.instance.setBrightness(
          brightness == .dark ? .dark : .light,
        );
      }
    }
    if (!_mainController.useSideBar) {
      _mainController.useBottomNav = MediaQuery.isPortraitOf(context);
    }
  }

  @override
  void didPopNext() {
    addObserverMobile(this);
    _mainController
      ..checkUnreadDynamic()
      ..checkDefaultSearch(true)
      ..checkUnread(_mainController.useBottomNav);
    super.didPopNext();
  }

  @override
  void didPushNext() {
    removeObserverMobile(this);
    super.didPushNext();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _mainController
        ..checkUnreadDynamic()
        ..checkDefaultSearch(true)
        ..checkUnread(_mainController.useBottomNav);
    }
  }

  @override
  void dispose() {
    if (Platform.isMacOS) {
      HardwareKeyboard.instance.removeHandler(_handleKeyEvent);
    }
    if (PlatformUtils.isDesktop) {
      WindowController.instance.dispose();
      TrayController.instance.dispose();
    }
    removeObserverMobile(this);
    PiliScheme.listener?.cancel();
    GStorage.close();
    super.dispose();
  }

  bool _handleKeyEvent(KeyEvent event) {
    return event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.keyR &&
        HardwareKeyboard.instance.isMetaPressed &&
        _mainController.refreshRecommendations();
  }

  @pragma('vm:prefer-inline')
  static void _onBack() {
    if (Platform.isAndroid) {
      AndroidHelper.back();
    }
  }

  @override
  void onPopInvokedWithResult(bool didPop, Object? result) {
    if (_mainController.directExitOnBack) {
      _onBack();
    } else {
      if (_mainController.selectedIndex.value != 0) {
        _mainController
          ..setIndex(0)
          ..barOffset?.value = 0.0
          ..showBottomBar?.value = true
          ..setSearchBar();
      } else {
        _onBack();
      }
    }
  }

  Widget? get _bottomNav {
    Widget? bottomNav;
    if (_mainController.navigationBars.length > 1) {
      if (NativeIOSGlass.isIOS) {
        bottomNav = Obx(() {
          final dynCount = _mainController.dynCount.value;
          final items = _mainController.navigationBars.map((e) {
            final (symbol, selectedSymbol) = switch (e) {
              NavigationBarType.home => ('house', 'house.fill'),
              NavigationBarType.dynamics => (
                'sparkles.rectangle.stack',
                'sparkles.rectangle.stack.fill',
              ),
              NavigationBarType.mine => (
                'person.crop.circle',
                'person.crop.circle.fill',
              ),
            };
            String? badge;
            if (e == NavigationBarType.dynamics && dynCount > 0) {
              badge = _mainController.dynamicBadgeMode == .number
                  ? dynCount.toString()
                  : '•';
            }
            return NativeIOSTabItem(
              title: e.label,
              symbol: symbol,
              selectedSymbol: selectedSymbol,
              badge: badge,
            );
          }).toList();

          return NativeIOSTabBar(
            items: items,
            selectedIndex: _mainController.selectedIndex.value,
            onSelected: _mainController.setIndex,
            onSearch: () => Get.toNamed('/search'),
          );
        });
      } else if (_mainController.floatingNavBar) {
        bottomNav = Obx(
          () => FloatingNavigationBar(
            onDestinationSelected: _mainController.setIndex,
            selectedIndex: _mainController.selectedIndex.value,
            destinations: _mainController.navigationBars
                .map(
                  (e) => FloatingNavigationDestination(
                    label: e.label,
                    icon: _buildIcon(type: e),
                    selectedIcon: _buildIcon(type: e, selected: true),
                  ),
                )
                .toList(),
          ),
        );
      } else if (_mainController.enableMYBar) {
        bottomNav = _DockedGlassBottomBar(
          child: Obx(
            () => NavigationBar(
              elevation: 0,
              backgroundColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              maintainBottomViewPadding: true,
              onDestinationSelected: _mainController.setIndex,
              selectedIndex: _mainController.selectedIndex.value,
              destinations: _mainController.navigationBars
                  .map(
                    (e) => NavigationDestination(
                      label: e.label,
                      icon: _buildIcon(type: e),
                      selectedIcon: _buildIcon(type: e, selected: true),
                    ),
                  )
                  .toList(),
            ),
          ),
        );
      } else {
        bottomNav = _DockedGlassBottomBar(
          child: Obx(
            () => BottomNavigationBar(
              elevation: 0,
              backgroundColor: Colors.transparent,
              currentIndex: _mainController.selectedIndex.value,
              onTap: _mainController.setIndex,
              iconSize: 16,
              selectedFontSize: 12,
              unselectedFontSize: 12,
              type: .fixed,
              items: _mainController.navigationBars
                  .map(
                    (e) => BottomNavigationBarItem(
                      label: e.label,
                      icon: _buildIcon(type: e),
                      activeIcon: _buildIcon(type: e, selected: true),
                    ),
                  )
                  .toList(),
            ),
          ),
        );
      }

      if (_mainController.hideBottomBar) {
        if (_mainController.barOffset case final barOffset?) {
          return Obx(
            () => FractionalTranslation(
              translation: Offset(
                0.0,
                barOffset.value / Style.topBarHeight,
              ),
              child: bottomNav,
            ),
          );
        }
        if (_mainController.showBottomBar case final showBottomBar?) {
          return Obx(
            () => AnimatedSlide(
              curve: LiquidGlassMotion.fluidCurve,
              duration: LiquidGlassMotion.spring,
              offset: Offset(0, showBottomBar.value ? 0 : 1),
              child: bottomNav,
            ),
          );
        }
      }
    }

    return bottomNav;
  }

  Widget _sideBar() {
    if (_mainController.navigationBars.length > 1) {
      if (MediaQuery.isTabletOf(context) && _mainController.optTabletNav) {
        return Padding(
          padding: const .only(top: 16),
          child: Obx(
            () => DrawerTheme(
              data: DrawerThemeData(
                width: _mainController.hideSideBarLabel ? 76 : 126,
                backgroundColor: Colors.transparent,
                elevation: 0,
                surfaceTintColor: Colors.transparent,
              ),
              child: NavigationDrawer(
                /// apply `lib/scripts/navigation_drawer.patch`
                flex: 5,
                elevation: 0,
                backgroundColor: Colors.transparent,
                surfaceTintColor: Colors.transparent,
                onDestinationSelected: _mainController.setIndex,
                selectedIndex: _mainController.selectedIndex.value,
                header: Expanded(flex: 4, child: userAndSearchVertical()),
                tilePadding: const .symmetric(vertical: 5, horizontal: 10),
                indicatorShape: const StadiumBorder(),
                children: _mainController.navigationBars
                    .map(
                      (e) => NavigationDrawerDestination(
                        label: _mainController.hideSideBarLabel
                            ? Semantics(
                                label: e.label,
                                child: const SizedBox.shrink(),
                              )
                            : Text(e.label),
                        icon: _buildIcon(type: e),
                        selectedIcon: _buildIcon(
                          type: e,
                          selected: true,
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
        );
      }
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Obx(
          () => NavigationRail(
            groupAlignment: 0.5,
            labelType: _mainController.hideSideBarLabel ? .none : .selected,
            leading: userAndSearchVertical(),
            backgroundColor: Colors.transparent,
            onDestinationSelected: _mainController.setIndex,
            selectedIndex: _mainController.selectedIndex.value,
            destinations: _mainController.navigationBars
                .map(
                  (e) => NavigationRailDestination(
                    label: Text(e.label),
                    icon: _buildIcon(type: e),
                    selectedIcon: _buildIcon(type: e, selected: true),
                  ),
                )
                .toList(),
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: SizedBox(
        width: 72,
        child: userAndSearchVertical(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fullBleedHomeIOS =
        NativeIOSGlass.isIOS && _mainController.useBottomNav;
    List<Widget> buildNavPages() => _mainController.navigationBars.map((i) {
      if (fullBleedHomeIOS && i != NavigationBarType.home) {
        return Padding(
          padding: EdgeInsets.only(top: _padding.top),
          child: i.page,
        );
      }
      return i.page;
    }).toList();

    Widget child;
    if (_mainController.mainTabBarView) {
      child = TabBarView(
        controller: _mainController.controller,
        physics: const NeverScrollableScrollPhysics(),
        scrollDirection: _mainController.useBottomNav ? .horizontal : .vertical,
        children: buildNavPages(),
      );
    } else {
      child = PageView(
        controller: _mainController.controller,
        physics: const NeverScrollableScrollPhysics(),
        children: buildNavPages(),
      );
    }

    Widget? sideBar;
    Widget? bottomNav;
    final EdgeInsets padding;
    if (_mainController.useBottomNav) {
      bottomNav = _bottomNav;
      if (bottomNav != null) {
        bottomNav = MediaQuery.removePadding(
          context: context,
          removeTop: true,
          child: bottomNav,
        );
      }
      padding = _padding.copyWith(
        top: fullBleedHomeIOS ? 0 : _padding.top,
        bottom: 0,
      );
    } else {
      sideBar = LiquidGlassSurface(
        variant: LiquidGlassVariant.regular,
        borderRadius: const BorderRadius.all(Radius.circular(24)),
        margin: EdgeInsets.fromLTRB(
          8 + _padding.left,
          8 + _padding.top,
          4,
          8 + _padding.bottom,
        ),
        showShadow: true,
        child: MediaQuery.removePadding(
          context: context,
          removeLeft: true,
          removeTop: true,
          removeBottom: true,
          removeRight: true,
          child: _sideBar(),
        ),
      );
      padding = .only(top: _padding.top, right: _padding.right);
    }

    child = LiquidGlassAmbientBackground(
      child: Material(
        type: MaterialType.transparency,
        child: MainLayout(
          sideBar: sideBar,
          bottomNav: bottomNav,
          body: Padding(padding: padding, child: child),
        ),
      ),
    );

    if (PlatformUtils.isMobile) {
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarBrightness: _colorScheme.brightness,
          statusBarIconBrightness: _colorScheme.brightness.reverse,
          systemStatusBarContrastEnforced: false,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarIconBrightness: _colorScheme.brightness.reverse,
        ),
        child: child,
      );
    }

    return child;
  }

  Widget _buildIcon({required NavigationBarType type, bool selected = false}) {
    final icon = selected ? type.selectIcon : type.icon;
    return type == .dynamics
        ? Obx(
            () {
              final dynCount = _mainController.dynCount.value;
              return Badge(
                isLabelVisible: dynCount > 0,
                label: _mainController.dynamicBadgeMode == .number
                    ? Text(dynCount.toString())
                    : null,
                padding: const .symmetric(horizontal: 6),
                child: icon,
              );
            },
          )
        : icon;
  }

  Widget userAndSearchVertical() {
    return Column(
      children: [
        userAvatar(colorScheme: _colorScheme, mainController: _mainController),
        const SizedBox(height: 8),
        msgBadge(_mainController),
        IconButton(
          tooltip: '搜索',
          icon: const Icon(
            Icons.search_outlined,
            semanticLabel: '搜索',
          ),
          onPressed: () => Get.toNamed('/search'),
        ),
      ],
    );
  }
}

/// Frosted Liquid Glass docked bottom chrome container used when floatingNavBar
/// is disabled. Mirrors [LiquidGlassHeader] with a crisp top hairline border.
class _DockedGlassBottomBar extends StatelessWidget {
  const _DockedGlassBottomBar({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final glass = LiquidGlassTheme.of(context);
    final spec = glass.regular;
    final reduce = LiquidGlassTheme.shouldReduceTransparency(context);
    final fillColor = reduce ? spec.reducedFillColor : spec.fillColor;

    Widget bar = DecoratedBox(
      decoration: BoxDecoration(
        color: fillColor,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            spec.topSheenColor.withValues(alpha: glass.isDark ? 0.08 : 0.30),
            Colors.transparent,
          ],
        ),
        border: Border(
          top: BorderSide(
            color: glass.hairlineColor,
            width: 0.6,
          ),
        ),
      ),
      child: child,
    );

    if (!reduce) {
      bar = ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: spec.blurSigma,
            sigmaY: spec.blurSigma,
            tileMode: TileMode.clamp,
          ),
          child: bar,
        ),
      );
    }

    return bar;
  }
}
