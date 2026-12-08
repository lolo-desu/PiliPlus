import 'dart:async' show Completer;

import 'package:PiliPlus/common/widgets/glass/liquid_glass_controls.dart'
    show LiquidGlassZoomOrigin;
import 'package:PiliPlus/common/widgets/glass/native_ios_glass.dart';
import 'package:PiliPlus/common/widgets/video_card/video_card_v.dart';
import 'package:PiliPlus/plugin/pl_player/controller.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:flutter/gestures.dart'
    show
        GestureBinding,
        PointerAddedEvent,
        PointerDeviceKind,
        PointerDownEvent,
        PointerMoveEvent,
        PointerRemovedEvent,
        PointerUpEvent;
import 'package:flutter/scheduler.dart' show SchedulerBinding;
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart' show Media;

/// Deterministic in-app interactive demo driver for iOS 26 Simulator MP4
/// video verification (`--dart-define=SIM_DEMO_SCRIPT=true`).
///
/// Exercises real user flows at 60fps:
/// 1. Real Home feed scroll (blur fade behind Dynamic Island + bottom UITabBar)
/// 2. Left card tap -> 560ms decoupled card-to-page zoom morph
/// 3. Live video playback (with local CI H.264 stream fallback if Bilibili CDN
///    is geo-blocked on US runners) + real-time top-bar ambient reflection
/// 4. Tap video center to verify ZERO in-player back/header buttons
/// 5. Comments tab switch & scroll
/// 6. Slow 2D left-edge interactive drag + mid-drag hold + fly-back into Left Card
/// 7. Right card tap -> 560ms zoom morph -> center video pull-down 2D dismiss
abstract final class SimDemoDriver {
  static bool _started = false;
  static int _nextPointer = 9000;

  static void startIfEnabled() {
    if (!const bool.fromEnvironment('SIM_DEMO_SCRIPT') || _started) return;
    _started = true;
    GStorage.setting.put(SettingBoxKey.autoPlayEnable, true);
    Future<void>.microtask(_run);
  }

  static void _emit(String stage) {
    debugPrint('SIM_DEMO_EVENT:$stage');
  }

