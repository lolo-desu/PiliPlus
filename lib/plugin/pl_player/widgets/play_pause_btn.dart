import 'dart:async';

import 'package:PiliPlus/common/widgets/glass/native_ios_glass.dart';
import 'package:PiliPlus/plugin/pl_player/controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';

class PlayOrPauseButton extends StatefulWidget {
  final PlPlayerController plPlayerController;

  const PlayOrPauseButton({
    super.key,
    required this.plPlayerController,
  });

  @override
  PlayOrPauseButtonState createState() => PlayOrPauseButtonState();
}

class PlayOrPauseButtonState extends State<PlayOrPauseButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller;
  late final StreamSubscription<bool> subscription;
  late Player player;

  @override
  void initState() {
    super.initState();
    player = widget.plPlayerController.videoPlayerController!;
    controller = AnimationController(
      vsync: this,
      value: player.state.playing ? 1 : 0,
      duration: const Duration(milliseconds: 180),
    );
    subscription = player.stream.playing.listen((playing) {
      if (!mounted) return;
      if (playing) {
        controller.forward();
      } else {
        controller.reverse();
      }
    });
  }

  void _handleTap() {
    NativeIOSGlass.hapticSelection();
    // Optimistically animate on Frame 0 instead of waiting ~100-200ms for
    // mpv's async playing stream roundtrip (stream listener still reconciles).
    final willPlay = !player.state.playing;
    if (willPlay) {
      controller.forward();
    } else {
      controller.reverse();
    }
    widget.plPlayerController.onDoubleTapCenter();
  }

  @override
  void dispose() {
    subscription.cancel();
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 42,
      height: 34,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _handleTap,
        child: Center(
          child: AnimatedIcon(
            semanticLabel: player.state.playing ? '暂停' : '播放',
            progress: controller,
            icon: AnimatedIcons.play_pause,
            color: Colors.white,
            size: 20,
          ),
        ),
      ),
    );
  }
}
