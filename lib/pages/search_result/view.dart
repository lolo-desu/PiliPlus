import 'package:PiliPlus/common/widgets/glass/glass.dart';
import 'package:PiliPlus/common/widgets/scaffold/simple_scaffold.dart';
import 'package:PiliPlus/common/widgets/scroll_physics.dart' show tabBarView;
import 'package:PiliPlus/common/widgets/view_safe_area.dart';
import 'package:PiliPlus/models/common/search/search_type.dart';
import 'package:PiliPlus/pages/search/controller.dart';
import 'package:PiliPlus/pages/search_panel/all/view.dart';
import 'package:PiliPlus/pages/search_panel/article/view.dart';
import 'package:PiliPlus/pages/search_panel/live/view.dart';
import 'package:PiliPlus/pages/search_panel/pgc/view.dart';
import 'package:PiliPlus/pages/search_panel/user/view.dart';
import 'package:PiliPlus/pages/search_panel/video/view.dart';
import 'package:PiliPlus/pages/search_result/controller.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

class SearchResultPage extends StatefulWidget {
  const SearchResultPage({super.key});

  @override
  State<SearchResultPage> createState() => _SearchResultPageState();
}

class _SearchResultPageState extends State<SearchResultPage>
    with SingleTickerProviderStateMixin {
  late SearchResultController _searchResultController;
  late TabController _tabController;
  final String _tag = DateTime.now().millisecondsSinceEpoch.toString();
  final bool _isFromSearch = Get.arguments?['fromSearch'] ?? false;
  SSearchController? sSearchController;

  @override
  void initState() {
    super.initState();
    _searchResultController = Get.put(
      SearchResultController(),
      tag: _tag,
    );

    _tabController = TabController(
      vsync: this,
      initialIndex: Get.arguments?['initIndex'] ?? 0,
      length: SearchType.actives.length,
    );

    if (_isFromSearch) {
      try {
        sSearchController = Get.find<SSearchController>(
          tag: Get.parameters['tag'],
        );
        _tabController.addListener(listener);
      } catch (_) {}
    }
  }

  void listener() {
    sSearchController?.initIndex = _tabController.index;
  }

  @override
  void dispose() {
    _tabController
      ..removeListener(listener)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final glass = LiquidGlassTheme.of(context);
    return SimpleScaffold(
      appBar: AppBar(
        title: Padding(
          padding: const .only(right: 14),
          child: LiquidGlassPill(
            variant: LiquidGlassVariant.prominent,
            height: 40,
            padding: const .symmetric(horizontal: 14),
            enableBlur: NativeIOSGlass.isIOS,
            showShadow: false,
            onTap: () {
              if (_isFromSearch) {
                Get.back(result: true);
              } else {
                Get.offNamed(
                  '/search',
                  parameters: {'text': _searchResultController.keyword},
                );
              }
            },
            child: Row(
              children: [
                Icon(
                  Icons.search_rounded,
                  size: 18,
                  color: theme.colorScheme.outline,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _searchResultController.keyword,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: ViewSafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LiquidGlassHeader(
              variant: LiquidGlassVariant.regular,
              showBottomHairline: false,
              padding: const .symmetric(horizontal: 12, vertical: 6),
              child: NativeIOSGlassTabStrip(
                labels: SearchType.actives.map((e) => e.label).toList(),
                controller: _tabController,
                height: 42,
                onTap: (index) {
                  if (!_tabController.indexIsChanging) {
                    if (_searchResultController.toTopIndex.value == index) {
                      _searchResultController.toTopIndex.refresh();
                    } else {
                      _searchResultController.toTopIndex.value = index;
                    }
                  }
                },
                fallback: SizedBox(
                  height: 38,
                  width: double.infinity,
                  child: TabBar(
                    overlayColor: const WidgetStatePropertyAll(
                      Colors.transparent,
                    ),
                    splashFactory: NoSplash.splashFactory,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    controller: _tabController,
                    tabs: SearchType.actives
                        .map(
                          (item) => Obx(
                            () {
                              int count =
                                  _searchResultController.count[item.index];
                              return Tab(
                                text:
                                    '${item.label}${count != -1 ? ' ${count > 99 ? '99+' : count}' : ''}',
                              );
                            },
                          ),
                        )
                        .toList(),
                    isScrollable: true,
                    indicator: LiquidGlassTabIndicator(
                      fillColor: glass.pillActiveColor,
                      borderColor: glass.pillActiveBorderColor,
                      shadowColor: glass.isDark
                          ? const Color(0x36000000)
                          : const Color(0x16000000),
                      insets: const EdgeInsets.symmetric(
                        horizontal: 3,
                        vertical: 4,
                      ),
                    ),
                    indicatorSize: TabBarIndicatorSize.tab,
                    labelColor: theme.colorScheme.primary,
                    labelStyle:
                        TabBarTheme.of(
                          context,
                        ).labelStyle?.copyWith(fontSize: 13) ??
                        const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                    dividerColor: Colors.transparent,
                    dividerHeight: 0,
                    unselectedLabelColor: theme.colorScheme.onSurfaceVariant,
                    tabAlignment: TabAlignment.start,
                    onTap: (index) {
                      if (!_tabController.indexIsChanging) {
                        if (_searchResultController.toTopIndex.value == index) {
                          _searchResultController.toTopIndex.refresh();
                        } else {
                          _searchResultController.toTopIndex.value = index;
                        }
                      }
                    },
                  ),
                ),
              ),
            ),
            Expanded(
              child: tabBarView(
                controller: _tabController,
                children: SearchType.actives
                    .map(
                      (item) => switch (item) {
                        .all => SearchAllPanel(
                          tag: _tag,
                          searchType: item,
                          keyword: _searchResultController.keyword,
                        ),
                        .video => SearchVideoPanel(
                          tag: _tag,
                          searchType: item,
                          keyword: _searchResultController.keyword,
                        ),
                        .media_bangumi || .media_ft => SearchPgcPanel(
                          tag: _tag,
                          searchType: item,
                          keyword: _searchResultController.keyword,
                        ),
                        .live_room => SearchLivePanel(
                          tag: _tag,
                          searchType: item,
                          keyword: _searchResultController.keyword,
                        ),
                        .bili_user => SearchUserPanel(
                          tag: _tag,
                          searchType: item,
                          keyword: _searchResultController.keyword,
                        ),
                        .article => SearchArticlePanel(
                          tag: _tag,
                          searchType: item,
                          keyword: _searchResultController.keyword,
                        ),
                      },
                    )
                    .toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
