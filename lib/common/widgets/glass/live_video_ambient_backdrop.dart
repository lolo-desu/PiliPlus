import 'dart:async' show StreamSubscription;
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:PiliPlus/common/widgets/glass/native_ios_glass.dart';
import 'package:PiliPlus/plugin/pl_player/controller.dart';
import 'package:PiliPlus/utils/image_utils.dart';
import 'package:cached_network_image_ce/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit_video/media_kit_video.dart' show VideoController;

/// Forces alpha = 1.0 (255) on the GPU before Gaussian blur runs so iOS
/// Simulator software decoders (`bgr0` with alpha == 0) never premultiply to
/// solid black inside `ImageFiltered`.
const ColorFilter _kForceOpaqueAlpha = ColorFilter.matrix(<double>[
  1, 0, 0, 0, 0,
  0, 1, 0, 0, 0,
  0, 0, 1, 0, 0,
  0, 0, 0, 0, 255,
]);

/// Real-time 60/120fps MiniBili-style GPU mirrored video reflection for the
/// status bar area directly above the portrait 16:9 video player.
///
/// Architecture:
/// 1. Renders a vertically mirrored (`flipY: true`) copy of the live playing
///    `media_kit` GPU `Texture(textureId)` aligned bottom-to-top with the top
///    pixel row of the video player below, passed through `_kForceOpaqueAlpha`
///    and a GPU Gaussian blur (`sigma: 22`, `TileMode.mirror`).
/// 2. Before the first video frame decodes (and on frame 0 of card-to-page zoom),
///    seamlessly displays the same vertically mirrored + blurred RAM-cached
///    cover image (`initialCoverProvider`) and cross-fades cleanly once live
///    frames arrive.
/// 3. Adds a C2-continuous cosine status-bar readability veil (zero hard
///    boundary line, zero Mach banding, zero BackdropFilter/ShaderMask stripes).
class LiveVideoAmbientBackdrop extends StatefulWidget {
  const LiveVideoAmbientBackdrop({
    super.key,
    required this.plPlayerController,
    required this.coverUrl,
    this.initialCoverProvider,
    required this.isDark,
    required this.surfaceColor,
    required this.scrollRatio,
    required this.videoReady,
  });

  final PlPlayerController plPlayerController;
  final String coverUrl;
  final ImageProvider? initialCoverProvider;
  final bool isDark;
  final Color surfaceColor;
  final double scrollRatio;
  final bool videoReady;

  @override
  State<LiveVideoAmbientBackdrop> createState() =>
      _LiveVideoAmbientBackdropState();
}

class _LiveVideoAmbientBackdropState extends State<LiveVideoAmbientBackdrop> {
  VideoController? _boundVideoController;
  StreamSubscription<(int, int)>? _sizeSub;
  bool _hasVideoSize = false;
  bool _loggedLiveUpdate = false;

  @override
  void initState() {
    super.initState();
    _syncVideoController();
  }

  @override
  void didUpdateWidget(LiveVideoAmbientBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncVideoController();
  }

  @override
  void dispose() {
    _sizeSub?.cancel();
    super.dispose();
  }

  void _syncVideoController() {
    final vc = widget.plPlayerController.videoController;
    if (identical(vc, _boundVideoController)) {
      if (vc != null) {
        final w = vc.player.state.width;
        final h = vc.player.state.height;
        final has = w > 0 && h > 0;
        if (has != _hasVideoSize) {
          _hasVideoSize = has;
        }
      }
      return;
    }
    _sizeSub?.cancel();
    _sizeSub = null;
    _boundVideoController = vc;
    if (vc == null) {
      _hasVideoSize = false;
      return;
    }
    final state = vc.player.state;
    _hasVideoSize = state.width > 0 && state.height > 0;
    _sizeSub = vc.player.stream.size.listen((size) {
      final has = size.$1 > 0 && size.$2 > 0;
      if (has != _hasVideoSize && mounted) {
        setState(() {
          _hasVideoSize = has;
        });
      }
    });
  }

