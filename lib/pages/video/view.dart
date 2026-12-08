import 'dart:io' show Platform;
import 'dart:math';

import 'package:PiliPlus/common/assets.dart';
import 'package:PiliPlus/common/style.dart';
import 'package:PiliPlus/common/widgets/custom_icon.dart';
import 'package:PiliPlus/common/widgets/flutter/pop_scope.dart';
import 'package:PiliPlus/common/widgets/glass/glass.dart';
import 'package:PiliPlus/common/widgets/image/network_img_layer.dart';
import 'package:PiliPlus/common/widgets/keep_alive_wrapper.dart';
import 'package:PiliPlus/common/widgets/route_aware_mixin.dart';
import 'package:PiliPlus/common/widgets/scaffold/mini_scaffold.dart';
import 'package:PiliPlus/common/widgets/scaffold/simple_scaffold.dart';
import 'package:PiliPlus/common/widgets/scroll_behavior.dart'
    show NoOverscrollIndicator;
import 'package:PiliPlus/common/widgets/scroll_physics.dart'
    show tabBarView, platformAlwaysClampingPhysics, platformClampingPhysics;
import 'package:PiliPlus/common/widgets/simple_app_bar.dart';
import 'package:PiliPlus/common/widgets/sliver/video_header.dart';
import 'package:PiliPlus/common/widgets/svg/play_icon.dart';
import 'package:PiliPlus/models/common/episode_panel_type.dart';
import 'package:PiliPlus/models/common/pgc_episode_type.dart';
import 'package:PiliPlus/models/common/sponsor_block/segment_model.dart';
import 'package:PiliPlus/models_new/pgc/pgc_info_model/result.dart';
import 'package:PiliPlus/models_new/video/video_tag/data.dart';
import 'package:PiliPlus/pages/common/common_intro_controller.dart';
import 'package:PiliPlus/pages/danmaku/view.dart';
import 'package:PiliPlus/pages/episode_panel/view.dart';
import 'package:PiliPlus/pages/video/ai_conclusion/view.dart';
import 'package:PiliPlus/pages/video/controller.dart';
import 'package:PiliPlus/pages/video/introduction/local/controller.dart';
import 'package:PiliPlus/pages/video/introduction/local/view.dart';
import 'package:PiliPlus/pages/video/introduction/pgc/controller.dart';
import 'package:PiliPlus/pages/video/introduction/pgc/view.dart';
import 'package:PiliPlus/pages/video/introduction/pgc/widgets/intro_detail.dart';
import 'package:PiliPlus/pages/video/introduction/pgc/widgets/season.dart'
    as pgc;
import 'package:PiliPlus/pages/video/introduction/ugc/controller.dart';
import 'package:PiliPlus/pages/video/introduction/ugc/view.dart';
import 'package:PiliPlus/pages/video/introduction/ugc/widgets/page.dart';
import 'package:PiliPlus/pages/video/introduction/ugc/widgets/season.dart'
    as ugc;
import 'package:PiliPlus/pages/video/member/controller.dart';
import 'package:PiliPlus/pages/video/member/view.dart';
import 'package:PiliPlus/pages/video/related/view.dart';
import 'package:PiliPlus/pages/video/reply/controller.dart';
import 'package:PiliPlus/pages/video/reply/view.dart';
import 'package:PiliPlus/pages/video/view_point/view.dart';
import 'package:PiliPlus/pages/video/widgets/header_control.dart';
import 'package:PiliPlus/pages/video/widgets/intro_layout.dart';
import 'package:PiliPlus/pages/video/widgets/player_focus.dart';
import 'package:PiliPlus/plugin/pl_player/controller.dart';
import 'package:PiliPlus/plugin/pl_player/models/fullscreen_mode.dart';
import 'package:PiliPlus/plugin/pl_player/models/play_repeat.dart';
import 'package:PiliPlus/plugin/pl_player/models/play_status.dart';
import 'package:PiliPlus/plugin/pl_player/utils/fullscreen.dart';
import 'package:PiliPlus/plugin/pl_player/view/view.dart';
import 'package:PiliPlus/services/service_locator.dart';
import 'package:PiliPlus/services/shutdown_timer_service.dart'
    show shutdownTimerService;
import 'package:PiliPlus/utils/accounts.dart';
import 'package:PiliPlus/utils/android/bindings.g.dart';
import 'package:PiliPlus/utils/extension/scroll_controller_ext.dart';
import 'package:PiliPlus/utils/extension/theme_ext.dart';
import 'package:PiliPlus/utils/image_utils.dart';
import 'package:PiliPlus/utils/max_screen_size.dart';
import 'package:PiliPlus/utils/mobile_observer.dart';
import 'package:PiliPlus/utils/num_utils.dart';
import 'package:PiliPlus/utils/page_utils.dart';
import 'package:PiliPlus/utils/platform_utils.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:PiliPlus/utils/theme_utils.dart';
import 'package:extended_nested_scroll_view/extended_nested_scroll_view.dart';
import 'package:flutter/foundation.dart' show kDebugMode, clampDouble;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:screen_brightness_platform_interface/screen_brightness_platform_interface.dart';

class VideoDetailPageV extends StatefulWidget {
  const VideoDetailPageV({super.key});

  @override
  State<VideoDetailPageV> createState() => _VideoDetailPageVState();
}

