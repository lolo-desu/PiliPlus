import 'dart:io' show Platform;

import 'package:PiliPlus/common/widgets/glass/liquid_glass_theme.dart';
import 'package:flutter/foundation.dart'
    show Factory, ValueListenable, kIsWeb, listEquals;
import 'package:flutter/gestures.dart'
    show EagerGestureRecognizer, OneSequenceGestureRecognizer;
import 'package:flutter/rendering.dart' show PlatformViewHitTestBehavior;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Broadcasts whether an enclosing zoom route transition or interactive 2D
/// dismiss gesture is currently animating (`ClipRRect` / `Transform.scale`).
///
/// While `true`, native iOS `UiKitView` glass surfaces temporarily swap to
/// visually matched pure-Flutter translucent chrome so CoreAnimation / Impeller
/// never applies offscreen `CALayer` clip/opacity/scale mutators over live
/// `UIVisualEffectView(effect: UIGlassEffect)` backing stores (which causes
/// solid black rectangular blocks on iOS 26).
class LiquidGlassRouteTransitionScope
    extends InheritedNotifier<ValueListenable<bool>> {
  const LiquidGlassRouteTransitionScope({
    super.key,
    required ValueListenable<bool> isTransitioning,
    required super.child,
  }) : super(notifier: isTransitioning);

  static bool isTransitioningOf(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<LiquidGlassRouteTransitionScope>();
    return scope?.notifier?.value ?? false;
  }
}

const _eagerPlatformViewGestures = <Factory<OneSequenceGestureRecognizer>>{
  Factory<OneSequenceGestureRecognizer>(EagerGestureRecognizer.new),
};

/// Native iOS 26/27 UIKit Liquid Glass bridge helpers.
abstract final class NativeIOSGlass {
  static const MethodChannel _uiChannel = MethodChannel('piliplus/native_ui');

  /// True only when running on iOS (false in desktop/Android/widget tests).
  static bool get isIOS => !kIsWeb && Platform.isIOS;

  static Future<bool> isLiquidGlassAvailable() async {
    if (!isIOS) return false;
    try {
      return await _uiChannel.invokeMethod<bool>('isLiquidGlassAvailable') ??
          false;
    } catch (_) {
      return false;
    }
  }

  static void hapticSelection() {
    if (!isIOS) return;
    _uiChannel.invokeMethod<void>('hapticSelection').catchError((_) {});
  }

  static void hapticImpact([String style = 'light']) {
    if (!isIOS) return;
    _uiChannel
        .invokeMethod<void>('hapticImpact', {'style': style})
        .catchError((_) {});
  }

  /// Presents Apple's native iOS 26/27 Liquid Glass `UIAlertController(.alert)`.
  static Future<bool?> showConfirmDialog({
    required String title,
    String? message,
    String confirmTitle = '确认',
    String cancelTitle = '取消',
    bool isDestructive = false,
    bool? isDark,
    Color? tintColor,
  }) async {
    if (!isIOS) return null;
    try {
      return await _uiChannel.invokeMethod<bool>('showConfirmDialog', {
        'title': title,
        'message': ?message,
        'confirmTitle': confirmTitle,
        'cancelTitle': cancelTitle,
        'isDestructive': isDestructive,
        'isDark': ?isDark,
        if (tintColor != null) 'tintColor': tintColor.toARGB32(),
      });
    } catch (_) {
      return null;
    }
  }

  /// Presents Apple's native iOS 26/27 `UIAlertController(.actionSheet)`.
  static Future<int?> showActionSheet({
    String? title,
    String? message,
    String cancelTitle = '取消',
    required List<({String title, bool destructive})> options,
    bool? isDark,
    Color? tintColor,
  }) async {
    if (!isIOS) return null;
    try {
      return await _uiChannel.invokeMethod<int>('showActionSheet', {
        'title': ?title,
        'message': ?message,
        'cancelTitle': cancelTitle,
        'options': [
          for (final o in options)
            {'title': o.title, 'destructive': o.destructive},
        ],
        'isDark': ?isDark,
        if (tintColor != null) 'tintColor': tintColor.toARGB32(),
      });
    } catch (_) {
      return null;
    }
  }
}

