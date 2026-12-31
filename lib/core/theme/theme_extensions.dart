import 'package:material_ui/material_ui.dart';

/// PanahGozar design tokens — «گذرگاه / جاده شبانه» (night road / gateway).
/// One identity for the whole app: deep night green, emerald, mint and the
/// lime road-line from the approved glossy P icon. Every screen reads these
/// through the theme; nothing keeps an upstream palette of its own.
abstract final class PanahTokens {
  // Night surfaces
  static const night = Color(0xFF03150F);
  static const nightDeep = Color(0xFF06231A);
  static const nightCard = Color(0xFF0A2E22);
  static const nightCardHigh = Color(0xFF0E3B2C);
  static const nightLine = Color(0xFF1D4A3A);

  // Brand
  static const emerald = Color(0xFF0E9F6E);
  static const emeraldDeep = Color(0xFF0B7A55);
  static const emeraldDark = Color(0xFF0B6B4F);
  static const mint = Color(0xFF34D399);
  static const mintSoft = Color(0xFF6EE7B7);
  static const lime = Color(0xFFA3E635);

  // Text on night
  static const onNight = Color(0xFFECFDF5);
  static const onNightMuted = Color(0xFFA7C4B8);

  // Light surfaces (cream road at dawn, same greens)
  static const cream = Color(0xFFF2FBF6);
  static const creamCard = Color(0xFFFFFFFF);
  static const creamLine = Color(0xFFCDEEDD);
  static const onCream = Color(0xFF06231A);
  static const onCreamMuted = Color(0xFF3D5C50);

  static const amber = Color(0xFFE3A63A);
  static const error = Color(0xFFB3261E);

  // Shape language: gateway arches and pills, never sharp upstream corners.
  static const radiusCard = 26.0;
  static const radiusSheet = 32.0;
  static const radiusInput = 18.0;
  static const radiusChip = 999.0;

  // Liquid Glass layer (light, tasteful): translucent fills over the night
  // road, a specular top highlight and a bright rim. Real backdrop blur is
  // reserved for a few static surfaces (nav, sheets, login card); scrolling
  // lists use the same gradient without blur so weak phones stay smooth.
  static const glassBlurSigma = 16.0;
  static const glassRimDark = Color(0x59FFFFFF); // white 35%
  static const glassRimLight = Color(0xB3FFFFFF); // white 70%
  static const glassHighlightDark = Color(0x14FFFFFF); // white 8%
  static const glassHighlightLight = Color(0x8CFFFFFF); // white 55%
}

class ConnectionButtonTheme extends ThemeExtension<ConnectionButtonTheme> {
  const ConnectionButtonTheme({this.idleColor, this.connectedColor});

  final Color? idleColor;
  final Color? connectedColor;

  static const ConnectionButtonTheme light = ConnectionButtonTheme(
    idleColor: PanahTokens.emeraldDark,
    connectedColor: PanahTokens.emeraldDeep,
  );

  @override
  ThemeExtension<ConnectionButtonTheme> copyWith({Color? idleColor, Color? connectedColor}) => ConnectionButtonTheme(
    idleColor: idleColor ?? this.idleColor,
    connectedColor: connectedColor ?? this.connectedColor,
  );

  @override
  ThemeExtension<ConnectionButtonTheme> lerp(covariant ThemeExtension<ConnectionButtonTheme>? other, double t) {
    if (other is! ConnectionButtonTheme) {
      return this;
    }
    return ConnectionButtonTheme(
      idleColor: Color.lerp(idleColor, other.idleColor, t),
      connectedColor: Color.lerp(connectedColor, other.connectedColor, t),
    );
  }
}
