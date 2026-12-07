import 'dart:async' show Timer;
import 'dart:math' as math;
import 'dart:typed_data' show ByteData, Uint8List;
import 'dart:ui' as ui;

import 'package:PiliPlus/plugin/pl_player/controller.dart';
import 'package:PiliPlus/utils/image_utils.dart';
import 'package:cached_network_image_ce/cached_network_image.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/scheduler.dart' show Ticker;
import 'package:material_ui/material_ui.dart';

/// Real-time MiniBili-style ambient video light reflection for the iOS portrait
/// video top navigation bar & status bar.
///
/// Architecture (zero `ImageFiltered`, zero duplicate `Texture(textureId)`,
/// zero Impeller `bgr0` zero-alpha black blocks):
/// 1. Frame 0: Extracts an 8×2 spatial color grid from the already-cached video
///    cover thumbnail (`quality: 1` matching `VideoCardV` cache key) so the top
///    bar glows seamlessly from the first millisecond of the zoom transition.
/// 2. Live playback (~11 Hz): Samples a tiny `24×14` GPU snapshot from
///    `PlPlayerController.activeVideoRepaintKey` (`RenderRepaintBoundary.toImage`),
///    skipping dark letterbox rows and forcing opaque alpha. If a platform
///    decoder/simulator yields empty/black readbacks while playing, automatically
///    falls back to `media_kit`'s `player.screenshot(format: 'image/jpeg')`
///    decoded at 24px width so real-time reflection always tracks live frames.
/// 3. Display refresh (60/120fps): Exponentially interpolates all 16 spatial
///    color zones via a demand-driven [Ticker] and paints a progressive upward
///    light bloom radiating from the top edge of the video into the status bar.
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