/// Real iOS 26/27 `UIVisualEffectView(effect: UIGlassEffect)` passthrough backdrop.
///
/// Sits behind Flutter child widgets inside a `Stack` so Apple's native Metal
/// compositor renders true optical refraction & rim highlights while Flutter
/// retains 100% of gesture handling and layout.
class NativeIOSGlassBackdrop extends StatefulWidget {
  const NativeIOSGlassBackdrop({
    super.key,
    required this.variant,
    required this.isDark,
    required this.isCapsule,
    required this.borderRadius,
    required this.reduceTransparency,
    this.interactive = false,
    this.tintColor,
    this.reducedFillColor,
    this.bleedHorizontal = 0.0,
    this.bleedTop = 0.0,
    this.bleedBottom = 0.0,
  });

  final LiquidGlassVariant variant;
  final bool isDark;
  final bool isCapsule;
  final BorderRadius borderRadius;
  final bool reduceTransparency;
  final bool interactive;
  final Color? tintColor;
  final Color? reducedFillColor;
  final double bleedHorizontal;
  final double bleedTop;
  final double bleedBottom;

  @override
  State<NativeIOSGlassBackdrop> createState() => _NativeIOSGlassBackdropState();
}

class _NativeIOSGlassBackdropState extends State<NativeIOSGlassBackdrop> {
  MethodChannel? _channel;

  Map<String, dynamic> _buildParams() => <String, dynamic>{
    'variant': widget.variant == LiquidGlassVariant.clear ? 'clear' : 'regular',
    'isDark': widget.isDark,
    'isCapsule': widget.isCapsule,
    'interactive': widget.interactive,
    'reduceTransparency': widget.reduceTransparency,
    'topLeft': widget.borderRadius.topLeft.x,
    'topRight': widget.borderRadius.topRight.x,
    'bottomLeft': widget.borderRadius.bottomLeft.x,
    'bottomRight': widget.borderRadius.bottomRight.x,
    'bleedHorizontal': widget.bleedHorizontal,
    'bleedTop': widget.bleedTop,
    'bleedBottom': widget.bleedBottom,
    if (widget.tintColor != null) 'tintColor': widget.tintColor!.toARGB32(),
    if (widget.reducedFillColor != null)
      'reducedFillColor': widget.reducedFillColor!.toARGB32(),
  };

  @override
  void didUpdateWidget(NativeIOSGlassBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.variant != widget.variant ||
        oldWidget.isDark != widget.isDark ||
        oldWidget.isCapsule != widget.isCapsule ||
        oldWidget.borderRadius != widget.borderRadius ||
        oldWidget.reduceTransparency != widget.reduceTransparency ||
        oldWidget.interactive != widget.interactive ||
        oldWidget.tintColor != widget.tintColor ||
        oldWidget.reducedFillColor != widget.reducedFillColor ||
        oldWidget.bleedHorizontal != widget.bleedHorizontal ||
        oldWidget.bleedTop != widget.bleedTop ||
        oldWidget.bleedBottom != widget.bleedBottom) {
      _channel?.invokeMethod<void>('update', _buildParams()).catchError((_) {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: UiKitView(
        viewType: 'piliplus/native_glass_view',
        hitTestBehavior: PlatformViewHitTestBehavior.transparent,
        creationParams: _buildParams(),
        creationParamsCodec: const StandardMessageCodec(),
        onPlatformViewCreated: (id) {
          _channel = MethodChannel('piliplus/native_glass_view/$id');
        },
      ),
    );
  }
}

/// Tab descriptor for [NativeIOSTabBar].
@immutable
class NativeIOSTabItem {
  const NativeIOSTabItem({
    required this.title,
    required this.symbol,
    required this.selectedSymbol,
    this.badge,
  });

  final String title;
  final String symbol;
  final String selectedSymbol;
  final String? badge;

  Map<String, dynamic> toMap() => {
    'title': title,
    'symbol': symbol,
    'selectedSymbol': selectedSymbol,
    'badge': ?badge,
  };

  @override
  bool operator ==(Object other) =>
      other is NativeIOSTabItem &&
      other.title == title &&
      other.symbol == symbol &&
      other.selectedSymbol == selectedSymbol &&
      other.badge == badge;

  @override
  int get hashCode => Object.hash(title, symbol, selectedSymbol, badge);
}

/// Real Apple iOS 26/27 floating Liquid Glass `UITabBar` PlatformView.
///
/// Renders the official system floating tab bar with draggable glass lens,
/// SF Symbols, native badges, and full support for active-tab re-tap
/// (scroll-to-top / double-tap refresh).
class NativeIOSTabBar extends StatefulWidget {
  const NativeIOSTabBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    this.onSearch,
    this.tintColor,
    this.height = 82.0,
  });

  final List<NativeIOSTabItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final VoidCallback? onSearch;
  final Color? tintColor;
  final double height;

  @override
  State<NativeIOSTabBar> createState() => _NativeIOSTabBarState();
}

