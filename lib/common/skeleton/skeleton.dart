import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

class Skeleton extends StatefulWidget {
  final Widget child;

  const Skeleton({super.key, required this.child});

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late List<Color> _sheenColors;
  final matrix = Matrix4.identity();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController.unbounded(vsync: this)
      ..repeat(min: -0.6, max: 1.6, period: const Duration(milliseconds: 1350))
      ..addListener(_setState);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _setState() {
    setState(() {});
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final edgeColor = Colors.white.withValues(alpha: isDark ? 0.04 : 0.22);
    final peakColor = Colors.white.withValues(alpha: isDark ? 0.14 : 0.62);
    _sheenColors = [
      Colors.transparent,
      edgeColor,
      peakColor,
      edgeColor,
      Colors.transparent,
    ];
  }

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.srcATop,
      shaderCallback: (Rect bounds) {
        final width = bounds.width;
        final height = bounds.height;
        matrix[12] = width * _controller.value;
        return ui.Gradient.linear(
          Offset(0, 0.22 * height),
          Offset(width, 0.78 * height),
          _sheenColors,
          const [0.05, 0.28, 0.50, 0.72, 0.95],
          TileMode.clamp,
          matrix.storage,
        );
      },
      child: widget.child,
    );
  }
}
