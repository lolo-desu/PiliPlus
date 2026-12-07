import 'package:PiliPlus/common/style.dart';
import 'package:PiliPlus/common/widgets/glass/glass.dart';
import 'package:PiliPlus/utils/extension/theme_ext.dart';
import 'package:PiliPlus/utils/font_utils.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoPageTransitionsBuilder, CupertinoThemeData;
import 'package:flutter/foundation.dart' show PlatformDispatcher;
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:material_ui/material_ui.dart';

abstract final class ThemeUtils {
  static late ThemeData lightTheme;

  static late ThemeData darkTheme;

  static late ThemeMode themeMode;

  static ThemeData get theme {
    if (themeMode == .dark ||
        (themeMode == .system &&
            PlatformDispatcher.instance.platformBrightness == .dark)) {
      return darkTheme;
    }
    return lightTheme;
  }

  static bool get isDarkMode => theme.isDark;

  static String themeUrl(bool isDark) =>
      'native.theme=${isDark ? 2 : 1}&night=${isDark ? 1 : 0}';

  static ThemeData getThemeData({
    required ColorScheme colorScheme,
    required bool isDynamic,
    bool isDark = false,
  }) {
    final fontWeight = Pref.appFontWeight;
    final fontFamily = FontUtils.fontFamily;
    final isPureBlack = isDark && Pref.isPureBlackTheme;

    // Harmonize ColorScheme surfaces with iOS 27 Liquid Glass semantic canvas
    final glassBase = LiquidGlassTheme.fromColorScheme(
      colorScheme,
      isPureBlack: isPureBlack,
    );
    final harmonizedScheme = colorScheme.copyWith(
      surface: glassBase.canvasColor,
      surfaceContainerLowest: glassBase.cardColor,
      surfaceContainerLow: glassBase.cardColor,
      surfaceContainer: isDark
          ? Color.lerp(glassBase.cardColor, Colors.white, 0.04)!
          : Color.lerp(glassBase.canvasColor, Colors.white, 0.55)!,
      surfaceContainerHigh: isDark
          ? Color.lerp(glassBase.cardColor, Colors.white, 0.08)!
          : Color.lerp(glassBase.canvasColor, Colors.white, 0.78)!,
      surfaceContainerHighest: isDark
          ? Color.lerp(glassBase.cardColor, Colors.white, 0.12)!
          : Color.lerp(glassBase.canvasColor, Colors.black, 0.04)!,
      surfaceTint: Colors.transparent,
    );

    final glass = LiquidGlassTheme.fromColorScheme(
      harmonizedScheme,
      isPureBlack: isPureBlack,
    );

    TextTheme? textTheme;
    if (fontWeight != .normal) {
      final textStyle = TextStyle(fontWeight: fontWeight);
      textTheme = TextTheme(
        displayLarge: textStyle,
        displayMedium: textStyle,
        displaySmall: textStyle,
        headlineLarge: textStyle,
        headlineMedium: textStyle,
        headlineSmall: textStyle,
        titleLarge: textStyle,
        titleMedium: textStyle,
        titleSmall: textStyle,
        bodyLarge: textStyle,
        bodyMedium: textStyle,
        bodySmall: textStyle,
        labelLarge: textStyle,
        labelMedium: textStyle,
        labelSmall: textStyle,
      );
    }

    final pillBorder = BorderSide(
      color: isDark
          ? Colors.white.withValues(alpha: 0.16)
          : Colors.black.withValues(alpha: 0.08),
      width: 0.75,
    );

    final theme = ThemeData(
      useMaterial3: true,
      colorScheme: harmonizedScheme,
      scaffoldBackgroundColor: glass.canvasColor,
      canvasColor: glass.canvasColor,
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: glass.pressHighlightColor,
      hoverColor: glass.pressHighlightColor.withValues(alpha: 0.65),
      focusColor: glass.pressHighlightColor,
      dividerColor: glass.hairlineColor,
      fontFamily: fontFamily,
      textTheme: textTheme,
      extensions: <ThemeExtension<dynamic>>[glass],
      dividerTheme: DividerThemeData(
        color: glass.hairlineColor,
        thickness: 0.55,
        space: 1,
      ),
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (context) {
          if (!NativeIOSGlass.isIOS) {
            return const Icon(Icons.arrow_back_ios_new_rounded, size: 20);
          }
          return LiquidGlassSurface(
            variant: LiquidGlassVariant.regular,
            isCapsule: true,
            width: 36,
            height: 36,
            showShadow: false,
            child: Center(
              child: Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 17,
                color: ColorScheme.of(context).onSurface,
              ),
            ),
          );
        },
      ),
      appBarTheme: AppBarTheme(
        elevation: 0,
        titleSpacing: 0,
        centerTitle: false,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        backgroundColor: glass.canvasColor,
        foregroundColor: harmonizedScheme.onSurface,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
          statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        ),
        titleTextStyle: TextStyle(
          fontSize: 16.5,
          fontWeight: fontWeight == .normal ? FontWeight.w600 : fontWeight,
          fontFamily: fontFamily,
          letterSpacing: -0.2,
          color: harmonizedScheme.onSurface,
        ),
      ),
      tabBarTheme: TabBarThemeData(
        dividerColor: Colors.transparent,
        dividerHeight: 0,
        splashFactory: NoSplash.splashFactory,
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: LiquidGlassTabIndicator(
          fillColor: harmonizedScheme.primary.withValues(
            alpha: isDark ? 0.22 : 0.12,
          ),
          borderColor: Colors.transparent,
          shadowColor: Colors.transparent,
          insets: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        ),
        labelColor: harmonizedScheme.primary,
        unselectedLabelColor: harmonizedScheme.onSurfaceVariant,
        labelStyle: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          fontFamily: fontFamily,
        ),
        unselectedLabelStyle: TextStyle(
          fontSize: 14,
          fontWeight: fontWeight,
          fontFamily: fontFamily,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        elevation: 0,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        indicatorColor: glass.pillActiveColor,
        indicatorShape: const StadiumBorder(),
      ),
      navigationRailTheme: NavigationRailThemeData(
        elevation: 0,
        backgroundColor: Colors.transparent,
        indicatorColor: glass.pillActiveColor,
        indicatorShape: const StadiumBorder(),
      ),
      snackBarTheme: SnackBarThemeData(
        elevation: 0,
        behavior: SnackBarBehavior.floating,
        shape: RoundedSuperellipseBorder(
          borderRadius: const BorderRadius.all(Radius.circular(18)),
          side: pillBorder,
        ),
        actionTextColor: harmonizedScheme.primary,
        closeIconColor: harmonizedScheme.onSurfaceVariant,
        backgroundColor: glass.prominent.reducedFillColor,
        contentTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontWeight: fontWeight,
          color: harmonizedScheme.onSurface,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        elevation: 10,
        shadowColor: glass.regular.shadowColor,
        surfaceTintColor: Colors.transparent,
        color: glass.regular.reducedFillColor,
        shape: RoundedSuperellipseBorder(
          borderRadius: const BorderRadius.all(Radius.circular(18)),
          side: pillBorder,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: glass.cardColor,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: RoundedSuperellipseBorder(
          borderRadius: const BorderRadius.all(Radius.circular(14)),
          side: BorderSide(color: glass.cardBorderColor, width: 0.65),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: harmonizedScheme.primary,
        linearTrackColor: isDark
            ? Colors.white.withValues(alpha: 0.12)
            : Colors.black.withValues(alpha: 0.08),
        circularTrackColor: isDark
            ? Colors.white.withValues(alpha: 0.12)
            : Colors.black.withValues(alpha: 0.08),
        refreshBackgroundColor: glass.prominent.reducedFillColor,
      ),
      dialogTheme: DialogThemeData(
        elevation: 0,
        shadowColor: glass.regular.shadowColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedSuperellipseBorder(
          borderRadius: const BorderRadius.all(Radius.circular(26)),
          side: BorderSide(
            color: glass.regular.rimHighlightColor.withValues(
              alpha: isDark ? 0.24 : 0.72,
            ),
            width: 0.85,
          ),
        ),
        titleTextStyle: TextStyle(
          fontSize: 17.5,
          fontWeight: FontWeight.w600,
          fontFamily: fontFamily,
          letterSpacing: -0.2,
          color: harmonizedScheme.onSurface,
        ),
        backgroundColor: glass.regular.reducedFillColor,
        constraints: const BoxConstraints(minWidth: 280, maxWidth: 420),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        backgroundColor: glass.regular.reducedFillColor,
        modalBackgroundColor: glass.regular.reducedFillColor,
        dragHandleColor: isDark
            ? Colors.white.withValues(alpha: 0.30)
            : Colors.black.withValues(alpha: 0.20),
        dragHandleSize: const Size(36, 4.5),
        shape: RoundedSuperellipseBorder(
          borderRadius: Style.bottomSheetRadius,
          side: BorderSide(color: glass.hairlineColor, width: 0.75),
        ),
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 4.5,
        activeTrackColor: harmonizedScheme.primary,
        inactiveTrackColor: isDark
            ? Colors.white.withValues(alpha: 0.16)
            : Colors.black.withValues(alpha: 0.12),
        thumbColor: Colors.white,
        thumbShape: const LiquidGlassSliderThumbShape(),
        overlayColor: harmonizedScheme.primary.withValues(alpha: 0.14),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 18),
        trackShape: const RoundedRectSliderTrackShape(),
        valueIndicatorColor: glass.prominent.reducedFillColor,
        valueIndicatorTextStyle: TextStyle(
          color: harmonizedScheme.onSurface,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          fontFamily: fontFamily,
        ),
      ),
      tooltipTheme: TooltipThemeData(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        textStyle: TextStyle(
          fontSize: 13,
          color: Colors.white,
          fontFamily: fontFamily,
          fontWeight: fontWeight,
        ),
        decoration: ShapeDecoration(
          color: const Color(0xD91A1C22),
          shape: RoundedSuperellipseBorder(
            borderRadius: const BorderRadius.all(Radius.circular(12)),
            side: BorderSide(
              color: Colors.white.withValues(alpha: 0.20),
              width: 0.75,
            ),
          ),
        ),
      ),
      cupertinoOverrideTheme: CupertinoThemeData(
        brightness: isDark ? Brightness.dark : Brightness.light,
        primaryColor: harmonizedScheme.primary,
        selectionHandleColor: harmonizedScheme.primary,
      ),
      switchTheme: SwitchThemeData(
        padding: .zero,
        materialTapTargetSize: .shrinkWrap,
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
        trackOutlineWidth: const WidgetStatePropertyAll(0),
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return Colors.white.withValues(alpha: 0.65);
          }
          return Colors.white;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return harmonizedScheme.primary;
          }
          return isDark
              ? Colors.white.withValues(alpha: 0.18)
              : Colors.black.withValues(alpha: 0.14);
        }),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(6)),
        ),
        side: BorderSide(
          color: harmonizedScheme.onSurfaceVariant.withValues(alpha: 0.45),
          width: 1.4,
        ),
      ),
      expansionTileTheme: const ExpansionTileThemeData(
        shape: Border(),
        collapsedShape: Border(),
      ),
      listTileTheme: const ListTileThemeData(
        controlAffinity: .leading,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
        ),
      ),
      filledButtonTheme: const FilledButtonThemeData(
        style: ButtonStyle(
          elevation: WidgetStatePropertyAll(0),
          shadowColor: WidgetStatePropertyAll(Colors.transparent),
          shape: WidgetStatePropertyAll(StadiumBorder()),
          splashFactory: NoSplash.splashFactory,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          shape: const WidgetStatePropertyAll(StadiumBorder()),
          side: WidgetStatePropertyAll(pillBorder),
          splashFactory: NoSplash.splashFactory,
        ),
      ),
      textButtonTheme: const TextButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStatePropertyAll(StadiumBorder()),
          splashFactory: NoSplash.splashFactory,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        elevation: 2,
        focusElevation: 2,
        hoverElevation: 2,
        highlightElevation: 0,
        backgroundColor: harmonizedScheme.primary,
        foregroundColor: harmonizedScheme.onPrimary,
        shape: const CircleBorder(),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark
            ? Colors.white.withValues(alpha: 0.07)
            : Colors.black.withValues(alpha: 0.045),
        border: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(14)),
          borderSide: BorderSide(color: glass.hairlineColor, width: 0.75),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(14)),
          borderSide: BorderSide(color: glass.hairlineColor, width: 0.75),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(14)),
          borderSide: BorderSide(
            color: harmonizedScheme.primary.withValues(alpha: 0.7),
            width: 1.2,
          ),
        ),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
          TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
    if (isPureBlack) {
      return darkenTheme(theme);
    }
    return theme;
  }

  static ThemeData darkenTheme(ThemeData theme) {
    final colorScheme = theme.colorScheme;
    final darkenedScheme = colorScheme.copyWith(
      primary: colorScheme.primary.darken(0.08),
      onPrimary: colorScheme.onPrimary.darken(0.08),
      primaryContainer: colorScheme.primaryContainer.darken(0.1),
      onPrimaryContainer: colorScheme.onPrimaryContainer.darken(0.1),
      inversePrimary: colorScheme.inversePrimary.darken(0.1),
      secondary: colorScheme.secondary.darken(0.05),
      onSecondary: colorScheme.onSecondary.darken(0.05),
      secondaryContainer: colorScheme.secondaryContainer.darken(0.05),
      onSecondaryContainer: colorScheme.onSecondaryContainer.darken(0.05),
      error: colorScheme.error.darken(0.05),
      surface: Colors.black,
      onSurface: colorScheme.onSurface.darken(0.10),
      surfaceTint: Colors.transparent,
      inverseSurface: colorScheme.inverseSurface.darken(),
      onInverseSurface: colorScheme.onInverseSurface.darken(),
      surfaceContainerLowest: const Color(0xFF0A0A0D),
      surfaceContainerLow: const Color(0xFF0E0E12),
      surfaceContainer: const Color(0xFF121318),
      surfaceContainerHigh: const Color(0xFF181920),
      surfaceContainerHighest: const Color(0xFF20222A),
    );

    final oledGlass = LiquidGlassTheme.fromColorScheme(
      darkenedScheme,
      isPureBlack: true,
    );

    return theme.copyWith(
      canvasColor: Colors.black,
      scaffoldBackgroundColor: Colors.black,
      colorScheme: darkenedScheme,
      extensions: <ThemeExtension<dynamic>>[oledGlass],
      appBarTheme: theme.appBarTheme.copyWith(
        backgroundColor: Colors.black,
      ),
      cardTheme: theme.cardTheme.copyWith(
        color: oledGlass.cardColor,
        shape: RoundedSuperellipseBorder(
          borderRadius: const BorderRadius.all(Radius.circular(14)),
          side: BorderSide(color: oledGlass.cardBorderColor, width: 0.65),
        ),
      ),
      dialogTheme: theme.dialogTheme.copyWith(
        backgroundColor: oledGlass.regular.reducedFillColor,
      ),
      bottomSheetTheme: theme.bottomSheetTheme.copyWith(
        backgroundColor: oledGlass.regular.reducedFillColor,
        modalBackgroundColor: oledGlass.regular.reducedFillColor,
      ),
      bottomNavigationBarTheme: theme.bottomNavigationBarTheme.copyWith(
        backgroundColor: Colors.transparent,
      ),
      navigationBarTheme: theme.navigationBarTheme.copyWith(
        backgroundColor: Colors.transparent,
      ),
      navigationRailTheme: theme.navigationRailTheme.copyWith(
        backgroundColor: Colors.transparent,
      ),
      popupMenuTheme: theme.popupMenuTheme.copyWith(
        color: oledGlass.regular.reducedFillColor,
      ),
      floatingActionButtonTheme: theme.floatingActionButtonTheme.copyWith(
        backgroundColor: darkenedScheme.primary,
        foregroundColor: darkenedScheme.onPrimary,
      ),
    );
  }
}