class _NativeIOSTabBarState extends State<NativeIOSTabBar> {
  MethodChannel? _channel;
  bool? _lastIsDark;
  Color? _lastTint;
  double? _lastBottomInset;

  Map<String, dynamic> _buildParams(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final tint = widget.tintColor ?? theme.colorScheme.primary;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    _lastIsDark = isDark;
    _lastTint = tint;
    _lastBottomInset = bottomInset;
    return <String, dynamic>{
      'isDark': isDark,
      'tintColor': tint.toARGB32(),
      'selectedIndex': widget.selectedIndex,
      'bottomInset': bottomInset,
      'showSearchOrb': widget.onSearch != null,
      'items': [for (final item in widget.items) item.toMap()],
    };
  }

  void _syncNative(BuildContext context) {
    final ch = _channel;
    if (ch == null) return;
    ch.invokeMethod<void>('update', _buildParams(context)).catchError((_) {});
  }

  @override
  void didUpdateWidget(NativeIOSTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final itemsChanged =
        oldWidget.items.length != widget.items.length ||
        List.generate(
          widget.items.length,
          (i) => oldWidget.items[i] != widget.items[i],
        ).any((e) => e);
    if (itemsChanged ||
        oldWidget.selectedIndex != widget.selectedIndex ||
        oldWidget.tintColor != widget.tintColor) {
      _syncNative(context);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final tint = widget.tintColor ?? theme.colorScheme.primary;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    if (_channel != null &&
        (_lastIsDark != isDark ||
            _lastTint != tint ||
            _lastBottomInset != bottomInset)) {
      _syncNative(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final bottomGap = bottomInset > 10 ? bottomInset - 24.0 : 4.0;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomGap),
      child: SizedBox(
        width: double.infinity,
        height: widget.height,
        child: UiKitView(
          viewType: 'piliplus/native_tab_bar',
          hitTestBehavior: PlatformViewHitTestBehavior.opaque,
          gestureRecognizers: _eagerPlatformViewGestures,
          creationParams: _buildParams(context),
          creationParamsCodec: const StandardMessageCodec(),
          onPlatformViewCreated: (id) {
            _channel = MethodChannel('piliplus/native_tab_bar/$id')
              ..setMethodCallHandler((call) async {
                if (call.method == 'onSelect' && call.arguments is int) {
                  widget.onSelected(call.arguments as int);
                } else if (call.method == 'onSearch') {
                  widget.onSearch?.call();
                }
              });
          },
        ),
      ),
    );
  }
}

/// Style variants for [NativeIOSGlassButton].
enum NativeIOSButtonStyle { glass, clear, prominent, prominentClear }

/// Menu item descriptor for native iOS `UIMenu` attached to [NativeIOSGlassButton].
@immutable
class NativeIOSMenuItem {
  const NativeIOSMenuItem({
    required this.title,
    this.symbol,
    this.checked = false,
    this.destructive = false,
  });

  final String title;
  final String? symbol;
  final bool checked;
  final bool destructive;

  Map<String, dynamic> toMap() => {
    'title': title,
    'symbol': ?symbol,
    'checked': checked,
    'destructive': destructive,
  };
}

/// Real Apple iOS 26/27 `UIButton.Configuration.glass()` / `.clearGlass()` /
/// `.prominentGlass()` PlatformView with optional native `UIMenu`.
///
/// Automatically renders [fallback] on non-iOS platforms.
class NativeIOSGlassButton extends StatefulWidget {
  const NativeIOSGlassButton({
    super.key,
    required this.symbol,
    required this.fallback,
    this.title,
    this.style = NativeIOSButtonStyle.glass,
    this.size = 40.0,
    this.width,
    this.symbolSize = 17.0,
    this.foregroundColor,
    this.tintColor,
    this.enabled = true,
    this.menuItems,
    this.onPressed,
    this.onLongPress,
    this.onMenuSelected,
  });

  final String symbol;
  final Widget fallback;
  final String? title;
  final NativeIOSButtonStyle style;
  final double size;
  final double? width;
  final double symbolSize;
  final Color? foregroundColor;
  final Color? tintColor;
  final bool enabled;
  final List<NativeIOSMenuItem>? menuItems;
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final ValueChanged<int>? onMenuSelected;

