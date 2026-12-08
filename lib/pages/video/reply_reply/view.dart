import 'package:PiliPlus/common/skeleton/video_reply.dart';
import 'package:PiliPlus/common/sliver_single_child_delegate.dart';
import 'package:PiliPlus/common/style.dart';
import 'package:PiliPlus/common/widgets/dialog/dialog.dart';
import 'package:PiliPlus/common/widgets/flutter/refresh_indicator.dart';
import 'package:PiliPlus/common/widgets/glass/glass.dart';
import 'package:PiliPlus/common/widgets/loading_widget/http_error.dart';
import 'package:PiliPlus/common/widgets/scaffold/bottom_sheet.dart'
    show kBottomSheetDragHeight;
import 'package:PiliPlus/common/widgets/scaffold/mini_scaffold.dart';
import 'package:PiliPlus/common/widgets/scaffold/simple_scaffold.dart';
import 'package:PiliPlus/common/widgets/simple_colored_box.dart';
import 'package:PiliPlus/common/widgets/sliver/sliver_pinned_header.dart';
import 'package:PiliPlus/common/widgets/view_safe_area.dart';
import 'package:PiliPlus/grpc/bilibili/main/community/reply/v1.pb.dart'
    show ReplyInfo;
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/pages/common/reply/reply_footer_mixin.dart';
import 'package:PiliPlus/pages/common/slide/common_slide_page.dart';
import 'package:PiliPlus/pages/video/reply/widgets/reply_item_grpc.dart';
import 'package:PiliPlus/pages/video/reply_reply/controller.dart';
import 'package:PiliPlus/utils/app_scheme.dart';
import 'package:PiliPlus/utils/extension/widget_ext.dart';
import 'package:PiliPlus/utils/num_utils.dart';
import 'package:PiliPlus/utils/utils.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoActivityIndicator;
import 'package:extended_nested_scroll_view/extended_nested_scroll_view.dart';
import 'package:fixnum/fixnum.dart' show Int64;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:super_sliver_list/super_sliver_list.dart';

class VideoReplyReplyPanel extends CommonSlidePage {
  const VideoReplyReplyPanel({
    super.key,
    super.enableSlide,
    this.id,
    required this.oid,
    required this.rpid,
    this.dialog,
    this.firstFloor,
    required this.isVideoDetail,
    required this.replyType,
    this.isNested = false,
    this.upMid,
  });
  final int? id;
  final int oid;
  final int rpid;
  final int? dialog;
  final ReplyInfo? firstFloor;
  final bool isVideoDetail;
  final int replyType;
  final bool isNested;
  final Int64? upMid;

  static Future<void>? toReply({
    required int oid,
    required int rootId,
    int? rpId,
    required int type,
    Uri? uri,
  }) {
    return Get.to(
      arguments: {
        'oid': oid,
        'rpid': rootId,
        'id': ?rpId,
        'type': type,
        'enterUri': ?uri?.toString(), // save panel
      },
      () => SimpleScaffold(
        appBar: AppBar(
          title: const Text('评论详情'),
          actions: [
            IconButton(
              tooltip: '前往',
              onPressed: uri == null
                  ? null
                  : () => PiliScheme.routePush(uri, businessId: type),
              icon: const Icon(Icons.open_in_browser),
            ),
          ],
        ),
        body: ViewSafeArea(
          child: VideoReplyReplyPanel(
            enableSlide: false,
            oid: oid,
            rpid: rootId,
            isVideoDetail: false,
            replyType: type,
            firstFloor: null,
            id: rpId,
          ),
        ).constraintWidth(),
      ),
    );
  }

  @override
  State<VideoReplyReplyPanel> createState() => _VideoReplyReplyPanelState();
}

