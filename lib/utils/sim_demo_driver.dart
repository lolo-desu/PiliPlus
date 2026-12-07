import 'dart:async' show Completer;

import 'package:PiliPlus/common/widgets/glass/native_ios_glass.dart';
import 'package:PiliPlus/common/widgets/video_card/video_card_v.dart';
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

/// Deterministic in-app interactive demo driver for iOS 26 Simulator MP4
/// video verification (`--dart-define=SIM_DEMO_SCRIPT=true`).
///
/// Exercises real user flows at 60fps (real Home feed video cards, matched-Rect
/// card-to-page zoom morph, live video playback with real-time ambient top-bar
/// reflection, clean portrait player controls, comments tab, interactive 2D
/// left-edge drag-to-dismiss, and center pull-down 2D dismiss).
abstract final class SimDemoDriver {
  static bool _started = false;
  static int _nextPointer = 9000;

  static void startIfEnabled() {
    if (!const bool.fromEnvironment('SIM_DEMO_SCRIPT') || _started) return;
    _started = true;
    // Enable autoplay so real feed videos immediately play & exercise live
    // real-time ambient top-bar reflection during Simulator video recording.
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
    int steps = 34,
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

    Offset prev = from;
    for (int i = 1; i <= steps; i++) {
      await _waitFrame();
      final t = Curves.easeInOutCubic.transform(i / steps);
      final next = Offset.lerp(from, to, t)!;
      final delta = next - prev;
      prev = next;
      ts = Duration(milliseconds: DateTime.now().millisecondsSinceEpoch);
      gb.handlePointerEvent(
        PointerMoveEvent(
          timeStamp: ts,
          kind: PointerDeviceKind.touch,
          pointer: pointer,
          position: next,
          delta: delta,
        ),
      );
    }

    if (onMidHold != null) {
      await Future<void>.delayed(const Duration(milliseconds: 140));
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

      // 1. Wait for Home feed cards to mount & thumbnails to decode
      List<Rect> cards = const [];
      for (int i = 0; i < 60; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 400));
        cards = _findVisibleVideoCards(screen);
        if (cards.length >= 2) break;
      }
      await Future<void>.delayed(const Duration(milliseconds: 2200));
      cards = _findVisibleVideoCards(screen);
      debugPrint('SIM_DEMO: found ${cards.length} visible Home cards');
      _emit('HOME_READY');
      await Future<void>.delayed(const Duration(milliseconds: 700));

      // 2. Smooth Home scroll to demonstrate Dynamic Island blur fade & bottom
      //    native iOS 26 Liquid Glass UITabBar refraction
      await _smoothDrag(
        from: Offset(screen.width * 0.5, screen.height * 0.68),
        to: Offset(screen.width * 0.5, screen.height * 0.30),
        steps: 30,
      );
      await Future<void>.delayed(const Duration(milliseconds: 450));
      await _smoothDrag(
        from: Offset(screen.width * 0.5, screen.height * 0.34),
        to: Offset(screen.width * 0.5, screen.height * 0.72),
        steps: 30,
      );
      await Future<void>.delayed(const Duration(milliseconds: 600));

      // Refresh card rects after scrolling back to top
      cards = _findVisibleVideoCards(screen);
      final leftCard = cards.isNotEmpty
          ? cards.first
          : Rect.fromLTWH(16, 160, screen.width * 0.44, 210);
      final rightCard = cards.length >= 2
          ? cards[1]
          : Rect.fromLTWH(screen.width * 0.52, 160, screen.width * 0.44, 210);

      // 3. Tap Left Card -> continuous matched-Rect card-to-page zoom morph
      debugPrint('SIM_DEMO: tapping left card at ${leftCard.center}');
      await _tap(leftCard.center);
      await Future<void>.delayed(const Duration(milliseconds: 5000));
      _emit('VIDEO_READY');
      await Future<void>.delayed(const Duration(milliseconds: 600));

      // 4. Tap video center to show player controls -> proves ZERO back/header
      //    buttons appear inside the portrait video player
      final videoCenter = Offset(screen.width * 0.5, 210);
      await _tap(videoCenter);
      await Future<void>.delayed(const Duration(milliseconds: 900));
      _emit('CONTROLS_SHOWN');
      await Future<void>.delayed(const Duration(milliseconds: 800));
      await _tap(videoCenter);
      await Future<void>.delayed(const Duration(milliseconds: 500));

      // 5. Switch to Comments tab & smooth scroll
      final tabCtr = _findActiveVideoTabController();
      if (tabCtr != null && tabCtr.length > 1) {
        tabCtr.animateTo(1);
        await Future<void>.delayed(const Duration(milliseconds: 2200));
        await _smoothDrag(
          from: Offset(screen.width * 0.5, screen.height * 0.72),
          to: Offset(screen.width * 0.5, screen.height * 0.44),
          steps: 26,
        );
        await Future<void>.delayed(const Duration(milliseconds: 500));
        _emit('COMMENTS_READY');
        await Future<void>.delayed(const Duration(milliseconds: 500));
        tabCtr.animateTo(0);
        await Future<void>.delayed(const Duration(milliseconds: 700));
      }

      // 6. Interactive 2D Left-Edge Swipe-Back (slow drag + mid-drag hold +
      //    release so it flies continuously straight back into leftCard)
      debugPrint('SIM_DEMO: interactive left-edge 2D drag dismiss');
      await _smoothDrag(
        from: Offset(16, screen.height * 0.52),
        to: Offset(screen.width * 0.52, screen.height * 0.58),
        steps: 38,
        holdBeforeRelease: const Duration(milliseconds: 450),
        onMidHold: () => _emit('MID_DRAG'),
      );
      await Future<void>.delayed(const Duration(milliseconds: 1200));

      // 7. Tap Right Card -> verify right-column zoom & pull-down 2D dismiss
      debugPrint('SIM_DEMO: tapping right card at ${rightCard.center}');
      await _tap(rightCard.center);
      await Future<void>.delayed(const Duration(milliseconds: 3800));

      debugPrint('SIM_DEMO: interactive video pull-down 2D drag dismiss');
      await _smoothDrag(
        from: Offset(screen.width * 0.50, 200),
        to: Offset(screen.width * 0.55, 430),
        steps: 34,
        holdBeforeRelease: const Duration(milliseconds: 350),
      );
      await Future<void>.delayed(const Duration(milliseconds: 1100));

      _emit('DONE');
    } catch (e, st) {
      debugPrint('SIM_DEMO_ERROR: $e\n$st');
      _emit('DONE');
    }
  }
}