  @override
  State<NativeIOSGlassButton> createState() => _NativeIOSGlassButtonState();
}

class _NativeIOSGlassButtonState extends State<NativeIOSGlassButton> {
  MethodChannel? _channel;
  bool? _lastIsDark;

  String get _styleName => switch (widget.style) {
    NativeIOSButtonStyle.glass => 'glass',
    NativeIOSButtonStyle.clear => 'clear',
    NativeIOSButtonStyle.prominent => 'prominent',
    NativeIOSButtonStyle.prominentClear => 'prominentClear',
  };

  static const double _shadowBleed = 4.0;

  Map<String, dynamic> _buildParams(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    _lastIsDark = isDark;
    return <String, dynamic>{
      'style': _styleName,
      'isDark': isDark,
      'symbol': widget.symbol,
      'symbolSize': widget.symbolSize,
      'enabled': widget.enabled,
      'bleed': _shadowBleed,
      if (widget.title != null) 'title': widget.title,
      if (widget.foregroundColor != null)
        'foregroundColor': widget.foregroundColor!.toARGB32(),
      if (widget.tintColor != null) 'tintColor': widget.tintColor!.toARGB32(),
      if (widget.menuItems != null)
        'menuItems': [for (final m in widget.menuItems!) m.toMap()],
    };
  }