class _LiveVideoAmbientBackdropState extends State<LiveVideoAmbientBackdrop>
    with SingleTickerProviderStateMixin {
  static const int _cols = 10;

  late List<Color> _currEdge;
  late List<Color> _currUpper;
  late List<Color> _targetEdge;
  late List<Color> _targetUpper;

  Ticker? _ticker;
  Duration _lastTick = Duration.zero;
  Timer? _sampleTimer;
  bool _sampling = false;
  bool _hasLiveFrame = false;
  bool _loggedLiveUpdate = false;
  int _consecutiveEmptyToImage = 0;
  DateTime _lastScreenshotAt = DateTime.fromMillisecondsSinceEpoch(0);

  ImageStream? _coverStream;
  ImageStreamListener? _coverListener;
  String _loadedCoverUrl = '';

  Color get _defaultBase =>
      widget.isDark ? const Color(0xFF16161A) : const Color(0xFFEAECEF);

  @override
  void initState() {
    super.initState();
    final base = _defaultBase;
    _currEdge = List<Color>.filled(_cols, base);
    _currUpper = List<Color>.filled(_cols, base);
    _targetEdge = List<Color>.filled(_cols, base);
    _targetUpper = List<Color>.filled(_cols, base);
    _ticker = createTicker(_onTick);
    _resolveCoverColors(widget.coverUrl);
    _syncSamplingTimer();
  }

  @override
  void didUpdateWidget(LiveVideoAmbientBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.coverUrl != widget.coverUrl) {
      _hasLiveFrame = false;
      _consecutiveEmptyToImage = 0;
      _resolveCoverColors(widget.coverUrl);
    }
    if (oldWidget.isDark != widget.isDark && !_hasLiveFrame) {
      _resolveCoverColors(widget.coverUrl, force: true);
    }
    _syncSamplingTimer();
  }

  @override
  void dispose() {
    _sampleTimer?.cancel();
    _ticker?.dispose();
    _detachCoverStream();
    super.dispose();
  }

  void _detachCoverStream() {
    if (_coverStream != null && _coverListener != null) {
      _coverStream!.removeListener(_coverListener!);
    }
    _coverStream = null;
    _coverListener = null;
  }

  void _resolveCoverColors(String rawUrl, {bool force = false}) {
    final provider =
        widget.initialCoverProvider ??
        (rawUrl.isNotEmpty
            ? CachedNetworkImageProvider(ImageUtils.thumbnailUrl(rawUrl, 1))
            : null);
    if (provider == null) return;
    final key = rawUrl.isNotEmpty
        ? ImageUtils.thumbnailUrl(rawUrl, 1)
        : provider.hashCode.toString();
    if (!force && key == _loadedCoverUrl) return;
    _loadedCoverUrl = key;
    _detachCoverStream();

    final stream = provider.resolve(ImageConfiguration.empty);
    final listener = ImageStreamListener(
      (ImageInfo info, bool synchronousCall) {
        if (!mounted || _hasLiveFrame) return;
        _extractColorsFromImage(info.image, isLive: false);
      },
      onError: (_, _) {},
    );
    _coverStream = stream;
    _coverListener = listener;
    stream.addListener(listener);
  }

  void _syncSamplingTimer() {
    final shouldSample = widget.videoReady && widget.scrollRatio < 0.95;
    if (shouldSample && _sampleTimer == null) {
      _sampleTimer = Timer.periodic(
        const Duration(milliseconds: 90),
        (_) => _sampleLiveVideo(),
      );
      _sampleLiveVideo();
    } else if (!shouldSample && _sampleTimer != null) {
      _sampleTimer?.cancel();
      _sampleTimer = null;
    }
  }

  Future<void> _sampleLiveVideo() async {
    if (!mounted || _sampling || widget.scrollRatio >= 0.95) return;
    final ctr = widget.plPlayerController;
    final player = ctr.videoPlayerController;
    if (player == null) return;
    final isPlaying = ctr.playerStatus.isPlaying || player.state.playing;
    if (!isPlaying && _hasLiveFrame) return;

    _sampling = true;
    try {
      bool captured = false;

      // Tier 1: Fast GPU readback of the tiny 24px-wide RepaintBoundary
      if (_consecutiveEmptyToImage < 4) {
        final key = ctr.activeVideoRepaintKey;
        final ro = key?.currentContext?.findRenderObject();
        if (ro is RenderRepaintBoundary &&
            ro.hasSize &&
            ro.size.width > 16 &&
            ro.size.height > 16 &&
            !ro.debugNeedsPaint) {
          final ratio = (24.0 / ro.size.width).clamp(0.02, 0.12);
          ui.Image? img;
          try {
            img = await ro.toImage(pixelRatio: ratio);
            captured = await _extractColorsFromImage(img, isLive: true);
          } catch (_) {
            captured = false;
          } finally {
            img?.dispose();
          }
          if (captured) {
            _consecutiveEmptyToImage = 0;
          } else if (isPlaying && player.state.width > 0) {
            _consecutiveEmptyToImage++;
          }
        }
      }

      // Tier 2: Direct libmpv ui.Image fallback if RepaintBoundary readback
      // returned empty/black on this GPU/Simulator while actively playing.
      if (!captured &&
          isPlaying &&
          player.state.width > 0 &&
          _consecutiveEmptyToImage >= 3) {
        final now = DateTime.now();
        if (now.difference(_lastScreenshotAt).inMilliseconds >= 300) {
          _lastScreenshotAt = now;
          ui.Image? img;
          try {
            img = await player.screenshot();
            if (img != null && mounted) {
              await _extractColorsFromImage(img, isLive: true);
            }
          } catch (_) {
          } finally {
            img?.dispose();
          }
        }
      }
    } finally {
      _sampling = false;
    }
  }

  Future<bool> _extractColorsFromImage(
    ui.Image image, {
    required bool isLive,
  }) async {
    final w = image.width;
    final h = image.height;
    if (w <= 0 || h <= 0) return false;

    final ByteData? data = await image.toByteData(
      format: ui.ImageByteFormat.rawRgba,
    );
    if (data == null || !mounted) return false;
    final bytes = data.buffer.asUint8List();

    // Scan from top downward to skip black cinema letterbox bars (up to 40% height)
    final maxScanRow = math.max(1, (h * 0.40).floor());
    int firstActiveRow = 0;
    double maxFrameLuma = 0;

    for (int y = 0; y < maxScanRow; y++) {
      double rowLuma = 0;
      for (int x = 0; x < w; x++) {
        final idx = (y * w + x) * 4;
        final luma =
            0.299 * bytes[idx] +
            0.587 * bytes[idx + 1] +
            0.114 * bytes[idx + 2];
        rowLuma += luma;
        if (luma > maxFrameLuma) maxFrameLuma = luma;
      }
      final avgRowLuma = rowLuma / w;
      if (avgRowLuma > 10.0) {
        firstActiveRow = y;
        break;
      }
    }

    // If top 40% was completely dark, check middle row before giving up
    if (maxFrameLuma < 8.0) {
      final midY = h ~/ 2;
      for (int x = 0; x < w; x++) {
        final idx = (midY * w + x) * 4;
        final luma =
            0.299 * bytes[idx] +
            0.587 * bytes[idx + 1] +
            0.114 * bytes[idx + 2];
        if (luma > maxFrameLuma) maxFrameLuma = luma;
      }
      if (maxFrameLuma < 8.0) {
        return false; // Solid black / uninitialized frame — keep current glow
      }
    }

    // Sample two horizontal bands from the top of the active video frame:
    // - edge band: top ~14% (brightest reflection right above video top border)
    // - upper band: next ~22% (softer color bloom rising toward status bar)
    final int activeH = math.max<int>(2, h - firstActiveRow);
    final int edgeStart = firstActiveRow;
    final int edgeEnd = math.min<int>(
      h,
      firstActiveRow + math.max<int>(1, (activeH * 0.16).ceil()),
    );
    final int upperStart = math.min<int>(h - 1, edgeEnd);
    final int upperEnd = math.min<int>(
      h,
      firstActiveRow + math.max<int>(2, (activeH * 0.38).ceil()),
    );

    final nextEdge = List<Color>.filled(_cols, _defaultBase);
    final nextUpper = List<Color>.filled(_cols, _defaultBase);

    for (int c = 0; c < _cols; c++) {
      final int x0 = (c * w / _cols).floor().clamp(0, w - 1).toInt();
      final int x1 = math.max<int>(
        x0 + 1,
        ((c + 1) * w / _cols).ceil().clamp(1, w).toInt(),
      );
      nextEdge[c] = _sampleBand(bytes, w, x0, x1, edgeStart, edgeEnd);
      nextUpper[c] = _sampleBand(bytes, w, x0, x1, upperStart, upperEnd);
    }

    if (isLive) {
      _hasLiveFrame = true;
      if (!_loggedLiveUpdate && const bool.fromEnvironment('SIM_DEMO_SCRIPT')) {
        _loggedLiveUpdate = true;
        debugPrint('SIM_DEMO_EVENT:LIVE_AMBIENT_UPDATED');
      }
    }
    _targetEdge = nextEdge;
    _targetUpper = nextUpper;

    // On initial cover load (before any animation), snap immediately so frame 0
    // of the card-to-page zoom transition already matches the card cover!
    if (!isLive && !_hasLiveFrame && _currEdge.first == _defaultBase) {
      _currEdge = List<Color>.of(nextEdge);
      _currUpper = List<Color>.of(nextUpper);
      if (mounted) setState(() {});
    } else {
      _ensureTickerRunning();
    }
    return true;
  }

  Color _sampleBand(
    Uint8List bytes,
    int width,
    int x0,
    int x1,
    int y0,
    int y1,
  ) {
    double r = 0, g = 0, b = 0;
    int count = 0;
    for (int y = y0; y < y1; y++) {
      for (int x = x0; x < x1; x++) {
        final idx = (y * width + x) * 4;
        r += bytes[idx];
        g += bytes[idx + 1];
        b += bytes[idx + 2];
        count++;
      }
    }
    if (count == 0) return _defaultBase;
    final raw = Color.fromARGB(
      255,
      (r / count).round().clamp(0, 255),
      (g / count).round().clamp(0, 255),
      (b / count).round().clamp(0, 255),
    );
    return _calibrateAmbientColor(raw);
  }

  /// Gently boosts vibrancy and suppresses muddy gray casts in light/dark mode
  /// to match MiniBili's luminous ambient reflection optics.
  Color _calibrateAmbientColor(Color raw) {
    final hsl = HSLColor.fromColor(raw);
    if (widget.isDark) {
      final sat = (hsl.saturation * 1.18).clamp(0.0, 0.85);
      final light = (hsl.lightness * 0.92 + 0.04).clamp(0.05, 0.72);
      return hsl.withSaturation(sat).withLightness(light).toColor();
    } else {
      // In light mode, prevent dark video scenes from casting dirty dark-gray
      // blobs behind black status bar icons.
      final sat = (hsl.saturation * 1.15).clamp(0.0, 0.70);
      final light = (0.58 + hsl.lightness * 0.36).clamp(0.56, 0.94);
      return hsl.withSaturation(sat).withLightness(light).toColor();
    }
  }

  void _ensureTickerRunning() {
    if (_ticker != null && !_ticker!.isActive) {
      _lastTick = Duration.zero;
      _ticker!.start();
    }
  }

  void _onTick(Duration elapsed) {
    if (!mounted) {
      _ticker?.stop();
      return;
    }
    final dt = _lastTick == Duration.zero
        ? 0.016
        : ((elapsed - _lastTick).inMicroseconds / 1e6).clamp(0.001, 0.05);
    _lastTick = elapsed;

    final factor = (1.0 - math.exp(-dt * 9.5)).clamp(0.05, 0.65);
    double maxDiff = 0;

    for (int i = 0; i < _cols; i++) {
      _currEdge[i] = Color.lerp(_currEdge[i], _targetEdge[i], factor)!;
      _currUpper[i] = Color.lerp(_currUpper[i], _targetUpper[i], factor)!;
      maxDiff = math.max(maxDiff, _colorDiff(_currEdge[i], _targetEdge[i]));
      maxDiff = math.max(maxDiff, _colorDiff(_currUpper[i], _targetUpper[i]));
    }

    setState(() {});
    if (maxDiff < 0.004) {
      _currEdge = List<Color>.of(_targetEdge);
      _currUpper = List<Color>.of(_targetUpper);
      _ticker?.stop();
    }
  }

  static double _colorDiff(Color a, Color b) {
    return (a.r - b.r).abs() + (a.g - b.g).abs() + (a.b - b.b).abs();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.scrollRatio >= 0.99) {
      return ColoredBox(color: widget.surfaceColor);
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: CustomPaint(
            painter: _LiveAmbientReflectionPainter(
              edgeColors: _currEdge,
              upperColors: _currUpper,
              isDark: widget.isDark,
            ),
          ),
        ),
        if (widget.scrollRatio > 0)
          ColoredBox(
            color: widget.surfaceColor.withValues(alpha: widget.scrollRatio),
          ),
      ],
    );
  }
}