  static Future<void> _waitFrame() async {
    final c = Completer<void>();
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!c.isCompleted) c.complete();
    });
    SchedulerBinding.instance.scheduleFrame();
    await c.future;
  }

  static Size _screenSize() {
    final view = WidgetsBinding.instance.platformDispatcher.implicitView;
    if (view == null) return const Size(393, 852);
    return view.physicalSize / view.devicePixelRatio;
  }

  static List<Rect> _findVisibleVideoCards(Size screen) {
    final rects = <Rect>[];
    final root = WidgetsBinding.instance.rootElement;
    if (root == null) return rects;

    void walk(Element el) {
      if (el.widget is VideoCardV) {
        final ro = el.renderObject;
        if (ro is RenderBox && ro.hasSize && ro.attached) {
          final topLeft = ro.localToGlobal(Offset.zero);
          final r = topLeft & ro.size;
          if (r.top >= 96 &&
              r.bottom <= screen.height - 96 &&
              r.left >= 0 &&
              r.right <= screen.width &&
              r.width > 80 &&
              r.height > 80) {
            rects.add(r);
          }
        }
        return;
      }
      el.visitChildren(walk);
    }

    walk(root);
    rects.sort((a, b) {
      final rowDiff = (a.top - b.top).abs();
      if (rowDiff > 24) return a.top.compareTo(b.top);
      return a.left.compareTo(b.left);
    });
    return rects;
  }

  static TabController? _findActiveVideoTabController() {
    TabController? found;
    final root = WidgetsBinding.instance.rootElement;
    if (root == null) return null;

    void walk(Element el) {
      final w = el.widget;
      if (w is NativeIOSSegmentedTabBar) {
        found = w.controller;
      }
      el.visitChildren(walk);
    }

    walk(root);
    return found;
  }

  static Future<void> _ensureLivePlaybackForDemo() async {
    try {
      // Wait up to 8s for opening morph + VideoDetailPageV + PlPlayerController
      PlPlayerController? ctr;
      for (int i = 0; i < 32; i++) {
        ctr = PlPlayerController.instance;
        if (ctr?.videoPlayerController != null) break;
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
      final player = ctr?.videoPlayerController;
      if (player == null) {
        debugPrint('SIM_DEMO: videoPlayerController still null after 8s');
        return;
      }
      // Wait briefly to see if Bilibili CDN stream decoded a real frame
      for (int i = 0; i < 5; i++) {
        if (player.state.width > 0 && player.state.playing) {
          debugPrint('SIM_DEMO: Bilibili live stream playing (${player.state.width}x${player.state.height})');
          return;
        }
        await Future<void>.delayed(const Duration(milliseconds: 350));
      }
      // Fall back to local H.264 color-sweep stream on 127.0.0.1:18765 so
      // real-time 60fps GPU mirrored top reflection is unmistakably visible.
      debugPrint('SIM_DEMO: Opening local CI demo MP4 for real-time ambient test');
      await player.open(
        const Media('http://127.0.0.1:18765/demo.mp4'),
        play: true,
      );
      await player.play();
    } catch (e) {
      debugPrint('SIM_DEMO: live playback fallback error: $e');
    }
  }

  static Future<bool> _tapCardAndWaitRoute(Rect card, String label) async {
    debugPrint('SIM_DEMO: tapping $label card at ${card.center}');
    await _tap(card.center);
    for (int i = 0; i < 16; i++) {
      if (LiquidGlassZoomOrigin.activeHiddenCardKey.value != null) {
        return true;
      }
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    return LiquidGlassZoomOrigin.activeHiddenCardKey.value != null;
  }

  static Future<void> _tap(Offset pos) async {
    final pointer = ++_nextPointer;
    final gb = GestureBinding.instance;
    final now = Duration(milliseconds: DateTime.now().millisecondsSinceEpoch);
    gb
      ..handlePointerEvent(
        PointerAddedEvent(
          timeStamp: now,
          kind: PointerDeviceKind.touch,
          pointer: pointer,
          position: pos,
        ),
      )
      ..handlePointerEvent(
        PointerDownEvent(
          timeStamp: now + const Duration(milliseconds: 8),
          kind: PointerDeviceKind.touch,
          pointer: pointer,
          position: pos,
        ),
      );
    await Future<void>.delayed(const Duration(milliseconds: 55));
    final upTime = Duration(
      milliseconds: DateTime.now().millisecondsSinceEpoch,
    );
    gb
      ..handlePointerEvent(
        PointerUpEvent(
          timeStamp: upTime,
          kind: PointerDeviceKind.touch,
          pointer: pointer,
          position: pos,
        ),
      )
      ..handlePointerEvent(
        PointerRemovedEvent(
          timeStamp: upTime + const Duration(milliseconds: 8),
          kind: PointerDeviceKind.touch,
          pointer: pointer,
          position: pos,
        ),
      );
  }

  static Future<void> _smoothDrag({
    required Offset from,
    required Offset to,
    Duration duration = const Duration(milliseconds: 520),
    Duration holdBeforeRelease = Duration.zero,
    VoidCallback? onMidHold,
  }) async {
    final pointer = ++_nextPointer;
    final gb = GestureBinding.instance;
    var ts = Duration(milliseconds: DateTime.now().millisecondsSinceEpoch);
    gb
      ..handlePointerEvent(
        PointerAddedEvent(
          timeStamp: ts,
          kind: PointerDeviceKind.touch,
          pointer: pointer,
          position: from,
        ),
      )
      ..handlePointerEvent(
        PointerDownEvent(
          timeStamp: ts + const Duration(milliseconds: 4),
          kind: PointerDeviceKind.touch,
          pointer: pointer,
          position: from,
        ),
      );

    // Step past the 8pt zoom-dismiss threshold in two 9pt micro-steps (36ms
    // total) so:
    //  1) _ZoomDismissGestureRecognizer (8pt) wins BEFORE inner PLVideoPlayer
    //     VerticalDragGestureRecognizer (18pt slop) on center-video pull-down,
    //  2) total displacement clears 18pt in 36ms so LongPressGestureRecognizer
    //     (500ms) can NEVER falsely trigger on slow software CI frames.
    final totalVec = to - from;
    final totalDist = totalVec.distance;
    Offset prev = from;
    if (totalDist > 22.0) {
      for (final stepDist in const [9.5, 19.0]) {
        await Future<void>.delayed(const Duration(milliseconds: 18));
        final kick = from + totalVec * (stepDist / totalDist);
        ts = Duration(milliseconds: DateTime.now().millisecondsSinceEpoch);
        gb.handlePointerEvent(
          PointerMoveEvent(
            timeStamp: ts,
            kind: PointerDeviceKind.touch,
            pointer: pointer,
            position: kick,
            delta: kick - prev,
          ),
        );
        prev = kick;
      }
    }

    final startPos = prev;
    final sw = Stopwatch()..start();
    final totalMs = duration.inMilliseconds.clamp(120, 4000);
    while (true) {
      await _waitFrame();
      final raw = (sw.elapsedMilliseconds / totalMs).clamp(0.0, 1.0);
      final eased = Curves.easeOutCubic.transform(raw);
      final stepPos = Offset.lerp(startPos, to, eased)!;
      final delta = stepPos - prev;
      if (delta.distance > 0.25 || raw >= 1.0) {
        prev = stepPos;
        ts = Duration(milliseconds: DateTime.now().millisecondsSinceEpoch);
        gb.handlePointerEvent(
          PointerMoveEvent(
            timeStamp: ts,
            kind: PointerDeviceKind.touch,
            pointer: pointer,
            position: prev,
            delta: delta,
          ),
        );
      }
      if (raw >= 1.0) break;
    }

    if (onMidHold != null) {
      await Future<void>.delayed(const Duration(milliseconds: 120));
      onMidHold();
    }
    if (holdBeforeRelease > Duration.zero) {
      await Future<void>.delayed(holdBeforeRelease);
    }

    ts = Duration(milliseconds: DateTime.now().millisecondsSinceEpoch);
    gb
      ..handlePointerEvent(
        PointerUpEvent(
          timeStamp: ts,
          kind: PointerDeviceKind.touch,
          pointer: pointer,
          position: prev,
        ),
      )
      ..handlePointerEvent(
        PointerRemovedEvent(
          timeStamp: ts + const Duration(milliseconds: 8),
          kind: PointerDeviceKind.touch,
          pointer: pointer,
          position: prev,
        ),
      );
  }

  static Future<void> _run() async {
    try {
      final screen = _screenSize();
      debugPrint('SIM_DEMO: screen=${screen.width}x${screen.height}');

      // 1. Wait for Home feed cards to mount & thumbnails to decode (with pull-
      //    to-refresh retry if first unauthenticated request was slow)
      List<Rect> cards = const [];
      for (int i = 0; i < 90; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 400));
        cards = _findVisibleVideoCards(screen);
        if (cards.length >= 2) break;
        if (i == 35) {
          debugPrint('SIM_DEMO: retrying Home feed via pull-to-refresh');
          await _smoothDrag(
            from: Offset(screen.width * 0.5, screen.height * 0.30),
            to: Offset(screen.width * 0.5, screen.height * 0.68),
            duration: const Duration(milliseconds: 420),
          );
        }
      }
      await Future<void>.delayed(const Duration(milliseconds: 1800));
      cards = _findVisibleVideoCards(screen);
      debugPrint('SIM_DEMO: found ${cards.length} visible Home cards');
      _emit('HOME_READY');
      await Future<void>.delayed(const Duration(milliseconds: 500));

      // 2. Smooth Home scroll (scroll down 250pt then back up 190pt — never
      //    overscroll past 0 so RefreshIndicator NEVER replaces the feed cards
      //    before we test returning straight into the exact empty card slot!)
      await _smoothDrag(
        from: Offset(screen.width * 0.5, screen.height * 0.68),
        to: Offset(screen.width * 0.5, screen.height * 0.38),
        duration: const Duration(milliseconds: 520),
      );
      await Future<void>.delayed(const Duration(milliseconds: 350));
      await _smoothDrag(
        from: Offset(screen.width * 0.5, screen.height * 0.42),
        to: Offset(screen.width * 0.5, screen.height * 0.64),
        duration: const Duration(milliseconds: 520),
      );
      await Future<void>.delayed(const Duration(milliseconds: 600));

      cards = _findVisibleVideoCards(screen);
      final leftCard = cards.isNotEmpty
          ? cards.first
          : Rect.fromLTWH(16, 160, screen.width * 0.44, 210);
      final rightCard = cards.length >= 2
          ? cards[1]
          : Rect.fromLTWH(screen.width * 0.52, 160, screen.width * 0.44, 210);

      // 3. Tap Left Card (falling back to adjacent card if first card wasn't
      //    a regular video) -> continuous card-to-page zoom morph out of empty slot
      bool openedFirst = await _tapCardAndWaitRoute(leftCard, 'left');
      if (!openedFirst && cards.length >= 3) {
        openedFirst = await _tapCardAndWaitRoute(cards[2], 'fallback-left');
      }
      await Future<void>.delayed(const Duration(milliseconds: 1800));
      await _ensureLivePlaybackForDemo();
      // Let live video play across multiple vivid color scenes so 60fps GPU
      // mirrored top reflection visibly tracks every live frame!
      await Future<void>.delayed(const Duration(milliseconds: 5200));
      _emit('VIDEO_READY');

      // 4. Tap video center to show in-player controls -> proves back & header
      //    buttons live cleanly INSIDE the video player and auto-hide cleanly,
      //    while the status bar above has ZERO buttons & pure live reflection.
      final videoCenter = Offset(screen.width * 0.5, 170);
      await _tap(videoCenter);
      await Future<void>.delayed(const Duration(milliseconds: 1600));
      _emit('CONTROLS_SHOWN');
      await _tap(videoCenter);
      await Future<void>.delayed(const Duration(milliseconds: 450));

      // 5. Switch to Comments tab & scroll smoothly
      final tabCtr = _findActiveVideoTabController();
      if (tabCtr != null && tabCtr.length > 1) {
        tabCtr.animateTo(1);
        await Future<void>.delayed(const Duration(milliseconds: 1500));
        await _smoothDrag(
          from: Offset(screen.width * 0.5, screen.height * 0.74),
          to: Offset(screen.width * 0.5, screen.height * 0.56),
          duration: const Duration(milliseconds: 420),
        );
        await Future<void>.delayed(const Duration(milliseconds: 400));
        _emit('COMMENTS_READY');
        await _smoothDrag(
          from: Offset(screen.width * 0.5, screen.height * 0.56),
          to: Offset(screen.width * 0.5, screen.height * 0.76),
          duration: const Duration(milliseconds: 420),
        );
        await Future<void>.delayed(const Duration(milliseconds: 300));
        tabCtr.animateTo(0);
        await Future<void>.delayed(const Duration(milliseconds: 500));
      }

      // 6. Slow 2D Left-Edge Swipe-Back -> morphs back into Left Card & lands
      //    cleanly inside the EMPTY left card slot on Home!
      if (LiquidGlassZoomOrigin.activeHiddenCardKey.value != null) {
        debugPrint('SIM_DEMO: interactive left-edge 2D drag dismiss');
        await _smoothDrag(
          from: const Offset(14, 380),
          to: Offset(screen.width * 0.54, 420),
          duration: const Duration(milliseconds: 680),
          holdBeforeRelease: const Duration(milliseconds: 480),
          onMidHold: () => _emit('MID_DRAG'),
        );
        await Future<void>.delayed(const Duration(milliseconds: 1600));
      }

      // 7. Tap Right Card -> right-column Card-to-Page morph -> live reflection
      //    -> tap controls -> center video pull-down 2D morph back into EMPTY right slot!
      await _tapCardAndWaitRoute(rightCard, 'right');
      await Future<void>.delayed(const Duration(milliseconds: 1800));
      await _ensureLivePlaybackForDemo();
      await Future<void>.delayed(const Duration(milliseconds: 3200));

      debugPrint('SIM_DEMO: interactive video pull-down 2D drag dismiss');
      await _smoothDrag(
        from: Offset(screen.width * 0.50, 175),
        to: Offset(screen.width * 0.54, 410),
        duration: const Duration(milliseconds: 680),
        holdBeforeRelease: const Duration(milliseconds: 480),
      );
      await Future<void>.delayed(const Duration(milliseconds: 1600));

      _emit('DONE');
    } catch (e, st) {
      debugPrint('SIM_DEMO_ERROR: $e\n$st');
      _emit('DONE');
    }
  }
}
