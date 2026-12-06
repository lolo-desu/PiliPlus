import 'package:PiliPlus/common/assets.dart';
import 'package:PiliPlus/common/widgets/glass/glass.dart';
import 'package:PiliPlus/common/widgets/image/network_img_layer.dart';
import 'package:PiliPlus/models/common/dynamic/up_panel_position.dart';
import 'package:PiliPlus/models/dynamics/up.dart';
import 'package:PiliPlus/pages/dynamics/controller.dart';
import 'package:PiliPlus/pages/live_follow/view.dart';
import 'package:PiliPlus/utils/accounts.dart';
import 'package:PiliPlus/utils/extension/num_ext.dart';
import 'package:PiliPlus/utils/feed_back.dart';
import 'package:PiliPlus/utils/page_utils.dart';
import 'package:PiliPlus/utils/platform_utils.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

class UpPanel extends StatefulWidget {
  const UpPanel({
    super.key,
    required this.upData,
    required this.dynamicsController,
  });

  final FollowUpModel upData;
  final DynamicsController dynamicsController;

  @override
  State<UpPanel> createState() => _UpPanelState();
}

class _UpPanelState extends State<UpPanel> {
  late final controller = widget.dynamicsController;
  late final isTop = controller.upPanelPosition == UpPanelPosition.top;