class _LiveAmbientReflectionPainter extends CustomPainter {
  const _LiveAmbientReflectionPainter({
    required this.edgeColors,
    required this.upperColors,
    required this.isDark,
  });

  final List<Color> edgeColors;
  final List<Color> upperColors;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;

    // 1. Clean opaque canvas base (never black blocks, never transparent gaps)
    canvas.drawRect(
      rect,
      Paint()
        ..color = isDark ? const Color(0xFF0A0A0C) : const Color(0xFFF2F2F7),
    );

    final cols = edgeColors.length;
    if (cols == 0) return;

    // 2. Horizontal color reflection band matching left-to-right video top edge
    final stops = List<double>.generate(
      cols,
      (i) => cols == 1 ? 0.5 : i / (cols - 1),
    );

    // Upper wide bloom (softer colors reaching behind the Dynamic Island)
    final upperColorsSoft = [
      for (final c in upperColors)
        c.withValues(alpha: isDark ? 0.55 : 0.42),
    ];
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, size.height * 0.45),
          Offset(size.width, size.height * 0.45),
          upperColorsSoft,
          stops,
        ),
    );

    // 3. Soft overlapping radial blooms radiating UPWARD from the exact top edge
    // of the 16:9 video frame (y = size.height)
    final colWidth = size.width / cols;
    final bloomRadius = math.max(size.height * 0.98, colWidth * 2.2);
    for (int i = 0; i < cols; i++) {
      final cx = (i + 0.5) * colWidth;
      final center = Offset(cx, size.height * 1.02);
      final c = edgeColors[i];
      canvas.drawRect(
        rect,
        Paint()
          ..shader = ui.Gradient.radial(
            center,
            bloomRadius,
            [
              c.withValues(alpha: isDark ? 0.78 : 0.64),
              c.withValues(alpha: isDark ? 0.36 : 0.28),
              c.withValues(alpha: 0.0),
            ],
            const [0.0, 0.50, 1.0],
          ),
      );
    }

    // 4. Full-height C2-continuous reflection strip (no sub-rect cutoff or
    //    piecewise kink at 0.52 — smooth power/cosine curve across 0.0..1.0 so
    //    reflection blooms seamlessly upward with ZERO visible boundary line).
    final maxEdgeA = isDark ? 225 : 190;
    const edgeStops = <double>[
      0.0,
      0.15,
      0.30,
      0.45,
      0.60,
      0.74,
      0.86,
      0.94,
      1.0,
    ];
    final edgeAlphaColors = <Color>[
      for (final s in edgeStops)
        Color.fromARGB(
          (maxEdgeA * math.pow(s, 2.3)).round().clamp(0, 255),
          255,
          255,
          255,
        ),
    ];

    // 5. Smooth cosine-eased readability veil under the status bar & Dynamic
    //    Island (zero derivative at both ends -> zero Mach banding / seam).
    final baseVeil = isDark ? Colors.black : const Color(0xFFF2F2F7);
    final peakVeilAlpha = isDark ? 0.44 : 0.36;
    const veilStops = <double>[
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
    final veilColors = <Color>[
      for (final s in veilStops)
        baseVeil.withValues(
          alpha:
              peakVeilAlpha *
              math.pow(0.5 * (1.0 + math.cos(math.pi * s)), 1.6),
        ),
    ];

    canvas
      ..saveLayer(rect, Paint())
      ..drawRect(
        rect,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(0, size.height),
            Offset(size.width, size.height),
            edgeColors,
            stops,
          ),
      )
      ..drawRect(
        rect,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = ui.Gradient.linear(
            Offset.zero,
            Offset(0, size.height),
            edgeAlphaColors,
            edgeStops,
          ),
      )
      ..restore()
      ..drawRect(
        rect,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset.zero,
            Offset(0, size.height),
            veilColors,
            veilStops,
          ),
      );
  }

  @override
  bool shouldRepaint(_LiveAmbientReflectionPainter oldDelegate) {
    if (oldDelegate.isDark != isDark) return true;
    for (int i = 0; i < edgeColors.length; i++) {
      if (oldDelegate.edgeColors[i] != edgeColors[i] ||
          oldDelegate.upperColors[i] != upperColors[i]) {
        return true;
      }
    }
    return false;
  }
}