  ImageProvider? _coverProvider() {
    if (widget.initialCoverProvider != null) {
      return widget.initialCoverProvider;
    }
    if (widget.coverUrl.isNotEmpty) {
      return CachedNetworkImageProvider(
        ImageUtils.thumbnailUrl(widget.coverUrl, 1),
      );
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    _syncVideoController();
    if (widget.scrollRatio >= 0.99) {
      return ColoredBox(color: widget.surfaceColor);
    }

    final baseColor = widget.isDark
        ? const Color(0xFF0A0A0C)
        : const Color(0xFFF2F2F7);
    final isTransitioning = LiquidGlassRouteTransitionScope.isTransitioningOf(
      context,
    );

    final vc = _boundVideoController;
    final coverProvider = _coverProvider();

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite && constraints.maxWidth > 0
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final videoHeight = width * 9.0 / 16.0;

        Widget buildMirroredBlurred(Widget source) {
          // Place the full 16:9 video/cover frame aligned to the BOTTOM edge
          // of the status bar, flipped vertically (`flipY: true`). That way
          // pixel row 0 of the video touches the exact bottom of this bar and
          // rows 0..H mirror continuously upward into the status bar!
          return ImageFiltered(
            imageFilter: ui.ImageFilter.blur(
              sigmaX: 20,
              sigmaY: 20,
              tileMode: ui.TileMode.mirror,
            ),
            child: OverflowBox(
              alignment: Alignment.bottomCenter,
              minWidth: width,
              maxWidth: width,
              minHeight: videoHeight,
              maxHeight: videoHeight,
              child: Transform.flip(
                flipY: true,
                child: SizedBox(
                  width: width,
                  height: videoHeight,
                  child: source,
                ),
              ),
            ),
          );
        }

        // Always render the static mirrored cover glow from Frame 0 inside a
        // RepaintBoundary (baked once into swift_transitions' flight snapshot
        // so there is ZERO per-frame blur cost AND ZERO sudden top pop!).
        final Widget? coverReflection = coverProvider == null
            ? null
            : RepaintBoundary(
                child: buildMirroredBlurred(
                  Image(
                    image: coverProvider,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                    errorBuilder: (_, _, _) => ColoredBox(color: baseColor),
                  ),
                ),
              );

        Widget? liveReflection;
        if (vc != null && !isTransitioning) {
          liveReflection = ListenableBuilder(
            listenable: Listenable.merge([vc.id, vc.rect]),
            builder: (context, _) {
              final id = vc.id.value;
              final rect = vc.rect.value;
              final playerW = vc.player.state.width;
              final playerH = vc.player.state.height;
              final ready =
                  widget.videoReady &&
                  id != null &&
                  rect != null &&
                  rect.width > 1.0 &&
                  rect.height > 1.0 &&
                  (_hasVideoSize || (playerW > 0 && playerH > 0));
              if (!ready) {
                return const SizedBox.shrink();
              }
              if (!_loggedLiveUpdate &&
                  const bool.fromEnvironment('SIM_DEMO_SCRIPT')) {
                _loggedLiveUpdate = true;
                debugPrint('SIM_DEMO_EVENT:LIVE_AMBIENT_UPDATED');
              }
              return TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0.0, end: 1.0),
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOut,
                builder: (context, opacity, child) =>
                    Opacity(opacity: opacity, child: child),
                child: buildMirroredBlurred(
                  ColorFiltered(
                    colorFilter: _kForceOpaqueAlpha,
                    child: FittedBox(
                      fit: BoxFit.cover,
                      clipBehavior: Clip.hardEdge,
                      child: SizedBox(
                        width: rect.width,
                        height: rect.height,
                        child: Texture(
                          textureId: id,
                          filterQuality: FilterQuality.low,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        }

        return ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(color: baseColor),
              ?coverReflection,
              ?liveReflection,
              // Subtle C2-continuous cosine readability veil near the very top
              // status bar icons (zero hard line / zero Mach banding).
              CustomPaint(
                painter: _StatusBarCosineVeilPainter(
                  isDark: widget.isDark,
                  surfaceColor: widget.surfaceColor,
                ),
              ),
              if (widget.scrollRatio > 0)
                ColoredBox(
                  color: widget.surfaceColor.withValues(
                    alpha: widget.scrollRatio.clamp(0.0, 1.0),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _StatusBarCosineVeilPainter extends CustomPainter {
  const _StatusBarCosineVeilPainter({
    required this.isDark,
    required this.surfaceColor,
  });

  final bool isDark;
  final Color surfaceColor;

  static const _stops = <double>[
    0.0,
    0.125,
    0.25,
    0.375,
    0.50,
    0.625,
    0.75,
    0.875,
    1.0,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final veilColor = isDark ? Colors.black : surfaceColor;
    final peakAlpha = isDark ? 0.30 : 0.38;
    final floorAlpha = isDark ? 0.0 : 0.06;
    final colors = <Color>[
      for (final s in _stops)
        veilColor.withValues(
          alpha:
              floorAlpha +
              (peakAlpha - floorAlpha) *
                  math.pow(0.5 * (1.0 + math.cos(math.pi * s)), 1.5),
        ),
    ];
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, size.height),
          colors,
          _stops,
        ),
    );
  }

  @override
  bool shouldRepaint(_StatusBarCosineVeilPainter oldDelegate) =>
      oldDelegate.isDark != isDark || oldDelegate.surfaceColor != surfaceColor;
}

/// YouTube Ambient Mode-style real-time 60/120fps downward light spill directly
/// below the portrait 16:9 video player.
///
/// Mirrors the bottom edge of the live playing `media_kit` GPU `Texture` (or
/// instant RAM-cached cover before the first frame decodes) downward behind the
/// floating `详情 | 评论` Liquid Glass capsule and gently dissolves it into
/// [surfaceColor] with a 12-stop C2-continuous cosine curve (zero seam, zero
/// ShaderMask/BackdropFilter conflicts).
class LiveVideoAmbientSpill extends StatefulWidget {
  const LiveVideoAmbientSpill({
    super.key,
    required this.plPlayerController,
    required this.coverUrl,
    this.initialCoverProvider,
    required this.isDark,
    required this.surfaceColor,
    required this.scrollRatio,
    required this.videoReady,
  });

  final PlPlayerController plPlayerController;
  final String coverUrl;
  final ImageProvider? initialCoverProvider;
  final bool isDark;
  final Color surfaceColor;
  final double scrollRatio;
  final bool videoReady;

  @override
  State<LiveVideoAmbientSpill> createState() => _LiveVideoAmbientSpillState();
}

class _LiveVideoAmbientSpillState extends State<LiveVideoAmbientSpill> {
  VideoController? _boundVideoController;
  StreamSubscription<(int, int)>? _sizeSub;
  bool _hasVideoSize = false;

  @override
  void initState() {
    super.initState();
    _syncVideoController();
  }

  @override
  void didUpdateWidget(LiveVideoAmbientSpill oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncVideoController();
  }

  @override
  void dispose() {
    _sizeSub?.cancel();
    super.dispose();
  }

  void _syncVideoController() {
    final vc = widget.plPlayerController.videoController;
    if (identical(vc, _boundVideoController)) {
      if (vc != null) {
        final has = vc.player.state.width > 0 && vc.player.state.height > 0;
        if (has != _hasVideoSize) {
          _hasVideoSize = has;
        }
      }
      return;
    }
    _sizeSub?.cancel();
    _sizeSub = null;
    _boundVideoController = vc;
    if (vc == null) {
      _hasVideoSize = false;
      return;
    }
    final state = vc.player.state;
    _hasVideoSize = state.width > 0 && state.height > 0;
    _sizeSub = vc.player.stream.size.listen((size) {
      final has = size.$1 > 0 && size.$2 > 0;
      if (has != _hasVideoSize && mounted) {
        setState(() {
          _hasVideoSize = has;
        });
      }
    });
  }

  ImageProvider? _coverProvider() {
    if (widget.initialCoverProvider != null) {
      return widget.initialCoverProvider;
    }
    if (widget.coverUrl.isNotEmpty) {
      return CachedNetworkImageProvider(
        ImageUtils.thumbnailUrl(widget.coverUrl, 1),
      );
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    _syncVideoController();
    final fadeOut = widget.scrollRatio.clamp(0.0, 1.0);
    if (fadeOut >= 0.99) {
      return const SizedBox.shrink();
    }

    final isTransitioning = LiquidGlassRouteTransitionScope.isTransitioningOf(
      context,
    );
    final vc = _boundVideoController;
    final coverProvider = _coverProvider();

    return RepaintBoundary(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width =
              constraints.maxWidth.isFinite && constraints.maxWidth > 0
              ? constraints.maxWidth
              : MediaQuery.sizeOf(context).width;
          final videoHeight = width * 9.0 / 16.0;

          Widget buildDownwardGlow(Widget source) {
            // Flip vertically and align to TOP edge: the video's bottom pixel
            // row maps directly to y = 0 right beneath the player and radiates
            // downward as a soft YouTube Ambient Mode halo!
            return ImageFiltered(
              imageFilter: ui.ImageFilter.blur(
                sigmaX: 34,
                sigmaY: 34,
                tileMode: ui.TileMode.mirror,
              ),
              child: OverflowBox(
                alignment: Alignment.topCenter,
                minWidth: width,
                maxWidth: width,
                minHeight: videoHeight,
                maxHeight: videoHeight,
                child: Transform.flip(
                  flipY: true,
                  child: SizedBox(
                    width: width,
                    height: videoHeight,
                    child: source,
                  ),
                ),
              ),
            );
          }

          // Render static cover ambient spill on Frame 0 so swift_transitions'
          // flight snapshot captures it once with ZERO bottom pop on settle.
          final Widget? coverGlow = coverProvider == null
              ? null
              : RepaintBoundary(
                  child: buildDownwardGlow(
                    Image(
                      image: coverProvider,
                      fit: BoxFit.cover,
                      gaplessPlayback: true,
                      errorBuilder: (_, _, _) =>
                          ColoredBox(color: widget.surfaceColor),
                    ),
                  ),
                );

          Widget? liveGlow;
          if (vc != null && !isTransitioning) {
            liveGlow = ListenableBuilder(
              listenable: Listenable.merge([vc.id, vc.rect]),
              builder: (context, _) {
                final id = vc.id.value;
                final rect = vc.rect.value;
                final playerW = vc.player.state.width;
                final playerH = vc.player.state.height;
                final ready =
                    widget.videoReady &&
                    id != null &&
                    rect != null &&
                    rect.width > 1.0 &&
                    rect.height > 1.0 &&
                    (_hasVideoSize || (playerW > 0 && playerH > 0));
                if (!ready) {
                  return const SizedBox.shrink();
                }
                return TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0.0, end: 1.0),
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOut,
                  builder: (context, opacity, child) =>
                      Opacity(opacity: opacity, child: child),
                  child: buildDownwardGlow(
                    ColorFiltered(
                      colorFilter: _kForceOpaqueAlpha,
                      child: FittedBox(
                        fit: BoxFit.cover,
                        clipBehavior: Clip.hardEdge,
                        child: SizedBox(
                          width: rect.width,
                          height: rect.height,
                          child: Texture(
                            textureId: id,
                            filterQuality: FilterQuality.low,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          }

          return ClipRect(
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(color: widget.surfaceColor),
                ?coverGlow,
                ?liveGlow,
                // C2-continuous 12-stop cosine dissolve directly into
                // surfaceColor — zero visible seam, luminous YouTube Ambient
                // glow right behind the floating segmented pill!
                CustomPaint(
                  painter: _DownwardAmbientDissolvePainter(
                    isDark: widget.isDark,
                    surfaceColor: widget.surfaceColor,
                    scrollFade: fadeOut,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _DownwardAmbientDissolvePainter extends CustomPainter {
  const _DownwardAmbientDissolvePainter({
    required this.isDark,
    required this.surfaceColor,
    required this.scrollFade,
  });

  final bool isDark;
  final Color surfaceColor;
  final double scrollFade;

  static const _stops = <double>[
    0.0,
    0.08,
    0.16,
    0.25,
    0.34,
    0.44,
    0.54,
    0.64,
    0.74,
    0.84,
    0.90,
    1.0,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    // Glow strength at y=0 (directly under video): 0.56 in Dark, 0.42 in Light,
    // reaching exact 0.0 (100% opaque surfaceColor) by s = 0.88 and holding
    // solid surfaceColor across the bottom 12% buffer so Retina subpixel
    // clipping NEVER exposes a 1px horizontal white seam!
    final peakGlow = (isDark ? 0.56 : 0.42) * (1.0 - scrollFade);
    final colors = <Color>[
      for (final s in _stops)
        () {
          final norm = (s / 0.88).clamp(0.0, 1.0);
          final glow = norm >= 1.0
              ? 0.0
              : peakGlow *
                    math.pow(0.5 * (1.0 + math.cos(math.pi * norm)), 1.75);
          return surfaceColor.withValues(alpha: (1.0 - glow).clamp(0.0, 1.0));
        }(),
    ];
    canvas
      ..drawRect(
        rect,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset.zero,
            Offset(0, size.height),
            colors,
            _stops,
          ),
      )
      // Extra 3px solid bottom cap guarantees zero subpixel bleed at the bottom
      // edge of the ClipRect on 3x Retina Metal displays.
      ..drawRect(
        Rect.fromLTWH(0, size.height - 3.0, size.width, 4.0),
        Paint()..color = surfaceColor,
      );
  }

  @override
  bool shouldRepaint(_DownwardAmbientDissolvePainter oldDelegate) =>
      oldDelegate.isDark != isDark ||
      oldDelegate.surfaceColor != surfaceColor ||
      oldDelegate.scrollFade != scrollFade;
}
