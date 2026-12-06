import 'package:PiliPlus/common/widgets/glass/glass.dart';
import 'package:PiliPlus/common/widgets/scroll_physics.dart' show tabBarView;
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/models/common/dynamic/dynamics_type.dart';
import 'package:PiliPlus/models/common/dynamic/up_panel_position.dart';
import 'package:PiliPlus/models/dynamics/up.dart';
import 'package:PiliPlus/pages/common/common_page.dart';
import 'package:PiliPlus/pages/dynamics/controller.dart';
import 'package:PiliPlus/pages/dynamics/widgets/up_panel.dart';
import 'package:PiliPlus/pages/dynamics_create/view.dart';
import 'package:PiliPlus/pages/dynamics_tab/view.dart';
import 'package:PiliPlus/pages/main/controller.dart';
import 'package:PiliPlus/utils/extension/get_ext.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart' hide DraggableScrollableSheet;

class DynamicsPage extends StatefulWidget {
  const DynamicsPage({super.key});

  @override
  State<DynamicsPage> createState() => _DynamicsPageState();
}

class _DynamicsPageState extends CommonPageState<DynamicsPage>
    with AutomaticKeepAliveClientMixin {
  final _dynamicsController = Get.putOrFind(DynamicsController.new);
  UpPanelPosition get upPanelPosition => _dynamicsController.upPanelPosition;
  late final MainController _mainController = Get.find<MainController>();

  @override
  bool get wantKeepAlive => true;

  Widget _createDynamicBtn(ColorScheme colorScheme, {bool isRight = true}) =>
      Padding(
        padding: isRight ? const .only(right: 12) : const .only(left: 12),
        child: NativeIOSGlassButton(
          symbol: 'plus',
          size: 36,
          symbolSize: 16,
          style: NativeIOSButtonStyle.prominent,
          tintColor: colorScheme.primary,
          onPressed: () => CreateDynPanel.onCreateDyn(context),
          fallback: LiquidGlassIconButton(
            size: 36,
            variant: LiquidGlassVariant.prominent,
            tintColor: colorScheme.primary,
            enableBlur: false,
            tooltip: '发布动态',
            onPressed: () => CreateDynPanel.onCreateDyn(context),
            icon: Icon(
              Icons.add_rounded,
              size: 20,
              color: colorScheme.primary,
            ),
          ),
        ),
      );

  Widget upPanelPart(ColorScheme colorScheme) {
    final glass = LiquidGlassTheme.of(context);
    final isTop = upPanelPosition == .top;
    final isDrawer = upPanelPosition.index > 2;
    final content = NotificationListener<ScrollEndNotification>(
      onNotification: (notification) {
        final metrics = notification.metrics;
        if (metrics.pixels >= metrics.maxScrollExtent - 300) {
          _dynamicsController.onLoadMore();
        }
        return false;
      },
      child: Obx(
        () => _buildUpPanel(_dynamicsController.loadingState.value),
      ),
    );

    if (isTop) {
      return LiquidGlassHeader(
        variant: LiquidGlassVariant.subtle,
        enableBlur: false,
        showBottomHairline: true,
        child: SizedBox(
          height: 78,
          child: content,
        ),
      );
    }

    if (isDrawer) {
      final isLeft = upPanelPosition == .leftDrawer;
      return SafeArea(
        child: LiquidGlassSurface(
          variant: LiquidGlassVariant.regular,
          width: 72,
          margin: const EdgeInsets.symmetric(vertical: 8),
          borderRadius: isLeft
              ? const BorderRadius.horizontal(right: Radius.circular(24))
              : const BorderRadius.horizontal(left: Radius.circular(24)),
          showShadow: true,
          child: content,
        ),
      );
    }

    final isLeftFixed = upPanelPosition == .leftFixed;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: glass.subtle.fillColor.withValues(
          alpha: glass.isDark ? 0.35 : 0.45,
        ),
        border: Border(
          right: isLeftFixed
              ? BorderSide(color: glass.hairlineColor, width: 0.6)
              : BorderSide.none,
          left: !isLeftFixed
              ? BorderSide(color: glass.hairlineColor, width: 0.6)
              : BorderSide.none,
        ),
      ),
      child: SizedBox(
        width: 68,
        child: content,
      ),
    );
  }

  Widget _buildUpPanel(LoadingState<FollowUpModel> upState) {
    return switch (upState) {
      Loading() => const SizedBox.shrink(),
      Success(:final response) => UpPanel(
        upData: response,
        dynamicsController: _dynamicsController,
      ),
      Error() => Center(
        child: IconButton(
          icon: const Icon(Icons.refresh),
          onPressed: _dynamicsController.onReload,
        ),
      ),
    };
  }

  bool get checkPage =>
      _mainController.navigationBars[0] != .dynamics &&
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
  Widget build(BuildContext context) {
    super.build(context);
    final colorScheme = ColorScheme.of(context);

    Widget? drawer;
    Widget? endDrawer;

    Widget? leading;
    Widget actions;

    Widget child = tabBarView(
      controller: _dynamicsController.tabController,
      children: DynamicsTabType.values
          .map((e) => DynamicsTabPage(dynamicsType: e))
          .toList(),
    );

    switch (upPanelPosition) {
      case .top:
        child = Column(
          children: [
            upPanelPart(colorScheme),
            Expanded(child: child),
          ],
        );
        actions = _createDynamicBtn(colorScheme);
      case .leftFixed:
        child = Row(
          children: [
            upPanelPart(colorScheme),
            Expanded(child: child),
          ],
        );
        actions = _createDynamicBtn(colorScheme);
      case .rightFixed:
        child = Row(
          children: [
            Expanded(child: child),
            upPanelPart(colorScheme),
          ],
        );
        actions = _createDynamicBtn(colorScheme);
      case .leftDrawer:
        drawer = upPanelPart(colorScheme);
        actions = _createDynamicBtn(colorScheme);
        leading = const DrawerButton();
      case .rightDrawer:
        endDrawer = upPanelPart(colorScheme);
        leading = _createDynamicBtn(colorScheme, isRight: false);
        actions = const EndDrawerButton();
    }

    return Scaffold(
      primary: false,
      resizeToAvoidBottomInset: false,
      backgroundColor: Colors.transparent,
      appBar: PreferredSize(
        preferredSize: const .fromHeight(54),
        child: LiquidGlassHeader(
          variant: LiquidGlassVariant.regular,
          showBottomHairline: false,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            children: [
              ?leading,
              Expanded(
                child: NativeIOSGlassTabStrip(
                  labels: DynamicsTabType.values.map((e) => e.label).toList(),
                  controller: _dynamicsController.tabController,
                  height: 42,
                  onTap: (index) {
                    if (!_dynamicsController.tabController.indexIsChanging) {
                      _dynamicsController.animateToTop();
                    }
                  },
                  fallback: SizedBox(
                    height: 40,
                    child: TabBar(
                      dividerHeight: 0,
                      isScrollable: true,
                      tabAlignment: .start,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      dividerColor: Colors.transparent,
                      labelColor: colorScheme.primary,
                      controller: _dynamicsController.tabController,
                      unselectedLabelColor: colorScheme.onSurfaceVariant,
                      labelStyle:
                          TabBarTheme.of(context).labelStyle
                              ?.copyWith(fontSize: 13.5) ??
                          const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                      tabs: DynamicsTabType.values
                          .map((e) => Tab(text: e.label))
                          .toList(),
                      onTap: (index) {
                        if (!_dynamicsController
                            .tabController
                            .indexIsChanging) {
                          _dynamicsController.animateToTop();
                        }
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              actions,
            ],
          ),
        ),
      ),
      drawer: drawer,
      endDrawer: endDrawer,
      body: onBuild(child),
    );
  }
}