  void toFollowPage() => Get.to(const LiveFollowPage());

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final upData = widget.upData;
    final upList = upData.upList;
    final liveList = upData.liveUsers?.items;
    return CustomScrollView(
      scrollDirection: isTop ? .horizontal : .vertical,
      physics: const AlwaysScrollableScrollPhysics(),
      controller: controller.scrollController,
      slivers: [
        SliverToBoxAdapter(
          child: Center(
            child: Padding(
              padding: isTop
                  ? const .only(left: 10, right: 6)
                  : const .symmetric(vertical: 8, horizontal: 4),
              child: LiquidGlassPill(
                variant: LiquidGlassVariant.subtle,
                enableBlur: false,
                showShadow: false,
                tintColor: theme.colorScheme.primary,
                padding: isTop
                    ? const .symmetric(horizontal: 10, vertical: 6)
                    : const .symmetric(horizontal: 6, vertical: 6),
                onTap: () => setState(() {
                  controller.showLiveUp = !controller.showLiveUp;
                }),
                onLongPress: toFollowPage,
                onSecondaryTap: PlatformUtils.isMobile ? null : toFollowPage,
                child: Text.rich(
                  textAlign: .center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.primary,
                  ),
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'Live(${upData.liveUsers?.count ?? 0})',
                      ),
                      if (!isTop) ...[
                        const TextSpan(text: '\n'),
                        WidgetSpan(
                          alignment: .middle,
                          child: Icon(
                            controller.showLiveUp
                                ? Icons.expand_less
                                : Icons.expand_more,
                            size: 13,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ] else
                        WidgetSpan(
                          alignment: .middle,
                          child: Icon(
                            controller.showLiveUp
                                ? Icons.keyboard_arrow_right
                                : Icons.keyboard_arrow_left,
                            color: theme.colorScheme.primary,
                            size: 14,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (controller.showLiveUp && liveList != null && liveList.isNotEmpty)
          SliverList.builder(
            itemCount: liveList.length,
            itemBuilder: (context, index) {
              return upItemBuild(theme, liveList[index]);
            },
          ),
        SliverToBoxAdapter(
          child: upItemBuild(theme, UpItem(face: '', uname: '全部动态', mid: -1)),
        ),
        SliverToBoxAdapter(
          child: Obx(
            () => upItemBuild(
              theme,
              UpItem(
                uname: '我',
                face: controller.accountService.face.value,
                mid: Accounts.main.mid,
              ),
            ),
          ),
        ),
        if (upList != null && upList.isNotEmpty)
          SliverList.builder(
            itemCount: upList.length,
            itemBuilder: (context, index) {
              return upItemBuild(theme, upList[index]);
            },
          ),
        if (!isTop) const SliverToBoxAdapter(child: SizedBox(height: 200)),
      ],
    );
  }

  void _onSelect(UpItem item) {
    item.hasUpdate = false;
    controller.onSelectUp(item.mid);
    setState(() {});
  }

  Widget upItemBuild(ThemeData theme, UpItem item) {
    final glass = LiquidGlassTheme.of(context);
    final currentMid = controller.currentMid;
    final isLive = item is LiveUserItem;
    final isSelected = !isLive && currentMid == item.mid;
    final isCurrent = isLive || isSelected || currentMid == -1;

    final isAll = item.mid == -1;
    void toMemberPage() => Get.toNamed('/member?mid=${item.mid}');

    Widget avatar;
    if (isAll) {
      avatar = DecoratedBox(
        decoration: const BoxDecoration(
          shape: .circle,
          color: Color(0xFF5CB67B),
        ),
        child: Image.asset(
          width: 36,
          height: 36,
          cacheWidth: 36.cacheSize(context),
          Assets.logo2,
          color: Colors.white,
        ),
      );
    } else {
      avatar = NetworkImgLayer(
        width: 36,
        height: 36,
        src: item.face,
        type: .avatar,
      );
    }

    // Active UP luminous glass ring framing
    avatar = Container(
      padding: const .all(2),
      decoration: BoxDecoration(
        shape: .circle,
        border: Border.all(
          width: isSelected ? 1.8 : (isLive ? 1.5 : 0.75),
          color: isSelected
              ? theme.colorScheme.primary
              : isLive
              ? theme.colorScheme.primary.withValues(alpha: 0.75)
              : glass.cardBorderColor,
        ),
        boxShadow: isSelected
            ? [
                BoxShadow(
                  color: theme.colorScheme.primary.withValues(alpha: 0.25),
                  blurRadius: 8,
                ),
              ]
            : null,
      ),
      child: avatar,
    );

    if (!isAll) {
      if (isLive) {
        avatar = Stack(
          clipBehavior: .none,
          children: [
            avatar,
            Positioned(
              top: !isTop ? -5 : -2,
              right: -6,
              child: Badge(
                label: const Text(' Live '),
                textColor: theme.colorScheme.onSecondaryContainer,
                backgroundColor: theme.colorScheme.secondaryContainer
                    .withValues(alpha: 0.88),
              ),
            ),
          ],
        );
      } else if (item.hasUpdate ?? false) {
        avatar = Stack(
          clipBehavior: .none,
          children: [
            avatar,
            Positioned(
              top: 0,
              right: 0,
              child: Badge(
                smallSize: 8,
                backgroundColor: theme.colorScheme.primary,
              ),
            ),
          ],
        );
      }
    }

    return SizedBox(
      height: 76,
      width: isTop ? 70 : null,
      child: InkWell(
        borderRadius: const .all(.circular(14)),
        onTap: () {
          feedBack();
          if (isLive) {
            PageUtils.toLiveRoom(item.roomId);
          } else {
            _onSelect(item);
          }
        },
        // onDoubleTap: isLive ? () => _onSelect(data) : null,
        onLongPress: !isAll ? toMemberPage : null,
        onSecondaryTap: !isAll && !PlatformUtils.isMobile ? toMemberPage : null,
        child: Opacity(
          opacity: isCurrent ? 1 : 0.58,
          child: Column(
            spacing: 4,
            mainAxisSize: .min,
            mainAxisAlignment: .center,
            children: [
              avatar,
              Padding(
                padding: const .symmetric(horizontal: 4),
                child: Text(
                  isTop ? '${item.uname}\n' : item.uname!,
                  maxLines: 2,
                  textAlign: .center,
                  overflow: .ellipsis,
                  style: TextStyle(
                    color: isSelected
                        ? theme.colorScheme.primary
                        : theme.colorScheme.outline,
                    fontWeight: isSelected ? FontWeight.w600 : null,
                    height: 1.1,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