  @override
  void didUpdateWidget(NativeIOSGlassButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_channel != null &&
        (oldWidget.symbol != widget.symbol ||
            oldWidget.title != widget.title ||
            oldWidget.style != widget.style ||
            oldWidget.enabled != widget.enabled ||
            oldWidget.foregroundColor != widget.foregroundColor ||
            oldWidget.tintColor != widget.tintColor ||
            oldWidget.menuItems != widget.menuItems)) {
      _channel!
          .invokeMethod<void>('update', _buildParams(context))
          .catchError((_) {});
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (_channel != null && _lastIsDark != isDark) {
      _channel!
          .invokeMethod<void>('update', _buildParams(context))
          .catchError((_) {});
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!NativeIOSGlass.isIOS) return widget.fallback;
    final w = widget.width ?? widget.size;
    final h = widget.size;
    if (LiquidGlassRouteTransitionScope.isTransitioningOf(context)) {
      final isDark = Theme.of(context).brightness == Brightness.dark;
      final fillColor = isDark
          ? Colors.white.withValues(alpha: 0.14)
          : Colors.white.withValues(alpha: 0.72);
      final borderColor = isDark
          ? Colors.white.withValues(alpha: 0.22)
          : Colors.black.withValues(alpha: 0.08);
      return SizedBox(
        width: w,
        height: h,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: fillColor,
            borderRadius: BorderRadius.circular(h / 2),
            border: Border.all(color: borderColor, width: 0.6),
          ),
          child: Center(
            child: IgnorePointer(child: widget.fallback),
          ),
        ),
      );
    }
    return SizedBox(
      width: w,
      height: h,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: -_shadowBleed,
            right: -_shadowBleed,
            top: -_shadowBleed,
            bottom: -_shadowBleed,
            child: UiKitView(
              viewType: 'piliplus/native_glass_button',
              hitTestBehavior: PlatformViewHitTestBehavior.translucent,
              creationParams: _buildParams(context),
              creationParamsCodec: const StandardMessageCodec(),
              onPlatformViewCreated: (id) {
                _channel = MethodChannel('piliplus/native_glass_button/$id')
                  ..setMethodCallHandler((call) async {
                    if (call.method == 'onTap') {
                      widget.onPressed?.call();
                    } else if (call.method == 'onLongPress') {
                      widget.onLongPress?.call();
                    } else if (call.method == 'onMenuSelected' &&
                        call.arguments is int) {
                      widget.onMenuSelected?.call(call.arguments as int);
                    }
                  });
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Real Apple iOS 26/27 `UISegmentedControl` PlatformView.
///
/// Automatically renders [fallback] on non-iOS platforms.
class NativeIOSSegmentedControl extends StatefulWidget {
  const NativeIOSSegmentedControl({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
    required this.fallback,
    this.height = 36.0,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final Widget fallback;
  final double height;

  @override
  State<NativeIOSSegmentedControl> createState() =>
      _NativeIOSSegmentedControlState();
}

class _NativeIOSSegmentedControlState extends State<NativeIOSSegmentedControl> {
  MethodChannel? _channel;
  bool? _lastIsDark;

  Map<String, dynamic> _buildParams(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    _lastIsDark = isDark;
    return <String, dynamic>{
      'isDark': isDark,
      'labels': widget.labels,
      'selectedIndex': widget.selectedIndex,
    };
  }

  @override
  void didUpdateWidget(NativeIOSSegmentedControl oldWidget) {
    super.didUpdateWidget(oldWidget);
    final labelsChanged =
        oldWidget.labels.length != widget.labels.length ||
        List.generate(
          widget.labels.length,
          (i) => oldWidget.labels[i] != widget.labels[i],
        ).any((e) => e);
    if (_channel != null &&
        (oldWidget.selectedIndex != widget.selectedIndex || labelsChanged)) {
      _channel!
          .invokeMethod<void>('update', _buildParams(context))
          .catchError((_) {});
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (_channel != null && _lastIsDark != isDark) {
      _channel!
          .invokeMethod<void>('update', _buildParams(context))
          .catchError((_) {});
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!NativeIOSGlass.isIOS) return widget.fallback;
    if (LiquidGlassRouteTransitionScope.isTransitioningOf(context)) {
      final isDark = Theme.of(context).brightness == Brightness.dark;
      final trackColor = isDark
          ? Colors.white.withValues(alpha: 0.11)
          : Colors.black.withValues(alpha: 0.06);
      final pillColor = isDark
          ? Colors.white.withValues(alpha: 0.24)
          : Colors.white.withValues(alpha: 0.92);
      final textColor = isDark ? Colors.white : const Color(0xFF1C1C1E);
      final mutedColor = isDark
          ? Colors.white.withValues(alpha: 0.72)
          : const Color(0xFF3C3C43).withValues(alpha: 0.78);
      return SizedBox(
        width: double.infinity,
        height: widget.height,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: trackColor,
            borderRadius: BorderRadius.circular(widget.height / 2),
          ),
          child: Padding(
            padding: const EdgeInsets.all(2.5),
            child: Row(
              children: [
                for (int i = 0; i < widget.labels.length; i++)
                  Expanded(
                    child: DecoratedBox(
                      decoration: i == widget.selectedIndex
                          ? BoxDecoration(
                              color: pillColor,
                              borderRadius: BorderRadius.circular(
                                (widget.height - 5) / 2,
                              ),
                            )
                          : const BoxDecoration(),
                      child: Center(
                        child: Text(
                          widget.labels[i],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: i == widget.selectedIndex
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: i == widget.selectedIndex
                                ? textColor
                                : mutedColor,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }
    return SizedBox(
      width: double.infinity,
      height: widget.height,
      child: UiKitView(
        viewType: 'piliplus/native_segmented_control',
        hitTestBehavior: PlatformViewHitTestBehavior.opaque,
        gestureRecognizers: _eagerPlatformViewGestures,
        creationParams: _buildParams(context),
        creationParamsCodec: const StandardMessageCodec(),
        onPlatformViewCreated: (id) {
          _channel = MethodChannel('piliplus/native_segmented_control/$id')
            ..setMethodCallHandler((call) async {
              if (call.method == 'onChanged' && call.arguments is int) {
                widget.onChanged(call.arguments as int);
              }
            });
        },
      ),
    );
  }
}

/// Real Apple iOS 26/27 `UISegmentedControl` bound bidirectionally to a Flutter
/// [TabController] (with authentic iOS 26 liquid-droplet press & drag physics).
class NativeIOSSegmentedTabBar extends StatefulWidget {
  const NativeIOSSegmentedTabBar({
    super.key,
    required this.labels,
    required this.controller,
    required this.fallback,
    this.onTap,
    this.height = 36.0,
  });

  final List<String> labels;
  final TabController controller;
  final Widget fallback;
  final ValueChanged<int>? onTap;
  final double height;

  @override
  State<NativeIOSSegmentedTabBar> createState() =>
      _NativeIOSSegmentedTabBarState();
}

class _NativeIOSSegmentedTabBarState extends State<NativeIOSSegmentedTabBar> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _index = widget.controller.index;
    widget.controller.addListener(_onChanged);
  }

  @override
  void didUpdateWidget(NativeIOSSegmentedTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onChanged);
      _index = widget.controller.index;
      widget.controller.addListener(_onChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (widget.controller.index != _index && mounted) {
      setState(() => _index = widget.controller.index);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!NativeIOSGlass.isIOS) return widget.fallback;
    return NativeIOSSegmentedControl(
      labels: widget.labels,
      selectedIndex: _index.clamp(0, widget.labels.length - 1),
      height: widget.height,
      onChanged: (idx) {
        if (idx >= 0 && idx < widget.controller.length) {
          if (widget.controller.index != idx) {
            widget.controller.animateTo(idx);
          }
          widget.onTap?.call(idx);
        }
      },
      fallback: widget.fallback,
    );
  }
}

/// Real Apple iOS 26/27 horizontal scrollable category tab bar with a genuine
/// sliding `UIGlassEffect` capsule pill.
///
/// Automatically syncs bidirectionally with Flutter's [TabController] (both
/// tab taps and horizontal page swipes) and renders [fallback] on non-iOS.
class NativeIOSGlassTabStrip extends StatefulWidget {
  const NativeIOSGlassTabStrip({
    super.key,
    required this.labels,
    required this.controller,
    required this.fallback,
    this.onTap,
    this.height = 44.0,
    this.tintColor,
  });

  final List<String> labels;
  final TabController controller;
  final Widget fallback;
  final ValueChanged<int>? onTap;
  final double height;
  final Color? tintColor;

  @override
  State<NativeIOSGlassTabStrip> createState() => _NativeIOSGlassTabStripState();
}

class _NativeIOSGlassTabStripState extends State<NativeIOSGlassTabStrip> {
  MethodChannel? _channel;
  bool? _lastIsDark;
  Color? _lastTint;
  int _currentIndex = 0;
  double _lastSentProgress = -1.0;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.controller.index;
    widget.controller.addListener(_onControllerChanged);
    widget.controller.animation?.addListener(_onAnimationChanged);
  }

  @override
  void didUpdateWidget(NativeIOSGlassTabStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      oldWidget.controller.animation?.removeListener(_onAnimationChanged);
      _currentIndex = widget.controller.index;
      widget.controller.addListener(_onControllerChanged);
      widget.controller.animation?.addListener(_onAnimationChanged);
    }
    if (_channel != null &&
        (!listEquals(oldWidget.labels, widget.labels) ||
            oldWidget.tintColor != widget.tintColor)) {
      _syncNative(context);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final tint = widget.tintColor ?? theme.colorScheme.primary;
    if (_channel != null && (_lastIsDark != isDark || _lastTint != tint)) {
      _syncNative(context);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    widget.controller.animation?.removeListener(_onAnimationChanged);
    super.dispose();
  }

  void _onAnimationChanged() {
    final ch = _channel;
    final anim = widget.controller.animation;
    if (ch == null || anim == null || !mounted) return;
    final val = anim.value;
    if ((val - _lastSentProgress).abs() < 0.004) return;
    _lastSentProgress = val;
    ch.invokeMethod<void>('setProgress', val).catchError((_) {});
  }

  void _onControllerChanged() {
    final idx = widget.controller.index;
    if (idx != _currentIndex) {
      _currentIndex = idx;
      if (mounted) {
        _syncNative(context);
      }
    }
  }

  Map<String, dynamic> _buildParams(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final tint = widget.tintColor ?? theme.colorScheme.primary;
    _lastIsDark = isDark;
    _lastTint = tint;
    return <String, dynamic>{
      'isDark': isDark,
      'tintColor': tint.toARGB32(),
      'labels': widget.labels,
      'selectedIndex': _currentIndex,
    };
  }

  void _syncNative(BuildContext context) {
    _channel
        ?.invokeMethod<void>('update', _buildParams(context))
        .catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    if (!NativeIOSGlass.isIOS ||
        LiquidGlassRouteTransitionScope.isTransitioningOf(context)) {
      return widget.fallback;
    }
    return SizedBox(
      width: double.infinity,
      height: widget.height,
      child: UiKitView(
        viewType: 'piliplus/native_glass_tab_strip',
        hitTestBehavior: PlatformViewHitTestBehavior.opaque,
        gestureRecognizers: _eagerPlatformViewGestures,
        creationParams: _buildParams(context),
        creationParamsCodec: const StandardMessageCodec(),
        onPlatformViewCreated: (id) {
          _channel = MethodChannel('piliplus/native_glass_tab_strip/$id')
            ..setMethodCallHandler((call) async {
              if (call.method == 'onSelect' && call.arguments is int) {
                final idx = call.arguments as int;
                if (idx >= 0 && idx < widget.controller.length) {
                  final sameTab = widget.controller.index == idx;
                  if (!sameTab) {
                    widget.controller.animateTo(idx);
                  }
                  widget.onTap?.call(idx);
                }
              }
            });
        },
      ),
    );
  }
}
