import 'package:PiliPlus/common/widgets/floating_navigation_bar.dart';
import 'package:PiliPlus/common/widgets/glass/glass.dart';
import 'package:flutter_test/flutter_test.dart';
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
  });
}