class _VideoDetailPageVState extends State<VideoDetailPageV>
    with RouteAware, RouteAwareMixin, WidgetsBindingObserver {
  final heroTag = Get.arguments['heroTag'];

  late final VideoDetailController videoDetailController;
  late final VideoReplyController _videoReplyController;
  PlPlayerController? plPlayerController;

  // intro ctr
  late final CommonIntroController introController;
  late final UgcIntroController ugcIntroController;
  late final PgcIntroController pgcIntroController;
  late final LocalIntroController localIntroController;

  // dart format off
  CommonIntroController _initIntroCtr() {
    if (videoDetailController.isFileSource) {
      return localIntroController = Get.put(LocalIntroController(), tag: heroTag);
    } else if (videoDetailController.isUgc) {
      return ugcIntroController = Get.put(UgcIntroController(), tag: heroTag);
    } else {
      return pgcIntroController = Get.put(PgcIntroController(), tag: heroTag);
    }
  }
  // dart format on

  bool get autoExitFullscreen =>
      videoDetailController.plPlayerController.autoExitFullscreen;

  bool get autoPlayEnable =>
      videoDetailController.plPlayerController.autoPlayEnable;

  bool get enableVerticalExpand =>
      videoDetailController.plPlayerController.enableVerticalExpand;

  bool get pipNoDanmaku =>
      videoDetailController.plPlayerController.pipNoDanmaku;

  bool isShowing = true;

  bool get isFullScreen =>
      videoDetailController.plPlayerController.isFullScreen.value;

  bool get _shouldShowSeasonPanel {
    if (videoDetailController.isFileSource ||
        isPortrait ||
        !videoDetailController.plPlayerController.horizontalSeasonPanel) {
      return false;
    }
    if (videoDetailController.isUgc) {
      return ugcIntroController.videoDetail.value.hasSeasonOrParts;
    }
    return pgcIntroController.pgcItem.hasEpisodesOrSeasons;
  }

  final videoReplyPanelKey = GlobalKey();
  final videoRelatedKey = GlobalKey();
  final videoIntroKey = GlobalKey();

  @override
  void initState() {
    super.initState();

    videoDetailController = Get.put(VideoDetailController(), tag: heroTag);

    introController = _initIntroCtr();

    _setPlayCallBack();

    if (videoDetailController.removeSafeArea) {
      hideSystemBar();
    }

    if (videoDetailController.showReply) {
      _videoReplyController = Get.put(
        VideoReplyController(heroTag: heroTag),
        tag: heroTag,
      );
      // Defer off-screen Tab 1 gRPC comment fetch/decode until the 120Hz zoom
      // flight settles (~330ms) so protobuf parsing never drops opening frames.
      videoDetailController.waitForZoomTransition().then((_) {
        if (mounted) {
          _videoReplyController.queryData();
        }
      });
    }

    videoSourceInit();

    addObserverMobile(this);
  }

  // 获取视频资源，初始化播放器
  void videoSourceInit() {
    videoDetailController.queryVideoUrl(autoFullScreenFlag: true);
    if (videoDetailController.autoPlay) {
      plPlayerController = videoDetailController.plPlayerController;
      plPlayerController!
        ..addStatusLister(playerListener)
        ..addPositionListener(positionListener);
    }
  }

  void positionListener(Duration position) {
    videoDetailController.playedTime = position;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final isResume = state == .resumed;
    final ctr = videoDetailController.plPlayerController..visible = isResume;
    if (isResume) {
      if (!ctr.showDanmaku) {
        introController.startTimer();
        ctr.showDanmaku = true;
      }
    } else if (state == .paused) {
      introController.cancelTimer();
      ctr.showDanmaku = false;
    }
  }

  void _setPlayCallBack() {
    PlPlayerController.setPlayCallBack(
      playCallBack,
      playOwner: (tag: heroTag, type: introController.runtimeType),
    );
  }

  Future<void>? playCallBack() {
    if (!isShowing) {
      plPlayerController
        ?..addStatusLister(playerListener)
        ..addPositionListener(positionListener);
    }
    return plPlayerController?.play();
  }

  // 播放器状态监听
  Future<void> playerListener(PlayerStatus status) async {
    final isPlaying = status.isPlaying;
    try {
      if (videoDetailController.scrollCtr.hasClients) {
        if (isPlaying) {
          if (!videoDetailController.isExpanding &&
              videoDetailController.scrollCtr.offset != 0 &&
              !videoDetailController.animationController.isAnimating) {
            videoDetailController.isExpanding = true;
            videoDetailController.animationController.forward(
              from:
                  1 -
                  videoDetailController.scrollCtr.offset /
                      videoDetailController.videoHeight,
            );
          } else {
            videoDetailController.refreshPage();
          }
        } else {
          videoDetailController.refreshPage();
        }
      }
    } catch (e) {
      if (kDebugMode) debugPrint('handle player status: $e');
    }

    if (status.isCompleted) {
      try {
        if (videoDetailController
                .steinEdgeInfo
                ?.edges
                ?.questions
                ?.firstOrNull
                ?.choices
                ?.isNotEmpty ==
            true) {
          videoDetailController.showSteinEdgeInfo.value = true;
          return;
        }
      } catch (_) {}

      bool exitFlag = true;

      /// 顺序播放 列表循环
      if (shutdownTimerService.isWaiting) {
        shutdownTimerService.handleWaiting();
      } else {
        switch (plPlayerController!.playRepeat) {
          case PlayRepeat.singleCycle:
            exitFlag = false;
            plPlayerController!.play(repeat: true);
          case PlayRepeat.listOrder:
          case PlayRepeat.listCycle:
          case PlayRepeat.autoPlayRelated:
            exitFlag = !introController.nextPlay();
          case PlayRepeat.pause:
        }
      }

      if (exitFlag) {
        if (autoExitFullscreen) {
          plPlayerController!.triggerFullScreen(status: false);
          if (plPlayerController!.controlsLock.value) {
            plPlayerController!.onLockControl(false);
          }
        } else {
          if (plPlayerController!.controlsLock.value &&
              (!Platform.isAndroid || !AndroidHelper.isPipMode)) {
            plPlayerController!.onLockControl(false);
          }
        }
      }
    }
  }

  // 继续播放或重新播放
  void continuePlay() {
    plPlayerController!.play();
  }

  /// 未开启自动播放时触发播放
  Future<void>? handlePlay() {
    if (NativeIOSGlass.isIOS) {
      NativeIOSGlass.hapticImpact('light');
    }
    if (!videoDetailController.isFileSource) {
      if (videoDetailController.isQuerying) {
        if (kDebugMode) debugPrint('handlePlay: querying');
        return null;
      }
      if (videoDetailController.videoUrl == null ||
          videoDetailController.audioUrl == null) {
        if (kDebugMode) {
          debugPrint('handlePlay: videoUrl/audioUrl not initialized');
        }
        videoDetailController.queryVideoUrl();
        return null;
      }
    }
    final plPlayerController = this.plPlayerController =
        videoDetailController.plPlayerController;
    videoDetailController.autoPlay = true;
    plPlayerController
      ..addStatusLister(playerListener)
      ..addPositionListener(positionListener);
    if (plPlayerController.preInitPlayer) {
      if (plPlayerController.autoEnterFullScreen) {
        plPlayerController.triggerFullScreen();
      }
      return plPlayerController.play();
    } else {
      return videoDetailController.playerInit(
        autoplay: true,
        autoFullScreenFlag: true,
      );
    }
  }

  @override
  void dispose() {
    plPlayerController
      ?..removeStatusLister(playerListener)
      ..removePositionListener(positionListener);

    Get.delete<HorizontalMemberPageController>(
      tag: videoDetailController.heroTag,
    );

    if (!videoDetailController.isFileSource) {
      if (videoDetailController.isUgc) {
        ugcIntroController
          ..cancelTimer()
          ..videoDetail.close();
      } else {
        pgcIntroController.cancelTimer();
      }
    }

    if (!videoDetailController.removeSafeArea) {
      showSystemBar();
    }

    if (!videoDetailController.plPlayerController.isCloseAll) {
      videoPlayerServiceHandler?.onVideoDetailDispose(heroTag);
      if (plPlayerController != null) {
        videoDetailController.makeHeartBeat();
        plPlayerController!.dispose();
      } else {
        PlPlayerController.updatePlayCount();
      }
    }
    removeObserverMobile(this);

    super.dispose();
  }

  @override
  // 离开当前页面时
  void didPushNext() {
    super.didPushNext();
    isShowing = false;

    removeObserverMobile(this);

    if (Platform.isAndroid && !videoDetailController.setSystemBrightness) {
      ScreenBrightnessPlatform.instance.resetApplicationScreenBrightness();
    }

    introController.cancelTimer();

    videoDetailController
      ..videoState.value = false
      ..cancelBlockListener()
      ..playerStatus = plPlayerController?.playerStatus
      ..brightness = plPlayerController?.brightness.value;
    if (plPlayerController != null) {
      videoDetailController.makeHeartBeat();
      plPlayerController!
        ..removeStatusLister(playerListener)
        ..removePositionListener(positionListener)
        ..pause();
    }
  }

  @override
  // 返回当前页面时
  void didPopNext() {
    super.didPopNext();

    if (videoDetailController.plPlayerController.isCloseAll) {
      return;
    }

    isShowing = true;

    addObserverMobile(this);

    plPlayerController?.isLive = false;
    if (videoDetailController.plPlayerController.playerStatus.isPlaying &&
        videoDetailController.playerStatus != PlayerStatus.playing) {
      videoDetailController.plPlayerController.pause();
    }

    _setPlayCallBack();

    introController.startTimer();

    if (mounted &&
        Platform.isAndroid &&
        !videoDetailController.setSystemBrightness) {
      if (videoDetailController.brightness != null) {
        plPlayerController?.brightness.value =
            videoDetailController.brightness!;
        if (videoDetailController.brightness != -1.0) {
          ScreenBrightnessPlatform.instance.setApplicationScreenBrightness(
            videoDetailController.brightness!,
          );
        } else {
          ScreenBrightnessPlatform.instance.resetApplicationScreenBrightness();
        }
      } else {
        ScreenBrightnessPlatform.instance.resetApplicationScreenBrightness();
      }
    }

    plPlayerController
      ?..addStatusLister(playerListener)
      ..addPositionListener(positionListener);
    if (videoDetailController.autoPlay) {
      videoDetailController.playerInit(
        autoplay: videoDetailController.playerStatus?.isPlaying ?? false,
      );
    } else if (videoDetailController.plPlayerController.preInitPlayer &&
        !videoDetailController.isQuerying &&
        videoDetailController.videoUrl != null) {
      videoDetailController.playerInit();
    }
  }

  bool _didBindZoomGate = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didBindZoomGate) {
      _didBindZoomGate = true;
      final route = ModalRoute.of(context);
      if (route is LiquidGlassZoomPageRoute && route.isTransitioning.value) {
        videoDetailController.bindZoomTransition(route.whenSettled);
      } else {
        videoDetailController.markZoomTransitionSettled();
      }
    }
    if (videoDetailController.removeSafeArea) {
      padding = .zero;
    } else {
      padding = MediaQuery.viewPaddingOf(context);
    }

    final size = MediaQuery.sizeOf(context);
    maxWidth = size.width;
    maxHeight = size.height;
    isWindowMode = MaxScreenSize.isWindowMode(
      width: maxWidth * videoDetailController.uiScale,
      height: maxHeight * videoDetailController.uiScale,
    );
    videoDetailController.plPlayerController.screenRatio = maxHeight / maxWidth;

    final shortestSide = size.shortestSide;
    final minVideoHeight = shortestSide / Style.aspectRatio16x9;
    final maxVideoHeight = max(size.longestSide * 0.65, shortestSide);
    videoDetailController
      ..isPortrait = isPortrait = maxHeight >= maxWidth
      ..minVideoHeight = minVideoHeight
      ..maxVideoHeight = maxVideoHeight
      ..videoHeight = videoDetailController.isVertical.value
          ? maxVideoHeight
          : minVideoHeight;

    theme = videoDetailController.plPlayerController.darkVideoPage
        ? ThemeUtils.darkTheme
        : Theme.of(context);
  }

  bool removeAppBar(bool isFullScreen) =>
      PlatformUtils.isDesktop ||
      videoDetailController.removeSafeArea ||
      (NativeIOSGlass.isIOS && isFullScreen) ||
      (isWindowMode && isFullScreen && !isPortrait);

  Widget get childWhenDisabled {
    return Obx(
      () {
        final isFullScreen = this.isFullScreen;
        return SimpleScaffold(
          appBar: removeAppBar(isFullScreen)
              ? null
              : Obx(
                  () {
                    final scrollRatio = videoDetailController.scrollRatio.value;
                    final coverUrl = videoDetailController.cover.value;
                    final videoReady = videoDetailController.videoState.value;
                    final brightness = colorScheme.brightness;
                    final isDark = brightness == Brightness.dark;
                    final isIOSPortrait =
                        NativeIOSGlass.isIOS && isPortrait && !isFullScreen;
                    final Brightness statusBarBrightness;
                    final Brightness statusBarIconBrightness;
                    if (isIOSPortrait) {
                      statusBarBrightness = brightness;
                      statusBarIconBrightness = brightness.reverse;
                    } else if (isPortrait && scrollRatio >= 0.5) {
                      statusBarBrightness = brightness;
                      statusBarIconBrightness = brightness.reverse;
                    } else {
                      statusBarBrightness = .dark;
                      statusBarIconBrightness = .light;
                    }
                    Widget? statusBackground;
                    if (isPortrait) {
                      final route = ModalRoute.of(context);
                      final cachedCoverProvider =
                          route is LiquidGlassZoomPageRoute
                          ? route.zoomOrigin?.coverImageProvider
                          : null;
                      statusBackground = LiveVideoAmbientBackdrop(
                        plPlayerController:
                            videoDetailController.plPlayerController,
                        coverUrl: coverUrl,
                        initialCoverProvider: cachedCoverProvider,
                        isDark: isDark,
                        surfaceColor: colorScheme.surface,
                        scrollRatio: scrollRatio,
                        videoReady: videoReady,
                      );
                    }
                    return SimpleAppBar(
                      height: padding.top,
                      backgroundColor: isDark
                          ? Colors.black
                          : colorScheme.surface,
                      background: statusBackground,
                      clipBackground: true,
                      brightness: brightness,
                      statusBarBrightness: statusBarBrightness,
                      statusBarIconBrightness: statusBarIconBrightness,
                    );
                  },
                ),
          body: ExtendedNestedScrollView(
            onlyOneScrollInBody: true,
            physics: platformClampingPhysics,
            key: videoDetailController.scrollKey,
            controller: videoDetailController.scrollCtr,
            scrollBehavior: const NoOverscrollIndicator(),
            pinnedHeaderSliverHeightBuilder: () {
              double pinnedHeight = this.isFullScreen || !isPortrait
                  ? maxHeight - (isWindowMode && !isPortrait ? 0 : padding.top)
                  : videoDetailController.isExpanding ||
                        videoDetailController.isCollapsing
                  ? videoDetailController.animHeight
                  : videoDetailController.isCollapsing ||
                        (plPlayerController?.playerStatus.isPlaying ?? false)
                  ? videoDetailController.minVideoHeight
                  : kToolbarHeight;
              if (videoDetailController.isExpanding &&
                  videoDetailController.animationController.value == 1) {
                videoDetailController.isExpanding = false;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  videoDetailController.scrollRatio.value = 0;
                  videoDetailController.refreshPage();
                });
              } else if (videoDetailController.isCollapsing &&
                  videoDetailController.animationController.value == 1) {
                videoDetailController.isCollapsing = false;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  videoDetailController.refreshPage();
                });
              }
              return pinnedHeight;
            },
            headerSliverBuilder: (context, innerBoxIsScrolled) {
              final height = isFullScreen || !isPortrait
                  ? maxHeight - (isWindowMode && !isPortrait ? 0 : padding.top)
                  : videoDetailController.isExpanding ||
                        videoDetailController.isCollapsing
                  ? videoDetailController.animHeight
                  : videoDetailController.videoHeight;
              return [
                VideoHeader(
                  minExtent: kToolbarHeight,
                  maxExtent: height,
                  minVideoHeight: videoDetailController.minVideoHeight,
                  onScrollRatioChanged: videoDetailController.scrollRatio.call,
                  child: Stack(
                    clipBehavior: .none,
                    children: [
                      SizedBox(
                        width: maxWidth,
                        height: height,
                        child: videoPlayer(width: maxWidth, height: height),
                      ),
                      _buildHeaderOverlay(),
                    ],
                  ),
                ),
              ];
            },
            body: MiniScaffold(
              key: videoDetailController.childKey,
              // Keep ONE constant Stack tree shape on iOS regardless of
              // transient `isPortrait` flips during landscape fullscreen exit
              // so GlobalKeys (`videoIntroKey`, `videoReplyPanelKey`,
              // `videoRelatedKey`) are NEVER reparented on orientation change!
              body: NativeIOSGlass.isIOS
                  ? Stack(
                      fit: StackFit.expand,
                      children: [
                        // Layer 0: YouTube Ambient Mode real-time GPU downward
                        // light spill directly below the 16:9 video player,
                        // glowing softly behind the floating `详情 | 评论` glass
                        // capsule and dissolving seamlessly into canvas.
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          height: 176,
                          child: IgnorePointer(
                            child: Obx(() {
                              final scrollRatio =
                                  videoDetailController.scrollRatio.value;
                              final coverUrl =
                                  videoDetailController.cover.value;
                              final videoReady =
                                  videoDetailController.videoState.value;
                              final route = ModalRoute.of(context);
                              final cachedCoverProvider =
                                  route is LiquidGlassZoomPageRoute
                                  ? route.zoomOrigin?.coverImageProvider
                                  : null;
                              return LiveVideoAmbientSpill(
                                plPlayerController:
                                    videoDetailController.plPlayerController,
                                coverUrl: coverUrl,
                                initialCoverProvider: cachedCoverProvider,
                                isDark:
                                    colorScheme.brightness == Brightness.dark,
                                surfaceColor: colorScheme.surface,
                                scrollRatio: scrollRatio,
                                videoReady: videoReady,
                              );
                            }),
                          ),
                        ),
                        // Layer 1: Full-bleed intro/comments extending behind
                        // the floating capsule with top padding = 52pt (so
                        // scroll offset 0 sits cleanly below the capsule and
                        // scrolling up dissolves softly behind it!).
                        Builder(
                          builder: (ctx) {
                            final mq = MediaQuery.of(ctx);
                            return MediaQuery(
                              data: mq.copyWith(
                                padding: mq.padding.copyWith(top: 52.0),
                              ),
                              child: tabBarView(
                                hitTestBehavior: .translucent,
                                controller: videoDetailController.tabCtr,
                                children: [
                                  videoIntro(
                                    isHorizontal: false,
                                    needCtr: false,
                                  ),
                                  if (videoDetailController.showReply)
                                    videoReplyPanel(isNested: true),
                                  if (_shouldShowSeasonPanel) seasonPanel,
                                ],
                              ),
                            );
                          },
                        ),
                        // Layer 2: Floating 120fps swipe-synced translucent
                        // Liquid Glass `详情 | 评论` capsule over ambient light
                        // and top-dissolving content.
                        Positioned(
                          top: 8,
                          left: 14,
                          right: 14,
                          height: 36,
                          child: buildTabBar(
                            onTap: videoDetailController.animToTop,
                          ),
                        ),
                      ],
                    )
                  : Column(
                      children: [
                        buildTabBar(onTap: videoDetailController.animToTop),
                        Expanded(
                          child: tabBarView(
                            hitTestBehavior: .translucent,
                            controller: videoDetailController.tabCtr,
                            children: [
                              videoIntro(isHorizontal: false, needCtr: false),
                              if (videoDetailController.showReply)
                                videoReplyPanel(isNested: true),
                              if (_shouldShowSeasonPanel) seasonPanel,
                            ],
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildOverlayToolBar(double scrollRatio) {
    final IconData icon;
    final String playStat;
    if (videoDetailController.playedTime == null) {
      icon = Icons.play_arrow_rounded;
      playStat = '立即';
    } else if (plPlayerController!.isCompleted) {
      icon = CustomIcons.replay_rounded;
      playStat = '重新';
    } else {
      icon = Icons.play_arrow_rounded;
      playStat = '继续';
    }
    final playBtn = LiquidGlassPill(
      variant: LiquidGlassVariant.subtle,
      enableBlur: false,
      showShadow: false,
      tintColor: colorScheme.primary,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      child: Row(
        spacing: 2,
        mainAxisSize: .min,
        children: [
          Icon(icon, size: 19, color: colorScheme.primary),
          Text(
            '$playStat播放',
            style: TextStyle(
              color: colorScheme.primary,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
    return Opacity(
      opacity: scrollRatio,
      child: ColoredBox(
        color: colorScheme.surface,
        child: Align(
          alignment: .topCenter,
          child: SizedBox(
            height: kToolbarHeight,
            child: Stack(
              clipBehavior: .none,
              children: [
                Align(
                  alignment: .centerLeft,
                  child: Row(
                    mainAxisSize: .min,
                    children: [
                      SizedBox(width: NativeIOSGlass.isIOS ? 10 : 6),
                      if (NativeIOSGlass.isIOS) ...[
                        NativeIOSGlassButton(
                          symbol: 'chevron.left',
                          size: 36,
                          symbolSize: 16,
                          style: NativeIOSButtonStyle.glass,
                          foregroundColor: colorScheme.onSurface,
                          onPressed: Get.back,
                          fallback: SizedBox(
                            width: 40,
                            height: 36,
                            child: IconButton(
                              tooltip: '返回',
                              icon: Icon(
                                Icons.arrow_back_ios_new_rounded,
                                size: 18,
                                color: colorScheme.onSurface,
                              ),
                              onPressed: Get.back,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        NativeIOSGlassButton(
                          symbol: 'house.fill',
                          size: 36,
                          symbolSize: 15,
                          style: NativeIOSButtonStyle.glass,
                          foregroundColor: colorScheme.onSurface,
                          onPressed:
                              videoDetailController.plPlayerController.onCloseAll,
                          fallback: SizedBox(
                            width: 40,
                            height: 36,
                            child: IconButton(
                              tooltip: '返回主页',
                              icon: Icon(
                                Icons.home_outlined,
                                size: 20,
                                color: colorScheme.onSurface,
                              ),
                              onPressed: videoDetailController
                                  .plPlayerController
                                  .onCloseAll,
                            ),
                          ),
                        ),
                      ] else ...[
                        SizedBox(
                          width: 40,
                          height: 36,
                          child: IconButton(
                            tooltip: '返回',
                            icon: Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: 18,
                              color: colorScheme.onSurface,
                            ),
                            onPressed: Get.back,
                          ),
                        ),
                        SizedBox(
                          width: 40,
                          height: 36,
                          child: IconButton(
                            tooltip: '返回主页',
                            icon: Icon(
                              Icons.home_outlined,
                              size: 20,
                              color: colorScheme.onSurface,
                            ),
                            onPressed: videoDetailController
                                .plPlayerController
                                .onCloseAll,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Center(child: playBtn),
                Align(
                  alignment: .centerRight,
                  child: Padding(
                    padding: EdgeInsets.only(right: NativeIOSGlass.isIOS ? 10 : 6),
                    child: videoDetailController.playedTime == null
                        ? _moreBtn(colorScheme.onSurface)
                        : NativeIOSGlass.isIOS
                        ? NativeIOSGlassButton(
                            symbol: 'ellipsis',
                            size: 36,
                            symbolSize: 16,
                            style: NativeIOSButtonStyle.glass,
                            foregroundColor: colorScheme.onSurface,
                            onPressed: () =>
                                (videoDetailController
                                            .headerCtrKey
                                            .currentState
                                        as HeaderControlState?)
                                    ?.showSettingSheet(),
                            fallback: SizedBox(
                              width: 40,
                              height: 36,
                              child: IconButton(
                                tooltip: "更多设置",
                                onPressed: () =>
                                    (videoDetailController
                                                .headerCtrKey
                                                .currentState
                                            as HeaderControlState?)
                                        ?.showSettingSheet(),
                                icon: Icon(
                                  Icons.more_horiz_rounded,
                                  size: 22,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                            ),
                          )
                        : SizedBox(
                            width: 40,
                            height: 36,
                            child: IconButton(
                              tooltip: "更多设置",
                              style: const ButtonStyle(
                                padding: WidgetStatePropertyAll(
                                  EdgeInsets.zero,
                                ),
                              ),
                              onPressed: () =>
                                  (videoDetailController
                                              .headerCtrKey
                                              .currentState
                                          as HeaderControlState?)
                                      ?.showSettingSheet(),
                              icon: Icon(
                                Icons.more_horiz_rounded,
                                size: 22,
                                color: colorScheme.onSurface,
                              ),
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderOverlay() {
    return Obx(
      () {
        final scrollRatio = videoDetailController.scrollRatio.value;
        if (scrollRatio == 0) {
          return const SizedBox.shrink();
        }
        return Positioned.fill(
          bottom: -1,
          child: GestureDetector(
            onTap: () {
              if (!videoDetailController.isFileSource) {
                if (videoDetailController.isQuerying) {
                  if (kDebugMode) {
                    debugPrint('handlePlay: querying');
                  }
                  return;
                }
                if (videoDetailController.videoUrl == null ||
                    videoDetailController.audioUrl == null) {
                  if (kDebugMode) {
                    debugPrint('handlePlay: videoUrl/audioUrl not initialized');
                  }
                  videoDetailController.queryVideoUrl();
                  return;
                }
              }
              if (plPlayerController == null ||
                  videoDetailController.playedTime == null) {
                handlePlay();
              } else {
                plPlayerController!.onDoubleTapCenter();
              }
            },
            behavior: .opaque,
            child: _buildOverlayToolBar(scrollRatio),
          ),
        );
      },
    );
  }

  Widget get childWhenDisabledLandscape => Obx(
    () {
      final isFullScreen = this.isFullScreen;
      return SimpleScaffold(
        appBar: removeAppBar(isFullScreen)
            ? null
            : SimpleAppBar(
                height: padding.top,
                brightness: colorScheme.brightness,
              ),
        body: Padding(
          padding: isFullScreen
              ? EdgeInsets.zero
              : padding.copyWith(top: 0, bottom: 0),
          child: childWhenDisabledLandscapeInner(isFullScreen),
        ),
      );
    },
  );

  Widget childSplit(double ratio) {
    final double videoHeight = maxHeight - padding.vertical;
    final double width = videoHeight * ratio;
    final videoWidth = isFullScreen ? maxWidth : width;
    final introWidth = maxWidth - width - padding.horizontal;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: videoWidth,
          height: videoHeight,
          child: videoPlayer(
            width: videoWidth,
            height: videoHeight,
          ),
        ),
        Offstage(
          offstage: isFullScreen,
          child: SizedBox(
            width: introWidth,
            height: maxHeight - padding.top,
            child: MiniScaffold(
              key: videoDetailController.childKey,
              body: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  buildTabBar(),
                  Expanded(
                    child: tabBarView(
                      controller: videoDetailController.tabCtr,
                      children: [
                        videoIntro(
                          width: introWidth,
                          height: maxHeight,
                        ),
                        if (videoDetailController.showReply) videoReplyPanel(),
                        if (_shouldShowSeasonPanel) seasonPanel,
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget childWhenDisabledLandscapeInner(bool isFullScreen) {
    if (enableVerticalExpand) {
      return Obx(() {
        if (videoDetailController.isVertical.value && !isPortrait) {
          final double videoHeight = maxHeight - padding.vertical;
          final double width = videoHeight / Style.aspectRatio16x9;
          final videoWidth = isFullScreen ? maxWidth : width;
          final introWidth = (maxWidth - padding.horizontal - width) / 2;
          final introHeight = maxHeight - padding.top;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Offstage(
                offstage: isFullScreen,
                child: SizedBox(
                  width: introWidth,
                  height: introHeight,
                  child: videoIntro(
                    width: introWidth,
                    height: introHeight,
                  ),
                ),
              ),
              SizedBox(
                width: videoWidth,
                height: videoHeight,
                child: videoPlayer(
                  width: videoWidth,
                  height: videoHeight,
                ),
              ),
              Offstage(
                offstage: isFullScreen,
                child: SizedBox(
                  width: introWidth,
                  height: introHeight,
                  child: MiniScaffold(
                    key: videoDetailController.childKey,
                    body: Column(
                      children: [
                        buildTabBar(showIntro: false),
                        Expanded(
                          child: tabBarView(
                            controller: videoDetailController.tabCtr,
                            children: [
                              if (videoDetailController.showReply)
                                videoReplyPanel(),
                              if (_shouldShowSeasonPanel) seasonPanel,
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        }

        return _childWhenDisabledLandscapeInner(isFullScreen);
      });
    }
    return _childWhenDisabledLandscapeInner(isFullScreen);
  }

  Widget _childWhenDisabledLandscapeInner(bool isFullScreen) {
    double width =
        clampDouble(maxHeight / maxWidth * 1.08, 0.5, 0.7) * maxWidth;
    if (maxWidth >= 560) {
      width = maxWidth - clampDouble(maxWidth - width, 280, 425);
    }
    final videoWidth = isFullScreen ? maxWidth : width;
    final double height = width / Style.aspectRatio16x9;
    final videoHeight = isFullScreen
        ? maxHeight - (isWindowMode && !isPortrait ? 0 : padding.top)
        : height;
    if (height > maxHeight) {
      return childSplit(Style.aspectRatio16x9);
    }
    final introHeight = maxHeight - height - padding.top;
    final showIntro =
        videoDetailController.isUgc && videoDetailController.showRelatedVideo;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: videoWidth,
              height: videoHeight,
              child: videoPlayer(
                width: videoWidth,
                height: videoHeight,
              ),
            ),
            if (!videoDetailController.isFileSource)
              Offstage(
                offstage: isFullScreen,
                child: SizedBox(
                  width: width,
                  height: introHeight,
                  child: videoIntro(
                    width: width,
                    height: introHeight,
                    needRelated: false,
                    needCtr: false,
                  ),
                ),
              ),
          ],
        ),
        Offstage(
          offstage: isFullScreen,
          child: SizedBox(
            width: maxWidth - width - padding.horizontal,
            height: maxHeight - padding.top,
            child: MiniScaffold(
              key: videoDetailController.childKey,
              body: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  buildTabBar(
                    introText: '相关视频',
                    showIntro: videoDetailController.isFileSource
                        ? true
                        : showIntro,
                  ),
                  Expanded(
                    child: tabBarView(
                      controller: videoDetailController.tabCtr,
                      children: [
                        if (videoDetailController.isFileSource)
                          localIntroPanel()
                        else if (showIntro)
                          KeepAliveWrapper(
                            child: CustomScrollView(
                              key: const PageStorageKey(CommonIntroController),
                              controller:
                                  videoDetailController.effectiveIntroScrollCtr,
                              slivers: [
                                RelatedVideoPanel(
                                  key: videoRelatedKey,
                                  heroTag: heroTag,
                                ),
                              ],
                            ),
                          ),
                        if (videoDetailController.showReply) videoReplyPanel(),
                        if (_shouldShowSeasonPanel) seasonPanel,
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget get childWhenDisabledAlmostSquare => Obx(() {
    final isFullScreen = this.isFullScreen;
    return SimpleScaffold(
      appBar: removeAppBar(isFullScreen)
          ? null
          : SimpleAppBar(
              height: padding.top,
              brightness: colorScheme.brightness,
            ),
      body: Padding(
        padding: isFullScreen
            ? EdgeInsets.zero
            : padding.copyWith(top: 0, bottom: 0),
        child: childWhenDisabledAlmostSquareInner(isFullScreen),
      ),
    );
  });

  Widget childWhenDisabledAlmostSquareInner(bool isFullScreen) {
    if (enableVerticalExpand) {
      return Obx(
        () {
          if (videoDetailController.isVertical.value && !isPortrait) {
            return childSplit(9 / 16);
          }

          return _childWhenDisabledAlmostSquareInner(isFullScreen);
        },
      );
    }

    return _childWhenDisabledAlmostSquareInner(isFullScreen);
  }

  Widget _childWhenDisabledAlmostSquareInner(bool isFullScreen) {
    final shouldShowSeasonPanel = _shouldShowSeasonPanel;
    final double height = maxHeight / 2.5;
    final videoHeight = isFullScreen
        ? maxHeight - (isWindowMode && !isPortrait ? 0 : padding.top)
        : height;
    final bottomHeight = maxHeight - height - padding.top;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: maxWidth,
          height: videoHeight,
          child: videoPlayer(
            width: maxWidth,
            height: videoHeight,
          ),
        ),
        Offstage(
          offstage: isFullScreen,
          child: SizedBox(
            width: maxWidth - padding.horizontal,
            height: bottomHeight,
            child: MiniScaffold(
              key: videoDetailController.childKey,
              body: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  buildTabBar(needIndicator: false),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: videoIntro(
                            width: () {
                              double flex = 1;
                              if (videoDetailController.showReply) flex++;
                              if (shouldShowSeasonPanel) flex++;
                              return maxWidth / flex;
                            }(),
                            height: bottomHeight,
                          ),
                        ),
                        if (videoDetailController.showReply)
                          Expanded(child: videoReplyPanel()),
                        if (shouldShowSeasonPanel) Expanded(child: seasonPanel),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget manualPlayerWidget(double height) => Obx(() {
    if (!videoDetailController.autoPlay) {
      return Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: kToolbarHeight,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                children: [
                  if (NativeIOSGlass.isIOS)
                    Builder(
                      builder: (context) {
                        final transitioning =
                            LiquidGlassRouteTransitionScope.isTransitioningOf(
                              context,
                            );
                        final reduce = LiquidGlassTheme.shouldReduceTransparency(
                          context,
                        );
                        final buttons = Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 1,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 34,
                                height: 34,
                                child: IconButton(
                                  tooltip: '返回',
                                  padding: EdgeInsets.zero,
                                  icon: const Icon(
                                    Icons.chevron_left_rounded,
                                    size: 22,
                                    color: Colors.white,
                                  ),
                                  onPressed: () {
                                    NativeIOSGlass.hapticSelection();
                                    Get.back();
                                  },
                                ),
                              ),
                              SizedBox(
                                width: 34,
                                height: 34,
                                child: IconButton(
                                  tooltip: '返回主页',
                                  padding: EdgeInsets.zero,
                                  icon: const Icon(
                                    Icons.home_rounded,
                                    size: 18,
                                    color: Colors.white,
                                  ),
                                  onPressed: () {
                                    NativeIOSGlass.hapticSelection();
                                    videoDetailController.plPlayerController
                                        .onCloseAll();
                                  },
                                ),
                              ),
                            ],
                          ),
                        );
                        if (transitioning || reduce) {
                          return DecoratedBox(
                            decoration: BoxDecoration(
                              color: reduce
                                  ? const Color(0xD81C1C1E)
                                  : const Color(0x5A141418),
                              borderRadius: const BorderRadius.all(
                                Radius.circular(999),
                              ),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.22),
                                width: 0.5,
                              ),
                            ),
                            child: buttons,
                          );
                        }
                        return Stack(
                          fit: StackFit.passthrough,
                          clipBehavior: Clip.none,
                          children: [
                            const Positioned(
                              left: -8,
                              right: -8,
                              top: -6,
                              bottom: -10,
                              child: NativeIOSGlassBackdrop(
                                variant: LiquidGlassVariant.clear,
                                isDark: true,
                                isCapsule: true,
                                borderRadius: BorderRadius.all(
                                  Radius.circular(999),
                                ),
                                reduceTransparency: false,
                                interactive: true,
                                tintColor: Color(0x30000000),
                                bleedHorizontal: 8,
                                bleedTop: 6,
                                bleedBottom: 10,
                              ),
                            ),
                            buttons,
                          ],
                        );
                      },
                    )
                  else ...[
                    SizedBox(
                      width: 42,
                      height: 34,
                      child: IconButton(
                        tooltip: '返回',
                        icon: const Icon(
                          FontAwesomeIcons.arrowLeft,
                          size: 15,
                          color: Colors.white,
                          shadows: [
                            Shadow(blurRadius: 1.5, color: Colors.black),
                          ],
                        ),
                        onPressed: Get.back,
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 42,
                      height: 34,
                      child: IconButton(
                        tooltip: '返回主页',
                        icon: const Icon(
                          FontAwesomeIcons.house,
                          size: 15,
                          color: Colors.white,
                          shadows: [
                            Shadow(blurRadius: 1.5, color: Colors.black),
                          ],
                        ),
                        onPressed: videoDetailController
                            .plPlayerController
                            .onCloseAll,
                      ),
                    ),
                  ],
                  const Spacer(),
                  _moreBtn(
                    Colors.white,
                    shadows: const [
                      Shadow(
                        blurRadius: 1.5,
                        color: Colors.black,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            right: 12,
            top: height - 70,
            child: const PlayIcon(),
          ),
        ],
      );
    }
    return const SizedBox.shrink();
  });

  Widget _moreBtn(Color color, {List<Shadow>? shadows}) {
    final fallback = PopupMenuButton(
      icon: Icon(
        size: 22,
        Icons.more_vert,
        color: color,
        shadows: shadows,
      ),
      itemBuilder: (BuildContext context) => <PopupMenuEntry>[
        PopupMenuItem(
          onTap: introController.viewLater,
          child: const Text('稍后再看'),
        ),
        if (videoDetailController.epId == null)
          PopupMenuItem(
            onTap: () => videoDetailController.showNoteList(context),
            child: const Text('查看笔记'),
          ),
        if (!videoDetailController.isFileSource)
          PopupMenuItem(
            onTap: () => videoDetailController.onDownload(this.context),
            child: const Text('缓存视频'),
          ),
        if (videoDetailController.cover.value.isNotEmpty)
          PopupMenuItem(
            onTap: () =>
                ImageUtils.downloadImg([videoDetailController.cover.value]),
            child: const Text('保存封面'),
          ),
        if (!videoDetailController.isFileSource && videoDetailController.isUgc)
          PopupMenuItem(
            onTap: videoDetailController.toAudioPage,
            child: const Text('听音频'),
          ),
        PopupMenuItem(
          onTap: () {
            if (!Accounts.main.isLogin) {
              SmartDialog.showToast('账号未登录');
            } else {
              PageUtils.reportVideo(videoDetailController.aid);
            }
          },
          child: const Text('举报'),
        ),
      ],
    );
    if (!NativeIOSGlass.isIOS) return fallback;

    final entries = <(NativeIOSMenuItem, VoidCallback)>[
      (
        const NativeIOSMenuItem(title: '稍后再看', symbol: 'clock'),
        introController.viewLater,
      ),
      if (videoDetailController.epId == null)
        (
          const NativeIOSMenuItem(title: '查看笔记', symbol: 'note.text'),
          () => videoDetailController.showNoteList(context),
        ),
      if (!videoDetailController.isFileSource)
        (
          const NativeIOSMenuItem(title: '缓存视频', symbol: 'arrow.down.circle'),
          () => videoDetailController.onDownload(context),
        ),
      if (videoDetailController.cover.value.isNotEmpty)
        (
          const NativeIOSMenuItem(title: '保存封面', symbol: 'photo'),
          () => ImageUtils.downloadImg([videoDetailController.cover.value]),
        ),
      if (!videoDetailController.isFileSource && videoDetailController.isUgc)
        (
          const NativeIOSMenuItem(title: '听音频', symbol: 'headphones'),
          videoDetailController.toAudioPage,
        ),
      (
        const NativeIOSMenuItem(
          title: '举报',
          symbol: 'exclamationmark.bubble',
          destructive: true,
        ),
        () {
          if (!Accounts.main.isLogin) {
            SmartDialog.showToast('账号未登录');
          } else {
            PageUtils.reportVideo(videoDetailController.aid);
          }
        },
      ),
    ];

    return NativeIOSGlassButton(
      symbol: 'ellipsis',
      size: 36,
      symbolSize: 16,
      style: color == Colors.white
          ? NativeIOSButtonStyle.clear
          : NativeIOSButtonStyle.glass,
      foregroundColor: color,
      menuItems: [for (final e in entries) e.$1],
      onMenuSelected: (idx) {
        if (idx >= 0 && idx < entries.length) {
          entries[idx].$2();
        }
      },
      fallback: fallback,
    );
  }

  Widget plPlayer({
    required double width,
    required double height,
    bool isPipMode = false,
  }) => popScope(
    key: videoDetailController.videoPlayerKey,
    canPop:
        !isFullScreen &&
        !videoDetailController.plPlayerController.isDesktopPip &&
        (videoDetailController.horizontalScreen || isPortrait),
    onPopInvokedWithResult:
        videoDetailController.plPlayerController.onPopInvokedWithResult,
    child: Obx(
      () =>
          !videoDetailController.videoState.value ||
              !videoDetailController.autoPlay ||
              plPlayerController?.videoController == null
          ? const SizedBox.shrink()
          : PLVideoPlayer(
              maxWidth: width,
              maxHeight: height,
              plPlayerController: plPlayerController!,
              videoDetailController: videoDetailController,
              introController: introController,
              headerControl: HeaderControl(
                key: videoDetailController.headerCtrKey,
                isPortrait: isPortrait,
                controller: videoDetailController.plPlayerController,
                videoDetailCtr: videoDetailController,
                heroTag: heroTag,
              ),
              danmuWidget: isPipMode && pipNoDanmaku
                  ? null
                  : Obx(
                      () => PlDanmaku(
                        key: ValueKey(videoDetailController.cid.value),
                        isPipMode: isPipMode,
                        cid: videoDetailController.cid.value,
                        playerController: plPlayerController!,
                        isFullScreen: plPlayerController!.isFullScreen.value,
                        isFileSource: videoDetailController.isFileSource,
                        size: Size(width, height),
                      ),
                    ),
              showEpisodes: showEpisodes,
              showViewPoints: showViewPoints,
            ),
    ),
  );

  late ThemeData theme;
  ColorScheme get colorScheme => theme.colorScheme;
  late bool isPortrait;
  late double maxWidth;
  late double maxHeight;
  bool isWindowMode = false;
  late EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    Widget child;
    if (videoDetailController.plPlayerController.isPipMode) {
      child = plPlayer(width: maxWidth, height: maxHeight, isPipMode: true);
    } else if (!videoDetailController.horizontalScreen) {
      child = childWhenDisabled;
    } else if (maxWidth / maxHeight >= kScreenRatio) {
      child = childWhenDisabledLandscape;
    } else if (maxWidth / Style.aspectRatio16x9 < 0.4 * maxHeight) {
      child = childWhenDisabled;
    } else {
      child = childWhenDisabledAlmostSquare;
    }
    if (videoDetailController.plPlayerController.keyboardControl) {
      child = PlayerFocus(
        plPlayerController: videoDetailController.plPlayerController,
        introController: introController,
        onSendDanmaku: videoDetailController.showShootDanmakuSheet,
        canPlay: () {
          if (videoDetailController.autoPlay) {
            return true;
          }
          handlePlay();
          return false;
        },
        onSkipSegment: videoDetailController.onSkipSegment,
        child: child,
      );
    }
    final Widget pageBody =
        videoDetailController.plPlayerController.darkVideoPage
        ? Theme(data: theme, child: child)
        : child;
    if (NativeIOSGlass.isIOS) {
      return Obx(() {
        final fullScreen = isFullScreen;
        final locked =
            videoDetailController.plPlayerController.controlsLock.value;
        final topBarH = padding.top;
        return LiquidGlassDismissiblePage(
          enabled:
              isPortrait &&
              !fullScreen &&
              !videoDetailController.plPlayerController.isPipMode &&
              !locked,
          topPullBand: topBarH,
          videoBottom: topBarH + videoDetailController.minVideoHeight,
          videoBottomResolver: () {
            final r = videoDetailController.scrollRatio.value.clamp(0.0, 1.0);
            final liveH =
                videoDetailController.minVideoHeight * (1.0 - r) +
                kToolbarHeight * r;
            return topBarH + liveH;
          },
          canSwipeRightFromBody: () =>
              !(videoDetailController.childKey.currentState?.hasBottomSheet ??
                  false) &&
              videoDetailController.tabCtr.index == 0,
          canPullDownFromBody: () =>
              !(videoDetailController.childKey.currentState?.hasBottomSheet ??
                  false) &&
              videoDetailController.tabCtr.index == 0 &&
              (!videoDetailController.scrollCtr.hasClients ||
                  videoDetailController.scrollCtr.offset <= 2.0),
          isBodySheetOpen: () =>
              videoDetailController.childKey.currentState?.hasBottomSheet ??
              false,
          onDismiss: Get.back,
          child: pageBody,
        );
      });
    }
    return pageBody;
  }

  Widget buildTabBar({
    bool needIndicator = true,
    String? introText,
    bool showIntro = true,
    VoidCallback? onTap,
  }) {
    final tabs = [
      if (showIntro)
        videoDetailController.isFileSource
            ? '离线视频'
            : introText ?? (NativeIOSGlass.isIOS ? '详情' : '简介'),
      if (videoDetailController.showReply) '评论',
      if (_shouldShowSeasonPanel) '播放列表',
    ];
    if (videoDetailController.tabCtr.length != tabs.length) {
      videoDetailController.tabCtr.dispose();
      videoDetailController.tabCtr = TabController(
        vsync: videoDetailController,
        length: tabs.length,
        initialIndex: tabs.isEmpty
            ? 0
            : videoDetailController.tabCtr.index.clamp(0, tabs.length - 1),
      );
    }

    void animToTop(int value) {
      if (onTap != null) {
        onTap();
        return;
      }
      String text = tabs[value];
      if (videoDetailController.isFileSource ||
          text == '简介' ||
          text == '详情' ||
          text == '相关视频') {
        videoDetailController.introScrollCtr?.animToTop();
      } else if (text.startsWith('评论')) {
        _videoReplyController.animateToTop();
      }
    }

    Widget tabBar() {
      final flag = !needIndicator || tabs.length == 1;
      final flutterTabBar = TabBar(
        padding: .zero,
        dividerHeight: 0,
        labelPadding: .zero,
        dividerColor: Colors.transparent,
        controller: videoDetailController.tabCtr,
        indicator: flag ? const BoxDecoration() : null,
        labelColor: flag ? colorScheme.onSurface : null,
        labelStyle:
            TabBarTheme.of(context).labelStyle?.copyWith(fontSize: 13) ??
            const TextStyle(fontSize: 13),
        onTap: (value) {
          if (flag) {
            animToTop(value);
          } else if (!videoDetailController.tabCtr.indexIsChanging) {
            animToTop(value);
          }
        },
        tabs: tabs.map((text) {
          if (text == '评论') {
            return Obx(() {
              final count = _videoReplyController.count.value;
              return Tab(
                child: Text(
                  '评论${count == -1 ? '' : ' ${NumUtils.numFormat(count)}'}',
                  softWrap: false,
                  overflow: .visible,
                ),
              );
            });
          } else {
            return Tab(
              child: Text(text, softWrap: false, overflow: .visible),
            );
          }
        }).toList(),
      );

      if (!NativeIOSGlass.isIOS || flag) {
        return flutterTabBar;
      }

      return Obx(() {
        final count = _videoReplyController.count.value;
        final labels = tabs.map((text) {
          if (text == '评论') {
            return '评论${count == -1 ? '' : ' ${NumUtils.numFormat(count)}'}';
          }
          return text;
        }).toList();
        return LiquidGlassSyncedSegmentedTabBar(
          labels: labels,
          controller: videoDetailController.tabCtr,
          height: 36,
          onTap: (value) {
            if (!videoDetailController.tabCtr.indexIsChanging) {
              animToTop(value);
            }
          },
        );
      });
    }

    if (NativeIOSGlass.isIOS && isPortrait && tabs.isNotEmpty) {
      // Floats directly inside the portrait Stack over live ambient video spill
      // and top-dissolving intro/comment scroll views.
      return tabBar();
    }

    return SizedBox(
      height: 48,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            if (tabs.isEmpty)
              const Spacer()
            else
              Expanded(
                child: Align(
                  alignment: .centerLeft,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: NativeIOSGlass.isIOS
                          ? 106.0 * tabs.length
                          : 96.0 * tabs.length,
                    ),
                    child: tabBar(),
                  ),
                ),
              ),
            const SizedBox(width: 8),
            NativeIOSGlassButton(
              symbol: 'bubble.left',
              title: '发弹幕',
              width: 90,
              size: 34,
              symbolSize: 13,
              style: NativeIOSButtonStyle.glass,
              onPressed: videoDetailController.showShootDanmakuSheet,
              fallback: LiquidGlassPill(
                variant: LiquidGlassVariant.subtle,
                enableBlur: false,
                showShadow: false,
                height: 30,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                onTap: videoDetailController.showShootDanmakuSheet,
                child: Center(
                  child: Text(
                    '发弹幕',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Obx(
              () {
                final ctr = videoDetailController.plPlayerController;
                final enableShowDanmaku = ctr.enableShowDanmaku.value;
                void toggleDanmaku() {
                  final newVal = !enableShowDanmaku;
                  ctr.enableShowDanmaku.value = newVal;
                  if (!ctr.tempPlayerConf) {
                    GStorage.setting.put(
                      SettingBoxKey.enableShowDanmaku,
                      newVal,
                    );
                  }
                }

                return NativeIOSGlassButton(
                  symbol: enableShowDanmaku
                      ? 'captions.bubble.fill'
                      : 'captions.bubble',
                  size: 34,
                  symbolSize: 15,
                  style: NativeIOSButtonStyle.glass,
                  foregroundColor: enableShowDanmaku
                      ? colorScheme.primary
                      : colorScheme.onSurfaceVariant,
                  onPressed: toggleDanmaku,
                  fallback: SizedBox.square(
                    dimension: 38,
                    child: IconButton(
                      onPressed: toggleDanmaku,
                      icon: Icon(
                        size: 22,
                        enableShowDanmaku
                            ? CustomIcons.dm_on
                            : CustomIcons.dm_off,
                        color: enableShowDanmaku
                            ? colorScheme.secondary
                            : colorScheme.outline,
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget videoPlayer({required double width, required double height}) {
    final isFullScreen = this.isFullScreen;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        const Positioned.fill(
          child: ColoredBox(
            color: Colors.black,
            isAntiAlias: false,
          ),
        ),

        plPlayer(width: width, height: height),

        // Keep exact cached card cover visible over the black player canvas
        // until media_kit decodes its first real video frame (or until user
        // taps Play when autoPlay == false), using the source card's exact
        // RAM-cached ImageProvider as instant 0ms placeholder so the TV loading
        // icon NEVER flashes between zoom flight and live video.
        Obx(() {
          final cover = videoDetailController.cover.value;
          final autoPlay = videoDetailController.autoPlay;
          final videoReady = videoDetailController.videoState.value;
          final videoCtr = videoReady
              ? videoDetailController.plPlayerController.videoController
              : null;
          final route = ModalRoute.of(context);
          final cachedProvider = route is LiquidGlassZoomPageRoute
              ? route.zoomOrigin?.coverImageProvider
              : null;

          Widget buildCover({bool interactive = false}) {
            if (cover.isEmpty && cachedProvider == null) {
              return const SizedBox.shrink();
            }
            final Widget img = cover.isNotEmpty
                ? NetworkImgLayer(
                    src: cover,
                    width: width,
                    height: height,
                    borderRadius: BorderRadius.zero,
                    fadeInDuration: Duration.zero,
                    fadeOutDuration: Duration.zero,
                    getPlaceHolder: cachedProvider != null
                        ? () => Image(
                            image: cachedProvider,
                            width: width,
                            height: height,
                            fit: BoxFit.cover,
                            gaplessPlayback: true,
                          )
                        : () => Center(child: Image.asset(Assets.loading)),
                  )
                : Image(
                    image: cachedProvider!,
                    width: width,
                    height: height,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                  );
            return Positioned.fill(
              child: interactive
                  ? GestureDetector(
                      onTap: handlePlay,
                      behavior: .opaque,
                      child: img,
                    )
                  : IgnorePointer(child: img),
            );
          }

          if (!autoPlay) {
            return buildCover(interactive: true);
          }
          if (videoCtr == null) {
            return buildCover();
          }
          return ValueListenableBuilder<Rect?>(
            valueListenable: videoCtr.rect,
            builder: (context, rect, child) {
              final hasFrame =
                  rect != null && rect.width > 1.0 && rect.height > 1.0;
              return Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedOpacity(
                    opacity: hasFrame ? 0.0 : 1.0,
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOut,
                    child: child,
                  ),
                ),
              );
            },
            child: cover.isNotEmpty
                ? NetworkImgLayer(
                    src: cover,
                    width: width,
                    height: height,
                    borderRadius: BorderRadius.zero,
                    fadeInDuration: Duration.zero,
                    fadeOutDuration: Duration.zero,
                    getPlaceHolder: cachedProvider != null
                        ? () => Image(
                            image: cachedProvider,
                            width: width,
                            height: height,
                            fit: BoxFit.cover,
                            gaplessPlayback: true,
                          )
                        : () => Center(child: Image.asset(Assets.loading)),
                  )
                : cachedProvider != null
                ? Image(
                    image: cachedProvider,
                    width: width,
                    height: height,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                  )
                : const SizedBox.shrink(),
          );
        }),
        manualPlayerWidget(height),

        if (videoDetailController.plPlayerController.enableBlock ||
            videoDetailController.continuePlayingPart)
          Positioned(
            left: 16,
            bottom: isFullScreen ? max(75, maxHeight * 0.25) : 75,
            width: MediaQuery.textScalerOf(context).scale(168),
            child: AnimatedList(
              padding: EdgeInsets.zero,
              key: videoDetailController.listKey,
              reverse: true,
              shrinkWrap: true,
              initialItemCount: videoDetailController.listData.length,
              itemBuilder: (context, index, animation) {
                return _buildOverlayToastItem(
                  videoDetailController.listData[index],
                  animation,
                );
              },
            ),
          ),

        // for debug
        // Positioned(
        //   right: 16,
        //   bottom: 75,
        //   child: FilledButton.tonal(
        //     onPressed: () {
        //       videoDetailController.onAddItem(
        //         SegmentModel(
        //           UUID: '',
        //           segmentType:
        //               SegmentType.values[Utils.random.nextInt(
        //                 SegmentType.values.length,
        //               )],
        //           segment: Pair(first: 0, second: 0),
        //           skipType: SkipType.alwaysSkip,
        //         ),
        //       );
        //     },
        //     child: const Text('skip'),
        //   ),
        // ),
        // Positioned(
        //   right: 16,
        //   bottom: 120,
        //   child: FilledButton.tonal(
        //     onPressed: () {
        //       videoDetailController.onAddItem(2);
        //     },
        //     child: const Text('index'),
        //   ),
        // ),
        Obx(
          () {
            if (videoDetailController.showSteinEdgeInfo.value) {
              try {
                return Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: 16,
                      right: 16,
                      bottom: plPlayerController?.showControls.value == true
                          ? 75
                          : 16,
                    ),
                    child: Wrap(
                      spacing: 25,
                      runSpacing: 10,
                      children: videoDetailController
                          .steinEdgeInfo!
                          .edges!
                          .questions!
                          .first
                          .choices!
                          .map((item) {
                            return LiquidGlassPill(
                              variant: LiquidGlassVariant.clear,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              onTap: () {
                                ugcIntroController.onChangeEpisode(
                                  item,
                                  isStein: true,
                                );
                                videoDetailController.getSteinEdgeInfo(item.id);
                              },
                              child: Text(
                                item.option!,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            );
                          })
                          .toList(),
                    ),
                  ),
                );
              } catch (e) {
                if (kDebugMode) debugPrint('build stein edges: $e');
                return const SizedBox.shrink();
              }
            }
            return const SizedBox.shrink();
          },
        ),
      ],
    );
  }

  Widget _buildOverlayToastItem(Object item, Animation<double> animation) {
    final label = item is SegmentModel
        ? '跳过: ${item.segmentType.shortTitle}'
        : '上次看到第${(item as int) + 1}P，点击跳转';
    return Align(
      alignment: Alignment.centerLeft,
      child: SlideTransition(
        position: animation.drive(
          Tween<Offset>(
            begin: const Offset(-1.0, 0.0),
            end: Offset.zero,
          ).chain(CurveTween(curve: LiquidGlassMotion.springCurve)),
        ),
        child: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: GestureDetector(
            onHorizontalDragUpdate: (DragUpdateDetails details) {
              if (details.delta.dx < 0) {
                videoDetailController.onRemoveItem(
                  videoDetailController.listData.indexOf(item),
                  item,
                );
              }
            },
            child: LiquidGlassPill(
              variant: LiquidGlassVariant.clear,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              onTap: () {
                if (item is int) {
                  try {
                    final part =
                        ugcIntroController.videoDetail.value.pages![item];
                    ugcIntroController.onChangeEpisode(part);
                    SmartDialog.showToast('已跳至第${item + 1}P');
                  } catch (e) {
                    if (kDebugMode) debugPrint('$e');
                    SmartDialog.showToast('跳转失败');
                  }
                  videoDetailController.onRemoveItem(
                    videoDetailController.listData.indexOf(item),
                    item,
                  );
                } else if (item is SegmentModel) {
                  videoDetailController
                    ..onSkip(item)
                    ..onRemoveItem(
                      videoDetailController.listData.indexOf(item),
                      item,
                    );
                }
              },
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget localIntroPanel({
    bool needCtr = true,
  }) {
    return CustomScrollView(
      controller: needCtr
          ? videoDetailController.effectiveIntroScrollCtr
          : null,
      physics: !needCtr ? platformAlwaysClampingPhysics : null,
      key: const PageStorageKey(CommonIntroController),
      slivers: [
        SliverPadding(
          padding: EdgeInsets.only(top: 7, bottom: padding.bottom + 100),
          sliver: LocalIntroPanel(
            key: videoRelatedKey,
            heroTag: heroTag,
          ),
        ),
      ],
    );
  }

  Widget videoIntro({
    double? width,
    double? height,
    bool? isHorizontal,
    bool needRelated = true,
    bool needCtr = true,
  }) {
    if (videoDetailController.isFileSource) {
      return localIntroPanel(needCtr: needCtr);
    }

    final useFloatingTopFade = NativeIOSGlass.isIOS && isPortrait && !needCtr;
    Widget child = CustomScrollView(
      key: const PageStorageKey(CommonIntroController),
      controller: needCtr
          ? videoDetailController.effectiveIntroScrollCtr
          : null,
      physics: !needCtr ? platformAlwaysClampingPhysics : null,
      slivers: [
        if (useFloatingTopFade)
          const SliverToBoxAdapter(child: SizedBox(height: 52)),
        if (videoDetailController.isUgc) ...[
          UgcIntroPanel(
            key: videoIntroKey,
            heroTag: heroTag,
            showAiBottomSheet: showAiBottomSheet,
            showEpisodes: showEpisodes,
            onShowMemberPage: onShowMemberPage,
            isPortrait: isPortrait,
            isHorizontal: isHorizontal ?? width! / height! >= kScreenRatio,
          ),
          if (needRelated && videoDetailController.showRelatedVideo) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(
                  top: Style.safeSpace,
                ),
                child: Divider(
                  height: 1,
                  indent: 12,
                  endIndent: 12,
                  color: colorScheme.outline.withValues(alpha: .08),
                ),
              ),
            ),
            RelatedVideoPanel(key: videoRelatedKey, heroTag: heroTag),
          ],
        ] else
          PgcIntroPage(
            key: videoIntroKey,
            heroTag: heroTag,
            showEpisodes: showEpisodes,
            showIntroDetail: showIntroDetail,
            maxWidth: width ?? maxWidth,
            isPortrait: isPortrait,
          ),
        SliverToBoxAdapter(
          child: SizedBox(
            height:
                (videoDetailController.isPlayAll && !isPortrait
                    ? 80
                    : Style.safeSpace) +
                padding.bottom,
          ),
        ),
      ],
    );

    if (useFloatingTopFade) {
      child = LiquidGlassTopEdgeFade(
        fadeStart: 8.0,
        fadeEnd: 48.0,
        child: child,
      );
    }

    if (videoDetailController.isPlayAll) {
      child = IntroLayout(
        body: child,
        playlist: Padding(
          padding: .only(left: 12, right: 12, bottom: 12 + padding.bottom),
          child: LiquidGlassSurface(
            variant: LiquidGlassVariant.prominent,
            borderRadius: const BorderRadius.all(Radius.circular(20)),
            tintColor: colorScheme.primary,
            height: 54,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            onTap: () => videoDetailController.showMediaListPanel(context),
            child: Row(
              spacing: 10,
              children: [
                Icon(
                  Icons.playlist_play,
                  size: 24,
                  color: colorScheme.primary,
                ),
                Expanded(
                  child: Text(
                    videoDetailController.watchLaterTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colorScheme.onSurface,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
                Icon(
                  Icons.keyboard_arrow_up_rounded,
                  size: 26,
                  color: colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      );
    }
    return KeepAliveWrapper(child: child);
  }

  Widget get seasonPanel {
    if (videoDetailController.isUgc) return ugcSeasonPanel;
    return pgcSeasonPanel;
  }

  Widget get pgcSeasonPanel {
    Widget child = EpisodePanel(
      type: .pgc,
      isSidePanel: true,
      enableSlide: false,
      introController: introController,
    );
    if (pgcIntroController.pgcItem.hasSeasons) {
      child = Column(
        children: [
          Padding(
            padding: const .only(left: 12, top: 8, right: 12),
            child: Builder(
              builder: (context) {
                return pgc.SeasonPanel(
                  pgcController: pgcIntroController,
                  onSeasonChanged: () {
                    if (context.mounted) (context as Element).markNeedsBuild();
                    final introState = videoIntroKey.currentState;
                    if (introState != null && introState.mounted) {
                      introState.setState(() {});
                    }
                  },
                );
              },
            ),
          ),
          Expanded(child: child),
        ],
      );
    }
    return KeepAliveWrapper(child: child);
  }

  Widget get ugcSeasonPanel {
    final videoDetail = ugcIntroController.videoDetail.rawValue;
    return KeepAliveWrapper(
      child: Column(
        children: [
          if (videoDetail.hasParts)
            if (videoDetail.ugcSeason != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: PagePanel(
                  showList: false,
                  showEpisodes: showEpisodes,
                  ugcIntroController: ugcIntroController,
                ),
              )
            else
              Expanded(
                child: EpisodePanel(
                  type: .part,
                  isSidePanel: true,
                  enableSlide: false,
                  onReverse: () => onReversePlay(isSeason: false),
                  introController: introController,
                ),
              ),
          if (videoDetail.ugcSeason != null) ...[
            if (videoDetail.hasParts) ...[
              const SizedBox(height: 8),
              Divider(
                height: 1,
                color: colorScheme.outline.withValues(alpha: 0.1),
              ),
            ],
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: ugc.SeasonPanel(
                canTap: false,
                showEpisodes: showEpisodes,
                ugcIntroController: ugcIntroController,
              ),
            ),
            Expanded(
              child: EpisodePanel(
                type: .season,
                isSidePanel: true,
                enableSlide: false,
                onReverse: () => onReversePlay(isSeason: true),
                introController: introController,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget videoReplyPanel({bool isNested = false}) => VideoReplyPanel(
    key: videoReplyPanelKey,
    isNested: isNested,
    heroTag: heroTag,
  );

  // ai总结
  void showAiBottomSheet() {
    videoDetailController.childKey.currentState?.showBottomSheet(
      constraints: const BoxConstraints(),
      (context) =>
          AiConclusionPanel(item: ugcIntroController.aiConclusionResult!),
    );
  }

  void showIntroDetail(
    PgcInfoModel videoDetail,
    List<VideoTagItem>? videoTags,
  ) {
    videoDetailController.childKey.currentState?.showBottomSheet(
      constraints: const BoxConstraints(),
      (context) => PgcIntroPanel(
        item: videoDetail,
        videoTags: videoTags,
      ),
    );
  }

  void showEpisodes({EpisodeType? type, PgcEpisodeType? episodeType}) {
    if (type == null) {
      videoDetailController.showMediaListPanel(context);
      return;
    }
    final isModal = isFullScreen || videoDetailController.showVideoSheet;
    final child = EpisodePanel(
      type: type,
      episodeType: episodeType,
      isSidePanel: false,
      isModal: isModal,
      enableSlide: !isModal,
      onReverse: () => onReversePlay(isSeason: type == .season),
      introController: introController,
    );
    if (isModal) {
      PageUtils.showVideoBottomSheet(context, child: child);
    } else {
      videoDetailController.childKey.currentState?.showBottomSheet(
        constraints: const BoxConstraints(),
        (context) => child,
      );
    }
  }

  void onReversePlay({required bool isSeason}) {
    if (isSeason && videoDetailController.isPlayAll) {
      SmartDialog.showToast('当前为播放全部，合集不支持倒序');
      return;
    }

    final videoDetail = ugcIntroController.videoDetail.value;

    void updateIndex() {
      ugcIntroController.updateIndex(data: videoDetail, force: true);
    }

    if (isSeason) {
      if (!videoDetail.hasSeason) return;
      // reverse season
      final section =
          videoDetail.ugcSeason!.sections![ugcIntroController.sectionIndex];
      section
        ..isReversed = !section.isReversed
        ..episodes = section.episodes!.reversed.toList();

      if (!videoDetailController.plPlayerController.reverseFromFirst) {
        // keep current episode
        updateIndex();
      } else {
        // switch to first episode
        final episode = section.episodes!.first;
        if (episode.cid != videoDetailController.cid.value) {
          ugcIntroController.onChangeEpisode(episode);
        } else {
          updateIndex();
        }
      }
    } else {
      if (!videoDetail.hasParts) return;
      // reverse part
      videoDetail
        ..isPageReversed = !videoDetail.isPageReversed
        ..pages = videoDetail.pages!.reversed.toList();
      if (!videoDetailController.plPlayerController.reverseFromFirst) {
        // keep current episode
        updateIndex();
      } else {
        // switch to first episode
        final episode = videoDetail.pages!.first;
        if (episode.cid != videoDetailController.cid.value) {
          ugcIntroController.onChangeEpisode(episode);
        } else {
          updateIndex();
        }
      }
    }
  }

  void showViewPoints() {
    if (isFullScreen || videoDetailController.showVideoSheet) {
      final child = ViewPointsPage(
        enableSlide: false,
        videoDetailController: videoDetailController,
        plPlayerController: plPlayerController,
      );
      PageUtils.showVideoBottomSheet(
        context,
        child: videoDetailController.plPlayerController.darkVideoPage
            ? Theme(data: theme, child: child)
            : child,
      );
    } else {
      videoDetailController.childKey.currentState?.showBottomSheet(
        constraints: const BoxConstraints(),
        (context) => ViewPointsPage(
          videoDetailController: videoDetailController,
          plPlayerController: plPlayerController,
        ),
      );
    }
  }

  void onShowMemberPage(int? mid) {
    videoDetailController.childKey.currentState?.showBottomSheet(
      constraints: const BoxConstraints(),
      dragHeight: 100,
      (context) {
        return HorizontalMemberPage(
          mid: mid,
          videoDetailController: videoDetailController,
          ugcIntroController: ugcIntroController,
        );
      },
    );
  }
}
