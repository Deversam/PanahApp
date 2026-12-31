import 'dart:ui' as ui;

import 'package:hiddify/core/theme/theme_extensions.dart';
import 'package:material_ui/material_ui.dart';

/// PanahGozar Liquid Glass — a light glass layer over the night road.
///
/// Translucent gradient fill, a specular highlight falling from the top
/// edge, a bright rim and a soft shadow: the refraction feel comes from
/// layered gradients, not from heavy effects. [blur] turns on a real
/// [BackdropFilter] and is only for a few static surfaces (bottom
/// navigation, bottom sheets, the login card). Scrolling lists and
/// animated areas must use the default fake glass (gradient only), so
/// weak phones never pay a per-frame blur.
class PanahGlassSurface extends StatelessWidget {
  const PanahGlassSurface({
    super.key,
    required this.child,
    this.borderRadius,
    this.blur = false,
    this.padding,
    this.margin,
    this.tint,
  });

  final Widget child;
  final BorderRadius? borderRadius;

  /// Real backdrop blur. Static surfaces only — never inside a list.
  final bool blur;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;

  /// Optional tint mixed into the fill (e.g. emerald for a selected state).
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final radius = borderRadius ?? BorderRadius.circular(PanahTokens.radiusCard);

    final content = Stack(
      // Passthrough so sheet children (DraggableScrollableSheet) keep the
      // exact constraints the modal host gave them.
      fit: StackFit.passthrough,
      children: [
        // Translucent fill: lighter at the top, deeper at the bottom, so
        // the night road (or cream dawn) shows through like real glass.
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: dark
                    ? [
                        Colors.white.withValues(alpha: .06),
                        (tint ?? PanahTokens.mint).withValues(alpha: .07),
                        PanahTokens.nightCard.withValues(alpha: .72),
                      ]
                    : [
                        Colors.white.withValues(alpha: .62),
                        (tint ?? PanahTokens.mint).withValues(alpha: .10),
                        PanahTokens.cream.withValues(alpha: .78),
                      ],
                stops: const [0, .45, 1],
              ),
            ),
          ),
        ),
        // Specular highlight: light catching the top edge of the glass.
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.center,
                  colors: [
                    (dark ? PanahTokens.glassHighlightDark : PanahTokens.glassHighlightLight),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ),
        if (padding != null) Padding(padding: padding!, child: child) else child,
        // Bright rim all round; the top edge reads brightest against the
        // highlight above it.
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(
                  color: dark ? PanahTokens.glassRimDark : PanahTokens.glassRimLight,
                  width: 1,
                ),
              ),
            ),
          ),
        ),
      ],
    );

    Widget surface = ClipRRect(
      borderRadius: radius,
      child: blur
          ? BackdropFilter(
              filter: ui.ImageFilter.blur(
                sigmaX: PanahTokens.glassBlurSigma,
                sigmaY: PanahTokens.glassBlurSigma,
              ),
              child: content,
            )
          : content,
    );
    // Soft shadow under the glass; kept outside the clip.
    surface = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? .35 : .12),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: surface,
    );
    if (margin != null) surface = Padding(padding: margin!, child: surface);
    return RepaintBoundary(child: surface);
  }

  /// Fake-glass decoration for list rows and other scrolling surfaces:
  /// the same gradient + rim, zero blur cost.
  static BoxDecoration fakeDecoration(
    BuildContext context, {
    BorderRadius? borderRadius,
    bool selected = false,
  }) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    return BoxDecoration(
      borderRadius: borderRadius ?? BorderRadius.circular(22),
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: selected
            ? [
                scheme.primaryContainer.withValues(alpha: dark ? .88 : .92),
                scheme.primaryContainer.withValues(alpha: dark ? .68 : .78),
              ]
            : dark
            ? [Colors.white.withValues(alpha: .08), PanahTokens.nightCard.withValues(alpha: .62)]
            : [Colors.white.withValues(alpha: .66), PanahTokens.cream.withValues(alpha: .72)],
      ),
      border: Border.all(
        color: dark ? PanahTokens.glassRimDark : PanahTokens.glassRimLight,
        width: 1,
      ),
    );
  }
}
