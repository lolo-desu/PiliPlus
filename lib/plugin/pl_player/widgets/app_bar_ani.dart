import 'package:PiliPlus/common/widgets/glass/glass.dart';
import 'package:PiliPlus/common/widgets/view_safe_area.dart';
import 'package:material_ui/material_ui.dart';

class AppBarAni extends StatefulWidget {
  const AppBarAni({
    super.key,
    required this.child,
    required this.controller,
    required this.isTop,
    required this.isFullScreen,
    required this.removeSafeArea,
  });

  final Widget child;
  final AnimationController controller;
  final bool isTop;
  final bool isFullScreen;
  final bool removeSafeArea;

  @override
  State<AppBarAni> createState() => _AppBarAniState();
}

class _AppBarAniState extends State<AppBarAni> {
  static final _topPos = Tween<Offset>(
    begin: const Offset(0.0, -1.0),
    end: Offset.zero,
  );

  static final _bottomPos = Tween<Offset>(
    begin: const Offset(0, 1.2),
    end: Offset.zero,
  );

  late bool _isDismissed;

  @override
  void initState() {
    super.initState();
    _isDismissed = widget.controller.isDismissed;
    widget.controller.addStatusListener(_onStatusChanged);
  }

  @override
  void didUpdateWidget(AppBarAni oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeStatusListener(_onStatusChanged);
      _isDismissed = widget.controller.isDismissed;
      widget.controller.addStatusListener(_onStatusChanged);
    }
  }

  void _onStatusChanged(AnimationStatus status) {
    final dismissed = status == AnimationStatus.dismissed;
    if (dismissed != _isDismissed && mounted) {
      setState(() => _isDismissed = dismissed);
    }
  }

  @override
  void dispose() {
    widget.controller.removeStatusListener(_onStatusChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Keep child mounted (preserving GlobalKey<TimeBatteryMixin> state) while
    // skipping paint & BackdropFilter GPU readbacks whenever controls are dismissed.
    return Offstage(
      offstage: _isDismissed,
      child: SlideTransition(
        position: widget.controller.drive(widget.isTop ? _topPos : _bottomPos),
        child: MediaDimmingScrim(
          isTop: widget.isTop,
          maxAlpha: 0.46,
          child: widget.removeSafeArea
              ? widget.child
              : ViewSafeArea(
                  left: widget.isFullScreen,
                  right: widget.isFullScreen,
                  child: widget.child,
                ),
        ),
      ),
    );
  }
}
