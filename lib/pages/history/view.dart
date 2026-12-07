import 'package:PiliPlus/common/widgets/appbar/appbar.dart';
import 'package:PiliPlus/common/widgets/flutter/pop_scope.dart';
import 'package:PiliPlus/common/widgets/flutter/refresh_indicator.dart';
import 'package:PiliPlus/common/widgets/gesture/horizontal_drag_gesture_recognizer.dart';
import 'package:PiliPlus/common/widgets/glass/glass.dart';
import 'package:PiliPlus/common/widgets/keep_alive_wrapper.dart';
import 'package:PiliPlus/common/widgets/loading_widget/http_error.dart';
import 'package:PiliPlus/common/widgets/scaffold/simple_scaffold.dart';
import 'package:PiliPlus/common/widgets/scroll_physics.dart'
    show tabBarScrollPhysics;
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/models_new/history/list.dart';
import 'package:PiliPlus/pages/history/base_controller.dart';
import 'package:PiliPlus/pages/history/controller.dart';
import 'package:PiliPlus/pages/history/widgets/item.dart';
import 'package:PiliPlus/utils/extension/scroll_controller_ext.dart';
import 'package:PiliPlus/utils/grid.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key, this.type});

  final String? type;

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage>
    with AutomaticKeepAliveClientMixin, GridMixin {
  late final HistoryController _historyController;

  @override
  void initState() {
    super.initState();
    _historyController = Get.put(
      HistoryController(widget.type),
      tag: widget.type ?? 'all',
    );
  }

  HistoryController currCtr([int? index]) {
    try {
      index ??= _historyController.tabController!.index;
      if (index != 0) {
        return Get.find<HistoryController>(
          tag: _historyController.tabs[index - 1].type,
        );
      }
    } catch (_) {}
    return _historyController;
  }

  @override
  void dispose() {
    Get.delete<HistoryBaseController>();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final padding = MediaQuery.viewPaddingOf(context);
    Widget child = refreshIndicator(
      onRefresh: _historyController.onRefresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        controller: _historyController.scrollController,
        slivers: [
          SliverPadding(
            padding: EdgeInsets.only(
              top: 7,
              bottom: padding.bottom + 100,
            ),
            sliver: Obx(
              () => _buildBody(_historyController.loadingState.value),
            ),
          ),
        ],
      ),
    );
    if (widget.type != null) {
      return child;
    }
    return Obx(
      () {
        final enableMultiSelect =
            _historyController.baseCtr.enableMultiSelect.value;
        return popScope(
          canPop: !enableMultiSelect,
          onPopInvokedWithResult: (didPop, result) {
            if (enableMultiSelect) {
              currCtr().handleSelect();
            }
          },
          child: SimpleScaffold(
            appBar: MultiSelectAppBarWidget(
              visible: enableMultiSelect,
              ctr: currCtr(),
              child: _buildAppBar,
            ),
            body: Padding(
              padding: .only(left: padding.left, right: padding.right),
              child: Obx(() {
                final tabs = _historyController.tabs;
                if (tabs.isEmpty) {
                  return child;
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ?_buildPauseTip,
                    Padding(
                      padding: NativeIOSGlass.isIOS
                          ? const EdgeInsets.fromLTRB(14, 4, 14, 8)
                          : EdgeInsets.zero,
                      child: NativeIOSSegmentedTabBar(
                        labels: [
                          '全部',
                          ...tabs.map((item) => item.name ?? ''),
                        ],
                        controller: _historyController.tabController!,
                        height: 34,
                        onTap: (index) {
                          if (!_historyController
                              .tabController!
                              .indexIsChanging) {
                            currCtr().scrollController.animToTop();
                          } else if (enableMultiSelect) {
                            currCtr(
                              _historyController.tabController!.previousIndex,
                            ).handleSelect();
                          }
                        },
                        fallback: TabBar(
                          controller: _historyController.tabController,
                          onTap: (index) {
                            if (!_historyController
                                .tabController!
                                .indexIsChanging) {
                              currCtr().scrollController.animToTop();
                            } else {
                              if (enableMultiSelect) {
                                currCtr(
                                  _historyController
                                      .tabController!
                                      .previousIndex,
                                ).handleSelect();
                              }
                            }
                          },
                          tabs: [
                            const Tab(text: '全部'),
                            ...tabs.map((item) => Tab(text: item.name)),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: TabBarView(
                        physics: enableMultiSelect
                            ? const NeverScrollableScrollPhysics()
                            : tabBarScrollPhysics,
                        controller: _historyController.tabController,
                        horizontalDragGestureRecognizer:
                            CustomHorizontalDragGestureRecognizer.new,
                        children: [
                          KeepAliveWrapper(child: child),
                          ...tabs.map(
                            (item) => HistoryPage(type: item.type),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              }),
            ),
          ),
        );
      },
    );
  }

  void _clearHistoryAction() {
    _historyController.baseCtr.onClearHistory(
      context,
      () {
        _historyController.loadingState.value = const Success(null);
        if (_historyController.tabController != null) {
          for (final item in _historyController.tabs) {
            try {
              Get.find<HistoryController>(
                tag: item.type,
              ).loadingState.value = const Success(null);
            } catch (_) {}
          }
        }
      },
    );
  }

  AppBar get _buildAppBar => AppBar(
    title: const Text('观看记录'),
    actions: [
      LiquidGlassIconButton(
        tooltip: '搜索',
        sfSymbol: 'magnifyingglass',
        size: 36,
        symbolSize: 16,
        onPressed: () => Get.toNamed('/historySearch'),
        icon: const Icon(Icons.search_outlined),
      ),
      const SizedBox(width: 8),
      Obx(() {
        final isPaused = _historyController.baseCtr.pauseStatus.value;
        return NativeIOSGlassButton(
          symbol: 'ellipsis',
          size: 36,
          symbolSize: 16,
          style: NativeIOSButtonStyle.glass,
          menuItems: [
            NativeIOSMenuItem(
              title: !isPaused ? '暂停观看记录' : '恢复观看记录',
              symbol: !isPaused ? 'pause.circle' : 'play.circle',
            ),
            const NativeIOSMenuItem(
              title: '清空观看记录',
              symbol: 'trash',
              destructive: true,
            ),
            const NativeIOSMenuItem(
              title: '删除已看记录',
              symbol: 'checkmark.circle',
            ),
          ],
          onMenuSelected: (idx) {
            switch (idx) {
              case 0:
                _historyController.baseCtr.onPauseHistory(context);
              case 1:
                _clearHistoryAction();
              case 2:
                currCtr().onDelViewedHistory();
            }
          },
          fallback: PopupMenuButton(
            itemBuilder: (_) => [
              PopupMenuItem(
                onTap: () => _historyController.baseCtr.onPauseHistory(context),
                child: Text(
                  !isPaused ? '暂停观看记录' : '恢复观看记录',
                ),
              ),
              PopupMenuItem(
                onTap: _clearHistoryAction,
                child: const Text('清空观看记录'),
              ),
              PopupMenuItem(
                onTap: currCtr().onDelViewedHistory,
                child: const Text('删除已看记录'),
              ),
            ],
          ),
        );
      }),
      const SizedBox(width: 12),
    ],
  );

  Widget _buildBody(LoadingState<List<HistoryItemModel>?> loadingState) {
    return switch (loadingState) {
      Loading() => gridSkeleton,
      Success(:final response) =>
        response != null && response.isNotEmpty
            ? SliverGrid.builder(
                gridDelegate: gridDelegate,
                itemBuilder: (context, index) {
                  if (index == response.length - 1) {
                    _historyController.onLoadMore();
                  }
                  final item = response[index];
                  return HistoryItem(
                    item: item,
                    ctr: _historyController,
                    onDelete: (kid, business) =>
                        _historyController.delHistory(item),
                  );
                },
                itemCount: response.length,
              )
            : HttpError(onReload: _historyController.onReload),
      Error(:final errMsg) => HttpError(
        errMsg: errMsg,
        onReload: _historyController.onReload,
      ),
    };
  }

  PreferredSizeWidget? get _buildPauseTip {
    if (_historyController.baseCtr.pauseStatus.value) {
      final theme = Theme.of(context).colorScheme;
      return PreferredSize(
        preferredSize: const Size.fromHeight(38),
        child: Container(
          height: 38,
          color: theme.secondaryContainer.withValues(alpha: 0.8),
          padding: const EdgeInsets.only(left: 16, right: 6),
          child: Row(
            children: [
              Expanded(
                child: Text.rich(
                  strutStyle: const StrutStyle(height: 1, leading: 0),
                  style: TextStyle(
                    height: 1,
                    color: theme.onSecondaryContainer,
                  ),
                  TextSpan(
                    children: [
                      WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: Icon(
                          Icons.info_outline,
                          size: 18,
                          color: theme.onSecondaryContainer,
                        ),
                      ),
                      const TextSpan(text: ' 历史记录功能已关闭'),
                    ],
                  ),
                ),
              ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _historyController.baseCtr.onPauseHistory(context),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 6,
                    horizontal: 10,
                  ),
                  child: Text(
                    '点击开启',
                    strutStyle: const StrutStyle(height: 1, leading: 0),
                    style: TextStyle(height: 1, color: theme.primary),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return null;
  }

  @override
  bool get wantKeepAlive => widget.type != null;
}
