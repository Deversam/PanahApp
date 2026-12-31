import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:hiddify/core/theme/app_theme_mode.dart';
import 'package:hiddify/core/theme/theme_extensions.dart';
import 'package:hiddify/gen/fonts.gen.dart';
import 'package:hiddify/utils/platform_utils.dart';
import 'package:material_ui/material_ui.dart';

/// PanahGozar theme — «گذرگاه / جاده شبانه».
///
/// The whole app is skinned from here: midnight-navy surfaces, the logo
/// kit's blue/cyan brand, gateway-arch radii (26 cards, 32 sheets, pill
/// buttons/chips) and
/// heavy Persian-friendly type. Screens do not invent their own palette, so
/// home, login, servers, settings, stats, dialogs and sheets all read as one
/// PanahGozar product instead of a recolored upstream client.
class AppTheme {
  AppTheme(this.mode, this.fontFamily);
  final AppThemeMode mode;
  final String? fontFamily;

  static final List<String> fontFamilyFallback = fontFamilyFallbackFor(
    apple: PlatformUtils.isIOS || PlatformUtils.isMacOS,
  );

  @visibleForTesting
  static List<String> fontFamilyFallbackFor({required bool apple}) => [
    'Vazirmatn',
    FontFamily.hiddify,
    if (apple) FontFamily.emojiApple else FontFamily.emoji,
  ];

  ThemeData lightTheme(ColorScheme? lightColorScheme) => _build(dark: false);

  ThemeData darkTheme(ColorScheme? darkColorScheme) => _build(dark: true);

