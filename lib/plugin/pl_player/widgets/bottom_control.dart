import 'package:PiliPlus/common/widgets/glass/glass.dart';
import 'package:PiliPlus/common/widgets/progress_bar/audio_video_progress_bar.dart';
import 'package:PiliPlus/common/widgets/progress_bar/segment_progress_bar.dart';
import 'package:PiliPlus/pages/video/controller.dart';
import 'package:PiliPlus/plugin/pl_player/controller.dart';
import 'package:PiliPlus/plugin/pl_player/view/view.dart';
import 'package:PiliPlus/utils/extension/theme_ext.dart';
import 'package:PiliPlus/utils/feed_back.dart';
import 'package:PiliPlus/utils/platform_utils.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

class BottomControl extends StatelessWidget {
  const BottomControl({
    super.key,
    required this.maxWidth,
    required this.isFullScreen,
    required this.animCtr,
    required this.controller,
    required this.buildBottomControl,
    required this.videoDetailController,
    this.backdropKey,
  });

  final double maxWidth;
  final bool isFullScreen;
  final AnimationController animCtr;
  final PlPlayerController controller;
  final ValueGetter<Widget> buildBottomControl;
  final VideoDetailController videoDetailController;
  final BackdropKey? backdropKey;

  void onDragStart(ThumbDragDetails duration) {
    feedBack();
    controller.onSeekStart(duration.seconds);
  }

  void onDragUpdate(ThumbDragDetails duration) {
    if (!controller.isFileSource && controller.showSeekPreview) {
      controller.updatePreviewIndex(duration.seconds);
      if (controller.hoverDx != null) {
        controller.hoverDx = duration.localPosition.dx;
      }
    }
    controller.seekPosition.value = duration.seconds;
  }

  void onSeek(int milliseconds) {
    controller
      ..hoverDx = null
      ..position.value = milliseconds ~/ 1000
      ..onSeekEnd()
      ..seekTo(Duration(milliseconds: milliseconds));
  }

  void _onHover(double dx, int seconds) {
    if (animCtr.isAnimating) return;
    if (controller.isSeeking.rawValue) return;
    controller
      ..hoverDx = dx
      ..seekPosition.value = seconds
      ..updatePreviewIndex(seconds);
  }

  void _onExit() {
    if (controller.isSeeking.rawValue || controller.hoverDx == null) {
      return;
    }
    controller
      ..hidePreview()
      ..hideTaskControls();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    final primary = colorScheme.isLight
        ? colorScheme.inversePrimary
        : colorScheme.primary;
    final useIOSStyle = NativeIOSGlass.isIOS;
    final activeTrackColor = useIOSStyle ? Colors.white : primary;
    final thumbGlowColor = useIOSStyle
        ? const Color(0x3DFFFFFF)
        : primary.withValues(alpha: 0.42);
    final bufferedBarColor = Colors.white.withValues(alpha: 0.38);

    final enableHover =
        PlatformUtils.isDesktop &&
        controller.showSeekPreview &&
        !controller.isFileSource;

    return Padding(
      padding: EdgeInsets.fromLTRB(12, 4, 12, isFullScreen ? 10 : 8),
      child: Obx(
        () => LiquidGlassSurface(
          variant: LiquidGlassVariant.clear,
          borderRadius: const BorderRadius.all(Radius.circular(22)),
          backdropKey: backdropKey,
          enableBlur: controller.showControls.value,
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          showShadow: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 2, 4, 4),
                child: Offstage(
                  offstage: !controller.showControls.value,
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.bottomCenter,
                    children: [
                      Obx(
                        () => ProgressBar(
                          progress: controller.progress,
                          buffered: controller.buffered.value,
                          total: controller.duration.value,
                          progressBarColor: activeTrackColor,
                          baseBarColor: const Color(0x45FFFFFF),
                          bufferedBarColor: bufferedBarColor,
                          thumbColor: Colors.white,
                          thumbGlowColor: thumbGlowColor,
                          barHeight: useIOSStyle ? 5.0 : 4.0,
                          thumbRadius: useIOSStyle ? 6.5 : 7.0,
                          thumbGlowRadius: useIOSStyle ? 18 : 24,
                          onDragStart: onDragStart,
                          onDragUpdate: onDragUpdate,
                          onSeek: onSeek,
                          onHover: enableHover ? _onHover : null,
                          onExit: enableHover ? _onExit : null,
                        ),
                      ),
                      if (controller.enableBlock &&
                          videoDetailController.segmentProgressList.isNotEmpty)
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 5.0,
                          child: SegmentProgressBar(
                            segments: videoDetailController.segmentProgressList,
                          ),
                        ),
                      if (controller.showViewPoints &&
                          videoDetailController.viewPointList.isNotEmpty &&
                          videoDetailController.showVP.value)
                        Padding(
                          padding: const .only(bottom: 9.0),
                          child: ViewPointSegmentProgressBar(
                            segments: videoDetailController.viewPointList,
                            onSeek: PlatformUtils.isDesktop
                                ? controller.seekTo
                                : null,
                          ),
                        ),
                      if (videoDetailController.showDmTrendChart.value)
                        if (videoDetailController.dmTrend.value?.dataOrNull
                            case final list?)
                          buildDmChart(
                            activeTrackColor,
                            list,
                            videoDetailController,
                            4.5,
                          ),
                    ],
                  ),
                ),
              ),
              buildBottomControl(),
            ],
          ),
        ),
      ),
    );
  }
}