class _VideoReplyReplyPanelState extends State<VideoReplyReplyPanel>
    with SingleTickerProviderStateMixin, CommonSlideMixin, ReplyFooterMixin {
  @override
  late final VideoReplyReplyController controller;
  late final _tag = Utils.makeHeroTag('${widget.rpid}${widget.dialog}');
  @override
  ColorScheme get colorScheme => theme.colorScheme;
  late final bool isDialogue = widget.dialog != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scrollSontroller = PrimaryScrollController.of(context);
    controller
      ..didChangeDependencies(context)
      ..nestedController = scrollSontroller is ExtendedNestedScrollController
          ? scrollSontroller
          : null;
  }

  @override
  void initState() {
    super.initState();
    controller = Get.put(
      VideoReplyReplyController(
        hasRoot: widget.firstFloor != null,
        id: widget.id,
        oid: widget.oid,
        rpid: widget.rpid,
        dialog: widget.dialog,
        replyType: widget.replyType,
      ),
      tag: _tag,
    );
  }

  @override
  void dispose() {
    Get.delete<VideoReplyReplyController>(tag: _tag);
    super.dispose();
  }

  @override
  Widget buildPage() {
    Widget child() => enableSlide ? slideList() : buildList();
    final isGlassSheet = widget.isVideoDetail && NativeIOSGlass.isIOS;
    final isDark = theme.brightness == Brightness.dark;
    final sheetBg = isGlassSheet ? Colors.transparent : theme.canvasColor;
    return SimpleColoredBox(
      color: sheetBg,
      child: MiniScaffold(
        body: widget.isVideoDetail
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (isGlassSheet)
                    SizedBox(
                      height: 64,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
                        child: Column(
                          children: [
                            const LiquidGlassDragHandle(),
                            const SizedBox(height: 8),
                            Expanded(
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () {
                                        NativeIOSGlass.hapticSelection();
                                        Get.back();
                                      },
                                      child: Container(
                                        width: 60,
                                        height: 32,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: isDark
                                              ? Colors.white.withValues(
                                                  alpha: 0.10,
                                                )
                                              : Colors.black.withValues(
                                                  alpha: 0.06,
                                                ),
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                          border: Border.all(
                                            color: isDark
                                                ? Colors.white.withValues(
                                                    alpha: 0.12,
                                                  )
                                                : Colors.black.withValues(
                                                    alpha: 0.06,
                                                  ),
                                            width: 0.5,
                                          ),
                                        ),
                                        child: Text(
                                          '关闭',
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w600,
                                            color: colorScheme.primary,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  Text(
                                    isDialogue ? '对话列表' : '评论详情',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: colorScheme.onSurface,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    Container(
                      height: 45,
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            width: 1,
                            color: theme.dividerColor.withValues(alpha: 0.1),
                          ),
                        ),
                      ),
                      padding: const EdgeInsets.only(left: 12, right: 2),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Text(isDialogue ? '对话列表' : '评论详情'),
                          IconButton(
                            tooltip: '关闭',
                            icon: const Icon(Icons.close, size: 20),
                            onPressed: Get.back,
                          ),
                        ],
                      ),
                    ),
                  Expanded(child: child()),
                ],
              )
            : child(),
      ),
    );
  }

  ReplyInfo? get firstFloor => widget.firstFloor ?? controller.firstFloor.value;

  ScrollController get scrollController =>
      controller.nestedController ?? controller.scrollController;

  @override
  Widget buildList() {
    return refreshIndicator(
      onRefresh: controller.onRefresh,
      isClampingScrollPhysics: widget.isNested,
      child: CustomScrollView(
        key: ValueKey(scrollController.hashCode),
        controller: scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          if (!isDialogue) ...[
            if ((widget.firstFloor ?? controller.firstFloor.value)
                case final firstFloor?)
              _header(firstFloor)
            else
              Obx(() {
                final firstFloor = controller.firstFloor.value;
                if (firstFloor == null) {
                  return const SliverToBoxAdapter();
                }
                return _header(firstFloor);
              }),
            _sortWidget(theme.colorScheme),
          ],
          Obx(
            () => _buildBody(controller.loadingState.value),
          ),
        ],
      ),
    );
  }

  Widget _header(ReplyInfo firstFloor) {
    final isGlassSheet = widget.isVideoDetail && NativeIOSGlass.isIOS;
    final replyItem = ReplyItemGrpc(
      replyItem: firstFloor,
      replyLevel: 2,
      needDivider: false,
      onReply: (replyItem) => controller.onReply(replyItem, index: -1),
      upMid: widget.upMid ?? controller.upMid,
      onCheckReply: controller.onCheckReply,
    );
    if (isGlassSheet) {
      final isDark = theme.brightness == Brightness.dark;
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : Colors.black.withValues(alpha: 0.045),
              borderRadius: const BorderRadius.all(Radius.circular(16)),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.13)
                    : Colors.black.withValues(alpha: 0.05),
                width: 0.5,
              ),
            ),
            child: ClipRRect(
              borderRadius: const BorderRadius.all(Radius.circular(16)),
              child: replyItem,
            ),
          ),
        ),
      );
    }
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(child: replyItem),
        SliverToBoxAdapter(
          child: Divider(
            height: 20,
            color: theme.dividerColor.withValues(alpha: 0.1),
            thickness: 6,
          ),
        ),
      ],
    );
  }

  Widget _sortWidget(ColorScheme colorScheme) {
    final isGlassSheet = widget.isVideoDetail && NativeIOSGlass.isIOS;
    final isDark = theme.brightness == Brightness.dark;
    if (isGlassSheet) {
      final headerBg = isDark
          ? const Color(0xE01A1A1F)
          : const Color(0xEBFFFFFF);
      final subtleFill = isDark
          ? Colors.white.withValues(alpha: 0.08)
          : Colors.black.withValues(alpha: 0.055);
      final hairline = isDark
          ? Colors.white.withValues(alpha: 0.08)
          : Colors.black.withValues(alpha: 0.06);
      return SliverPinnedHeader(
        backgroundColor: headerBg,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: hairline, width: 0.5)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 12, 6),
            child: Row(
              spacing: 8,
              children: [
                Obx(() {
                  final count = controller.count.value;
                  return count != -1
                      ? Text(
                          '相关回复共${NumUtils.numFormat(count)}条',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        )
                      : const SizedBox.shrink();
                }),
                Obx(() {
                  final _ = controller.replyTree.value;
                  final active = controller.showReplyTree;
                  final loadingTree =
                      controller.inFetchReply && controller.progress.value < 1.0;
                  return GestureDetector(
                    onTap: () {
                      NativeIOSGlass.hapticSelection();
                      if (controller.replyTree.rawValue != null) {
                        controller
                          ..showReplyTree = !controller.showReplyTree
                          ..replyTree.refresh();
                        return;
                      }

                      if (controller.isEnd && controller.foldCard == null) {
                        controller.buildTree();
                      } else if (controller.inFetchReply) {
                        SmartDialog.showToast('正在拉取评论，请稍后');
                      } else {
                        if (controller.foldCard != null) {
                          controller.nextReplyRound();
                          return;
                        }
                        final count = controller.count.rawValue;
                        if (count != -1) {
                          final total = (count / 20).ceil();
                          final remain = total - (controller.page - 1);
                          if (remain < 5) {
                            controller.nextReplyRound();
                            return;
                          }
                        }
                        showConfirmDialog(
                          context: context,
                          title: const Text('是否加载全部评论以显示线程化评论？'),
                          content: const Text('这将消耗一定流量\n且可能导致IP或账号风控'),
                          onConfirm: controller.nextReplyRound,
                        );
                      }
                    },
                    child: Container(
                      height: 28,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: active
                            ? colorScheme.primary.withValues(
                                alpha: isDark ? 0.24 : 0.14,
                              )
                            : subtleFill,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 4,
                        children: [
                          if (loadingTree)
                            CupertinoActivityIndicator(
                              radius: 6.5,
                              color: colorScheme.primary,
                            )
                          else
                            Icon(
                              Icons.account_tree_outlined,
                              size: 14,
                              color: active
                                  ? colorScheme.primary
                                  : colorScheme.onSurfaceVariant,
                            ),
                          Text(
                            '分层',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: active
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: active
                                  ? colorScheme.primary
                                  : colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                const Spacer(),
                GestureDetector(
                  onTap: () {
                    NativeIOSGlass.hapticSelection();
                    controller.queryBySort();
                  },
                  child: Container(
                    height: 28,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: subtleFill,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 4,
                      children: [
                        Icon(
                          Icons.swap_vert_rounded,
                          size: 14,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        Obx(
                          () => Text(
                            controller.sortType.value.label,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return SliverPinnedHeader(
      backgroundColor: colorScheme.surface,
      child: Padding(
        padding: const .fromLTRB(12, 2.5, 6, 2.5),
        child: Row(
          spacing: 6,
          children: [
            Obx(
              () {
                final count = controller.count.value;
                return count != -1
                    ? Text(
                        '相关回复共${NumUtils.numFormat(count)}条',
                        style: const TextStyle(fontSize: 13),
                      )
                    : const SizedBox.shrink();
              },
            ),
            IconButton(
              visualDensity: .compact,
              onPressed: () {
                if (controller.replyTree.rawValue != null) {
                  controller
                    ..showReplyTree = !controller.showReplyTree
                    ..replyTree.refresh();
                  return;
                }

                if (controller.isEnd && controller.foldCard == null) {
                  controller.buildTree();
                } else if (controller.inFetchReply) {
                  SmartDialog.showToast('正在拉取评论，请稍后');
                } else {
                  if (controller.foldCard != null) {
                    controller.nextReplyRound();
                    return;
                  }
                  final count = controller.count.rawValue;
                  if (count != -1) {
                    final total = (count / 20).ceil();
                    final remain = total - (controller.page - 1);
                    if (remain < 5) {
                      controller.nextReplyRound();
                      return;
                    }
                  }
                  showConfirmDialog(
                    context: context,
                    title: const Text('是否加载全部评论以显示线程化评论？'),
                    content: const Text('这将消耗一定流量\n且可能导致IP或账号风控'),
                    onConfirm: controller.nextReplyRound,
                  );
                }
              },
              icon: const Icon(
                Icons.view_comfortable_outlined,
                size: 22,
              ),
              color: colorScheme.outline,
              tooltip: '线程化展示',
            ),
            Expanded(
              child: Obx(
                () => LinearProgressIndicator(
                  // ignore: deprecated_member_use
                  year2023: true,
                  borderRadius: const .all(.circular(4)),
                  value: controller.progress.value,
                  stopIndicatorColor: Colors.transparent,
                ),
              ),
            ),
            TextButton.icon(
              style: Style.buttonStyle,
              onPressed: controller.queryBySort,
              icon: Icon(Icons.sort, size: 16, color: colorScheme.secondary),
              label: Obx(
                () => Text(
                  controller.sortType.value.label,
                  style: TextStyle(fontSize: 13, color: colorScheme.secondary),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(LoadingState<List<ReplyInfo>?> loadingState) {
    final jumpIndex = controller.index.value;
    switch (loadingState) {
      case Loading():
        return const SliverPrototypeExtentList(
          prototypeItem: VideoReplySkeleton(),
          delegate: SliverSingleChildDelegate(
            count: 8,
            child: VideoReplySkeleton(),
          ),
        );
      case Success(:final response!):
        if (controller.replyTree.value case final tree?
            when controller.showReplyTree) {
          return SuperSliverList.builder(
            listController: controller.listController,
            itemCount: tree.length + 1,
            itemBuilder: (context, index) {
              if (index == tree.length) {
                return buildEndItem();
              }

              final node = tree[index];
              final child = ReplyItemGrpc(
                replyItem: node.reply,
                replyLevel: 2,
                upMid: controller.upMid,
                onCheckReply: controller.onCheckReply,
                needDivider: false,
                depth: node.depth,
                reason: node.reason,
                onReply: (reply) => controller.onReplyByTreeNode(index, reply),
                onDelete: (reply, _) =>
                    controller.onRemoveByTreeNode(index, reply),
                collapsed: node.collapsed,
                toggleCollapse: node.isLeaf
                    ? null
                    : () => controller.toggleCollapseTree(index),
                onScrollLeft: node.depth > 0
                    ? () => controller.setIndexByTreeNode(index, node.parent)
                    : null,
              );
              if (jumpIndex == index) {
                return controller.colorAnimWrapper(colorScheme, child);
              }
              return child;
            },
          );
        } else {
          return SuperSliverList.builder(
            listController: controller.listController,
            itemBuilder: (context, index) {
              if (index == response.length) {
                return buildFooter();
              }

              final child = _replyItem(context, response[index], index);
              if (jumpIndex == index) {
                return controller.colorAnimWrapper(theme.colorScheme, child);
              }
              return child;
            },
            itemCount: response.length + 1,
          );
        }
      case Error(:final errMsg):
        return HttpError(
          errMsg: errMsg,
          onReload: controller.onReload,
        );
    }
  }

  Widget _replyItem(BuildContext context, ReplyInfo replyItem, int index) {
    return ReplyItemGrpc(
      replyItem: replyItem,
      replyLevel: isDialogue ? 3 : 2,
      onReply: (replyItem) => controller.onReply(replyItem, index: index),
      onDelete: (item, subIndex) => controller.onRemove(index, item, subIndex),
      upMid: controller.upMid,
      dialogueCallback: isDialogue
          ? _onJumpToParent
          : (replyItem) => _showDialogue(context, replyItem),
      getReplyChain: () => controller.getParentChain(index, firstFloor),
      onCheckReply: controller.onCheckReply,
    );
  }

  void _onJumpToParent(ReplyInfo replyItem) {
    if (!controller.setIndexById(replyItem.parent)) {
      SmartDialog.showToast('评论可能已被删除');
    }
  }

  void _showDialogue(BuildContext context, ReplyInfo replyItem) {
    MiniScaffold.of(context).showBottomSheet(
      constraints: const BoxConstraints(),
      dragHeight: NativeIOSGlass.isIOS ? 84.0 : kBottomSheetDragHeight,
      (context) => VideoReplyReplyPanel(
        oid: replyItem.oid.toInt(),
        rpid: replyItem.root.toInt(),
        dialog: replyItem.dialog.toInt(),
        replyType: widget.replyType,
        isVideoDetail: true,
        isNested: widget.isNested,
      ),
    );
  }
}
