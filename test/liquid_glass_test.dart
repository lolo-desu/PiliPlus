import 'package:PiliPlus/common/widgets/floating_navigation_bar.dart';
import 'package:PiliPlus/common/widgets/glass/glass.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('iOS 27 Liquid Glass Design System', () {
    test('LiquidGlassTheme derives distinct Light, Dark, and OLED tokens', () {
      final lightScheme = ColorScheme.fromSeed(
        seedColor: const Color(0xFFFF6699),
        brightness: Brightness.light,
      );
      final darkScheme = ColorScheme.fromSeed(
        seedColor: const Color(0xFFFF6699),
        brightness: Brightness.dark,
      );

      final lightGlass = LiquidGlassTheme.fromColorScheme(lightScheme);
      final darkGlass = LiquidGlassTheme.fromColorScheme(darkScheme);
      final oledGlass = LiquidGlassTheme.fromColorScheme(
        darkScheme,
        isPureBlack: true,
      );

      expect(lightGlass.isDark, isFalse);
      expect(darkGlass.isDark, isTrue);
      expect(oledGlass.isPureBlack, isTrue);
      expect(oledGlass.canvasColor, equals(Colors.black));
      expect(
        lightGlass.regular.fillColor.a,
        greaterThan(0.65),
        reason: 'iOS 27 regular glass must maintain legibility contrast',
      );
      expect(
        lightGlass.clear.fillColor.a,
        lessThan(lightGlass.regular.fillColor.a),
        reason: 'Clear variant should be more translucent than regular variant',
      );

      final lerped = lightGlass.lerp(darkGlass, 0.5);
      expect(lerped, isA<LiquidGlassTheme>());
    });

    testWidgets(
      'LiquidGlassSurface uses BackdropFilter by default and skips it in High Contrast',
      (tester) async {
        final lightScheme = ColorScheme.fromSeed(
          seedColor: const Color(0xFF5CB67B),
        );
        final glassTheme = LiquidGlassTheme.fromColorScheme(lightScheme);

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(highContrast: false),
            child: MaterialApp(
              theme: ThemeData(
                colorScheme: lightScheme,
                extensions: [glassTheme],
              ),
              home: const Scaffold(
                body: Center(
                  child: LiquidGlassPill(child: Text('Glass Pill')),
                ),
              ),
            ),
          ),
        );

        expect(find.text('Glass Pill'), findsOneWidget);
        expect(find.byType(BackdropFilter), findsOneWidget);

        // Accessibility fallback: High Contrast bypasses live BackdropFilter
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(highContrast: true),
            child: MaterialApp(
              theme: ThemeData(
                colorScheme: lightScheme,
                extensions: [glassTheme],
              ),
              home: const Scaffold(
                body: Center(
                  child: LiquidGlassPill(child: Text('Accessible Pill')),
                ),
              ),
            ),
          ),
        );

        expect(find.text('Accessible Pill'), findsOneWidget);
        expect(find.byType(BackdropFilter), findsNothing);
      },
    );

    testWidgets(
      'GatedFadeOverlay unmounts child when invisible so BackdropFilter costs 0 GPU',
      (tester) async {
        final scheme = ColorScheme.fromSeed(
          seedColor: const Color(0xFF5CB67B),
          brightness: Brightness.dark,
        );
        final glassTheme = LiquidGlassTheme.fromColorScheme(scheme);

        Widget buildHarness(bool visible) => MaterialApp(
          theme: ThemeData(colorScheme: scheme, extensions: [glassTheme]),
          home: Scaffold(
            body: GatedFadeOverlay(
              visible: visible,
              duration: const Duration(milliseconds: 100),
              child: const LiquidGlassPill(
                variant: LiquidGlassVariant.clear,
                child: Text('HUD'),
              ),
            ),
          ),
        );

        await tester.pumpWidget(buildHarness(false));
        expect(find.text('HUD'), findsNothing);
        expect(find.byType(BackdropFilter), findsNothing);

        await tester.pumpWidget(buildHarness(true));
        await tester.pumpAndSettle();
        expect(find.text('HUD'), findsOneWidget);
        expect(find.byType(BackdropFilter), findsOneWidget);

        await tester.pumpWidget(buildHarness(false));
        await tester.pumpAndSettle();
        expect(find.text('HUD'), findsNothing);
        expect(find.byType(BackdropFilter), findsNothing);
      },
    );

    testWidgets(
      'FloatingNavigationBar renders Liquid Glass capsule and handles selection',
      (tester) async {
        final scheme = ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF6699),
        );
        final glassTheme = LiquidGlassTheme.fromColorScheme(scheme);
        int selected = 0;

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(colorScheme: scheme, extensions: [glassTheme]),
            home: StatefulBuilder(
              builder: (context, setState) => Scaffold(
                body: Align(
                  alignment: Alignment.bottomCenter,
                  child: FloatingNavigationBar(
                    selectedIndex: selected,
                    onDestinationSelected: (i) => setState(() => selected = i),
                    destinations: const [
                      FloatingNavigationDestination(
                        icon: Icon(Icons.home_outlined),
                        selectedIcon: Icon(Icons.home),
                        label: '首页',
                      ),
                      FloatingNavigationDestination(
                        icon: Icon(Icons.motion_photos_on_outlined),
                        selectedIcon: Icon(Icons.motion_photos_on),
                        label: '动态',
                      ),
                      FloatingNavigationDestination(
                        icon: Icon(Icons.person_outline),
                        selectedIcon: Icon(Icons.person),
                        label: '我的',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );

        expect(find.byType(LiquidGlassSurface), findsOneWidget);
        expect(find.text('首页'), findsOneWidget);
        expect(find.text('动态'), findsOneWidget);
        expect(find.text('我的'), findsOneWidget);

        await tester.tap(find.text('动态'));
        await tester.pumpAndSettle();
        expect(selected, equals(1));
      },
    );

    testWidgets(
      'LiquidGlassZoomPageRoute and LiquidGlassDismissiblePage preserve child State across zoom and drag',
      (tester) async {
        int initCount = 0;
        int disposeCount = 0;
        dynamic receivedArgs;

        await tester.pumpWidget(
          GetMaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () {
                      LiquidGlassZoomOrigin.setFromContext(context);
                      Get.key.currentState!.push(
                        LiquidGlassZoomPageRoute<void>(
                          routeName: '/videoV',
                          settings: const RouteSettings(
                            name: '/videoV',
                            arguments: {'heroTag': 'test_tag'},
                          ),
                          page: () => LiquidGlassDismissiblePage(
                            onDismiss: Get.back,
                            child: _LifecycleProbe(
                              onInit: () {
                                initCount++;
                                receivedArgs = Get.arguments;
                              },
                              onDispose: () => disposeCount++,
                            ),
                          ),
                        ),
                      );
                    },
                    child: const Text('Open Video'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Video'));
        // Pump through entire zoom transition (0.0 -> 1.0)
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 120));
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pumpAndSettle();

        expect(find.text('Video Mounted'), findsOneWidget);
        expect(initCount, equals(1));
        expect(disposeCount, equals(0));
        expect(receivedArgs, equals({'heroTag': 'test_tag'}));

        // Partial left-edge 2D drag then cancel should NEVER remount child
        final gesture = await tester.startGesture(const Offset(10, 300));
        await gesture.moveBy(const Offset(42, 16));
        await tester.pump();
        await gesture.up();
        await tester.pumpAndSettle();

        expect(find.text('Video Mounted'), findsOneWidget);
        expect(initCount, equals(1));
        expect(disposeCount, equals(0));

        // Full left-edge 2D drag past iOS 26 threshold seamlessly pops back to home
        final dismissGesture = await tester.startGesture(const Offset(10, 300));
        await dismissGesture.moveBy(const Offset(24, 4));
        await tester.pump(const Duration(milliseconds: 16));
        await dismissGesture.moveBy(const Offset(420, 30));
        await tester.pump(const Duration(milliseconds: 16));
        await dismissGesture.up();
        await tester.pumpAndSettle();

        expect(find.text('Video Mounted'), findsNothing);
        expect(find.text('Open Video'), findsOneWidget);
        expect(disposeCount, equals(1));
      },
    );

    testWidgets(
      'Mid-open left-edge swipe interrupt & programmatic pop never deadlock Navigator',
      (tester) async {
        final navKey = GlobalKey<NavigatorState>();
        int homeTapCount = 0;

        final darkScheme = ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF6699),
          brightness: Brightness.dark,
        );
        await tester.pumpWidget(
          MaterialApp(
            navigatorKey: navKey,
            theme: ThemeData(
              useMaterial3: true,
              colorScheme: darkScheme,
              extensions: [LiquidGlassTheme.fromColorScheme(darkScheme)],
            ),
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () {
                      homeTapCount++;
                      Navigator.of(context).push(
                        LiquidGlassZoomPageRoute<void>(
                          page: () => const Scaffold(
                            body: Center(child: Text('MidOpen Video')),
                          ),
                        ),
                      );
                    },
                    child: const Text('Open MidOpen'),
                  ),
                ),
              ),
            ),
          ),
        );

        // 1) Start opening, interrupt MID-FLIGHT (t = 140ms) with left-edge swipe right -> release to pop
        await tester.tap(find.text('Open MidOpen'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 140));
        expect(find.text('MidOpen Video'), findsOneWidget);

        final interrupt = await tester.startGesture(const Offset(12, 300));
        await interrupt.moveBy(const Offset(24, 4));
        await tester.pump(const Duration(milliseconds: 16));
        await interrupt.moveBy(const Offset(420, 12));
        await tester.pump(const Duration(milliseconds: 16));
        await interrupt.up();
        await tester.pumpAndSettle();

        expect(find.text('MidOpen Video'), findsNothing);
        expect(navKey.currentState!.userGestureInProgress, isFalse);
        expect(LiquidGlassZoomOrigin.activeHiddenCardKey.value, isNull);

        // Verify Home is 100% unlocked & responsive (can open again immediately!)
        await tester.tap(find.text('Open MidOpen'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 140));
        expect(homeTapCount, equals(2));
        expect(find.text('MidOpen Video'), findsOneWidget);

        // 2) Interrupt MID-FLIGHT with small drag -> release to CANCEL (spring back to 1.0)
        final cancelDrag = await tester.startGesture(const Offset(12, 300));
        await cancelDrag.moveBy(const Offset(14, 2));
        await tester.pump(const Duration(milliseconds: 16));
        await cancelDrag.up();
        await tester.pumpAndSettle();

        expect(find.text('MidOpen Video'), findsOneWidget);
        expect(navKey.currentState!.userGestureInProgress, isFalse);

        // 3) Pop cleanly and then verify programmatic mid-open pop
        navKey.currentState!.pop();
        await tester.pumpAndSettle();
        expect(find.text('MidOpen Video'), findsNothing);

        await tester.tap(find.text('Open MidOpen'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 120));
        navKey.currentState!.pop();
        await tester.pumpAndSettle();

        expect(find.text('MidOpen Video'), findsNothing);
        expect(navKey.currentState!.userGestureInProgress, isFalse);
        expect(LiquidGlassZoomOrigin.activeHiddenCardKey.value, isNull);
      },
    );
  });
}

class _LifecycleProbe extends StatefulWidget {
  const _LifecycleProbe({required this.onInit, required this.onDispose});
  final VoidCallback onInit;
  final VoidCallback onDispose;

  @override
  State<_LifecycleProbe> createState() => _LifecycleProbeState();
}

class _LifecycleProbeState extends State<_LifecycleProbe> {
  @override
  void initState() {
    super.initState();
    widget.onInit();
  }

  @override
  void dispose() {
    widget.onDispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: Text('Video Mounted')));
  }
}
