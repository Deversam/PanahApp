import 'package:material_ui/material_ui.dart';

/// PanahGozar design tokens — «گذرگاه / جاده شبانه» (night road / gateway),
/// in the logo kit's colours: midnight navy #0E1B33, cool blue #2F5FD0 and
/// cyan #4FB6C8 (cyan is an accent on navy only, per the kit). Every screen
/// reads these through the theme; nothing keeps an upstream palette.
abstract final class PanahTokens {
  // Night surfaces (navy family; nightDeep is the kit navy itself)
  static const night = Color(0xFF081120);
  static const nightDeep = Color(0xFF0E1B33);
  static const nightCard = Color(0xFF14263F);
  static const nightCardHigh = Color(0xFF1B3153);
  static const nightLine = Color(0xFF2A4470);

  // Brand (logo kit)
  static const navy = Color(0xFF0E1B33);
  static const blue = Color(0xFF2F5FD0);
  static const blueDeep = Color(0xFF2450B4);
  static const blueDark = Color(0xFF1D4396);
  static const blueSoft = Color(0xFF7FA6E8);
  static const cyan = Color(0xFF4FB6C8);
  static const cyanSoft = Color(0xFF8FD3DE);

  // Text on night
  static const onNight = Color(0xFFF2F7FF);
  static const onNightMuted = Color(0xFFB9C9E2);

  // Light surfaces (pale blue paper, same navy/blue)
  static const paper = Color(0xFFF4F8FF);
  static const paperCard = Color(0xFFFFFFFF);
  static const paperLine = Color(0xFFD3E0F2);
  static const onPaper = Color(0xFF0E1B33);
  static const onPaperMuted = Color(0xFF43597A);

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
  static const glassBlurSigma = 18.0;
  static const glassRimDark = Color(0x73FFFFFF); // white 45%
  static const glassRimLight = Color(0xB3FFFFFF); // white 70%
  static const glassHighlightDark = Color(0x24FFFFFF); // white 14%
  static const glassHighlightLight = Color(0x8CFFFFFF); // white 55%
}

class ConnectionButtonTheme extends ThemeExtension<ConnectionButtonTheme> {
  const ConnectionButtonTheme({this.idleColor, this.connectedColor});

  final Color? idleColor;
  final Color? connectedColor;

  static const ConnectionButtonTheme light = ConnectionButtonTheme(
    idleColor: PanahTokens.blueDark,
    connectedColor: PanahTokens.blue,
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