  ThemeData _build({required bool dark}) {
    final scheme = dark ? _darkScheme : _lightScheme;
    final base = ThemeData(
      useMaterial3: true,
      brightness: dark ? Brightness.dark : Brightness.light,
      colorScheme: scheme,
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
    );
    final text = base.textTheme.copyWith(
      displaySmall: base.textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w800, height: 1.25),
      headlineMedium: base.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800, height: 1.3),
      headlineSmall: base.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800, height: 1.35),
      titleLarge: base.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, height: 1.35),
      titleMedium: base.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, height: 1.4),
      titleSmall: base.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700, height: 1.4),
      bodyLarge: base.textTheme.bodyLarge?.copyWith(height: 1.55),
      bodyMedium: base.textTheme.bodyMedium?.copyWith(height: 1.55),
      bodySmall: base.textTheme.bodySmall?.copyWith(height: 1.5),
      labelLarge: base.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
    );
    const pill = StadiumBorder();
    // Classic chic glass: translucent cards with a bright rim over the
    // night road; real backdrop blur lives in PanahGlassSurface and the
    // shared list backdrops.
    final cardShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(PanahTokens.radiusCard),
      side: BorderSide(color: dark ? PanahTokens.glassRimDark : PanahTokens.glassRimLight),
    );
    return base.copyWith(
      // Transparent: the shell paints the night-road backdrop behind every
      // page, and glass surfaces blur it for real. True-black stays black.
      scaffoldBackgroundColor: dark && mode.trueBlack ? Colors.black : Colors.transparent,
      textTheme: text,
      extensions: const <ThemeExtension<dynamic>>{ConnectionButtonTheme.light},
      appBarTheme: AppBarThemeData(
        backgroundColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge?.copyWith(color: scheme.onSurface),
        iconTheme: IconThemeData(color: scheme.primary),
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainer.withValues(alpha: dark ? .52 : .60),
        elevation: 0,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        shape: cardShape,
        clipBehavior: Clip.antiAlias,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          minimumSize: const Size(64, 54),
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
          shape: pill,
          textStyle: text.labelLarge?.copyWith(fontSize: 16),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          elevation: 0,
          minimumSize: const Size(64, 54),
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
          shape: pill,
          textStyle: text.labelLarge?.copyWith(fontSize: 16),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.primary,
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
          shape: pill,
          side: BorderSide(color: scheme.primary.withValues(alpha: .65), width: 1.4),
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: scheme.primary, shape: pill, textStyle: text.labelLarge),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: scheme.primary,
          backgroundColor: scheme.primaryContainer.withValues(alpha: dark ? .38 : .55),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: scheme.surfaceContainerHigh.withValues(alpha: dark ? .66 : .72),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(PanahTokens.radiusInput),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(PanahTokens.radiusInput),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(PanahTokens.radiusInput),
          borderSide: BorderSide(color: scheme.primary, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(PanahTokens.radiusInput),
          borderSide: BorderSide(color: scheme.error, width: 1.4),
        ),
        labelStyle: TextStyle(color: scheme.onSurfaceVariant, fontWeight: FontWeight.w600),
        prefixIconColor: scheme.primary,
        suffixIconColor: scheme.onSurfaceVariant,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainerHigh.withValues(alpha: dark ? .50 : .58),
        selectedColor: scheme.primaryContainer.withValues(alpha: .88),
        checkmarkColor: scheme.onPrimaryContainer,
        labelStyle: text.labelLarge?.copyWith(color: scheme.onSurface),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: .6)),
        shape: pill,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainer.withValues(alpha: dark ? .78 : .86),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: BorderSide(color: dark ? PanahTokens.glassRimDark : PanahTokens.glassRimLight),
        ),
        titleTextStyle: text.titleLarge?.copyWith(color: scheme.onSurface),
        contentTextStyle: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        // Transparent: the sheet host wraps content in PanahGlassSurface
        // with real backdrop blur.
        backgroundColor: Colors.transparent,
        elevation: 0,
        showDragHandle: true,
        dragHandleColor: scheme.primary.withValues(alpha: .55),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(PanahTokens.radiusSheet)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        // Transparent: hosted in a floating PanahGlassSurface with blur.
        backgroundColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
        indicatorShape: pill,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => text.labelMedium?.copyWith(
            fontWeight: states.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w600,
            color: states.contains(WidgetState.selected) ? scheme.primary : scheme.onSurfaceVariant,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected) ? scheme.primary : scheme.onSurfaceVariant,
          ),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
        indicatorShape: pill,
        selectedIconTheme: IconThemeData(color: scheme.primary),
        unselectedIconTheme: IconThemeData(color: scheme.onSurfaceVariant),
        selectedLabelTextStyle: text.labelLarge?.copyWith(color: scheme.primary),
        unselectedLabelTextStyle: text.labelMedium?.copyWith(color: scheme.onSurfaceVariant),
      ),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
        iconColor: scheme.primary,
        titleTextStyle: text.titleSmall?.copyWith(color: scheme.onSurface),
        subtitleTextStyle: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? scheme.onPrimary : scheme.onSurfaceVariant,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? scheme.primary : scheme.surfaceContainerHighest,
        ),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: scheme.primary,
        thumbColor: scheme.primary,
        inactiveTrackColor: scheme.surfaceContainerHighest,
        overlayColor: scheme.primary.withValues(alpha: .14),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: scheme.surfaceContainerHighest,
        circularTrackColor: scheme.surfaceContainerHighest,
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant.withValues(alpha: .55), thickness: 1, space: 1),
      tabBarTheme: TabBarThemeData(
        labelColor: scheme.primary,
        unselectedLabelColor: scheme.onSurfaceVariant,
        labelStyle: text.labelLarge,
        indicator: UnderlineTabIndicator(borderSide: BorderSide(color: scheme.primary, width: 3)),
        dividerColor: Colors.transparent,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          shape: pill,
          selectedBackgroundColor: scheme.primaryContainer,
          selectedForegroundColor: scheme.onPrimaryContainer,
          foregroundColor: scheme.onSurfaceVariant,
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: (dark ? PanahTokens.nightCardHigh : PanahTokens.nightDeep).withValues(alpha: .92),
        contentTextStyle: text.bodyMedium?.copyWith(color: PanahTokens.onNight),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: scheme.surfaceContainer.withValues(alpha: dark ? .92 : .95),
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        textStyle: text.bodyMedium?.copyWith(color: scheme.onSurface),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(color: PanahTokens.nightDeep, borderRadius: BorderRadius.circular(12)),
        textStyle: text.bodySmall?.copyWith(color: PanahTokens.onNight),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }

  static const _darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: PanahTokens.cyan,
    onPrimary: PanahTokens.navy,
    primaryContainer: Color(0xFF1D3560),
    onPrimaryContainer: Color(0xFFDCE9FA),
    secondary: PanahTokens.blueSoft,
    onSecondary: PanahTokens.navy,
    secondaryContainer: Color(0xFF1B3153),
    onSecondaryContainer: Color(0xFFDCE9FA),
    tertiary: PanahTokens.cyanSoft,
    onTertiary: PanahTokens.navy,
    tertiaryContainer: Color(0xFF173A4A),
    onTertiaryContainer: Color(0xFFCDEFF5),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    errorContainer: Color(0xFF93000A),
    onErrorContainer: Color(0xFFFFDAD6),
    surface: PanahTokens.night,
    onSurface: PanahTokens.onNight,
    onSurfaceVariant: PanahTokens.onNightMuted,
    outline: Color(0xFF5F7CA6),
    outlineVariant: PanahTokens.nightLine,
    shadow: Colors.black,
    scrim: Colors.black,
    inverseSurface: PanahTokens.paper,
    onInverseSurface: PanahTokens.nightDeep,
    inversePrimary: PanahTokens.blueDeep,
    surfaceContainerLowest: Color(0xFF050B16),
    surfaceContainerLow: PanahTokens.nightDeep,
    surfaceContainer: PanahTokens.nightCard,
    surfaceContainerHigh: PanahTokens.nightCardHigh,
    surfaceContainerHighest: Color(0xFF24406B),
  );

  static const _lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: PanahTokens.blueDeep,
    onPrimary: Colors.white,
    primaryContainer: Color(0xFFDCE9FA),
    onPrimaryContainer: Color(0xFF0E1B33),
    secondary: PanahTokens.navy,
    onSecondary: Colors.white,
    secondaryContainer: Color(0xFFE1EBFA),
    onSecondaryContainer: Color(0xFF0E1B33),
    tertiary: PanahTokens.blue,
    onTertiary: Colors.white,
    tertiaryContainer: Color(0xFFDCE9FA),
    onTertiaryContainer: Color(0xFF0E1B33),
    error: PanahTokens.error,
    onError: Colors.white,
    errorContainer: Color(0xFFF9DEDC),
    onErrorContainer: Color(0xFF410E0B),
    surface: PanahTokens.paper,
    onSurface: PanahTokens.onPaper,
    onSurfaceVariant: PanahTokens.onPaperMuted,
    outline: Color(0xFF7288A8),
    outlineVariant: PanahTokens.paperLine,
    shadow: Color(0xFF0E1B33),
    scrim: Color(0xFF0E1B33),
    inverseSurface: PanahTokens.nightDeep,
    onInverseSurface: PanahTokens.onNight,
    inversePrimary: PanahTokens.cyan,
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: Color(0xFFEAF1FC),
    surfaceContainer: PanahTokens.paperCard,
    surfaceContainerHigh: Color(0xFFE3EDFB),
    surfaceContainerHighest: Color(0xFFD3E0F2),
  );

  CupertinoThemeData cupertinoThemeData(bool sysDark, ColorScheme? lightColorScheme, ColorScheme? darkColorScheme) {
    final bool isDark = switch (mode) {
      AppThemeMode.system => sysDark,
      AppThemeMode.light => false,
      AppThemeMode.dark => true,
      AppThemeMode.black => true,
    };
    final def = CupertinoThemeData(
      brightness: isDark ? Brightness.dark : Brightness.light,
      primaryColor: isDark ? PanahTokens.cyan : PanahTokens.blueDeep,
      scaffoldBackgroundColor: isDark ? PanahTokens.night : PanahTokens.paper,
      barBackgroundColor: isDark ? PanahTokens.nightCard : Colors.white,
    );
    TextStyle withFonts(TextStyle style) =>
        style.copyWith(fontFamily: fontFamily, fontFamilyFallback: fontFamilyFallback);
    final defaultMaterialTheme = isDark ? darkTheme(darkColorScheme) : lightTheme(lightColorScheme);
    return MaterialBasedCupertinoThemeData(
      materialTheme: defaultMaterialTheme.copyWith(
        cupertinoOverrideTheme: def.copyWith(
          textTheme: CupertinoTextThemeData(
            textStyle: withFonts(def.textTheme.textStyle),
            actionTextStyle: withFonts(def.textTheme.actionTextStyle),
            navActionTextStyle: withFonts(def.textTheme.navActionTextStyle),
            navTitleTextStyle: withFonts(def.textTheme.navTitleTextStyle),
            navLargeTitleTextStyle: withFonts(def.textTheme.navLargeTitleTextStyle),
            pickerTextStyle: withFonts(def.textTheme.pickerTextStyle),
            dateTimePickerTextStyle: withFonts(def.textTheme.dateTimePickerTextStyle),
            tabLabelTextStyle: withFonts(def.textTheme.tabLabelTextStyle),
          ).copyWith(),
          barBackgroundColor: def.barBackgroundColor,
          scaffoldBackgroundColor: def.scaffoldBackgroundColor,
        ),
      ),
    );
  }
}
