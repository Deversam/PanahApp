import 'dart:ui' as ui;

import 'package:hiddify/core/theme/theme_extensions.dart';
import 'package:material_ui/material_ui.dart';

/// PanahGozar Liquid Glass — real glass over the night road.
///
/// Every surface is a genuine [BackdropFilter]: the night-road backdrop
/// behind it is blurred, saturated and lifted (the iOS liquid-glass
/// recipe), then a translucent navy/blue/cyan tint, a specular highlight
/// and a bright refraction rim are laid over the frosted backdrop. No
/// flat gradient pretending to be glass.
///
/// Performance discipline (weak phones): moderate sigma, one filter per
/// surface, [RepaintBoundary] + [ClipRRect] around each, never nested
/// backdrop filters. Long scrolling lists do NOT get a filter per row;
/// they sit on one shared [PanahGlassBackdrop] for the whole screen and
/// their rows are translucent ([rowDecoration]), so the blurred road
/// shows through every row at the cost of a single blur.
class PanahGlassSurface extends StatelessWidget {
  const PanahGlassSurface({
    super.key,
    required this.child,
    this.borderRadius,
    this.blur = true,
    this.sigma,
    this.padding,
    this.margin,
    this.tint,
  });

  final Widget child;
  final BorderRadius? borderRadius;

  /// Real backdrop blur. On by default; only turn off where a shared
  /// [PanahGlassBackdrop] already blurs behind this surface.
  final bool blur;

  /// Blur strength; defaults to [PanahTokens.glassBlurSigma].
  final double? sigma;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;

  /// Optional tint mixed into the fill (e.g. blue for a selected state).
  final Color? tint;

  /// The liquid-glass filter: blur, then saturation + a slight lift, so
  /// colours behind the glass glow instead of going grey.
  static ui.ImageFilter filter(BuildContext context, {double? sigma}) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final s = sigma ?? PanahTokens.glassBlurSigma;
    return ui.ImageFilter.compose(
      outer: ui.ColorFilter.matrix(_saturationMatrix(dark ? 1.45 : 1.25, dark ? 5 : 2)),
      inner: ui.ImageFilter.blur(sigmaX: s, sigmaY: s),
    );
  }

  static List<double> _saturationMatrix(double saturation, double lift) {
    const lr = 0.2126, lg = 0.7152, lb = 0.0722;
    final inv = 1 - saturation;
    return [
      inv * lr + saturation, inv * lg, inv * lb, 0, lift,
      inv * lr, inv * lg + saturation, inv * lb, 0, lift,
      inv * lr, inv * lg, inv * lb + saturation, 0, lift,
      0, 0, 0, 1, 0,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final radius = borderRadius ?? BorderRadius.circular(PanahTokens.radiusCard);

    final content = Stack(
      // Passthrough so sheet children (DraggableScrollableSheet) keep the
      // exact constraints the modal host gave them.
      fit: StackFit.passthrough,
      children: [
        // Translucent tint over the frosted backdrop: light at the top,
        // deeper navy (or paper) at the bottom. Kept sheer enough that
        // the blurred road, arch glow and stars stay visible through it.
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: dark
                    ? [
                        Colors.white.withValues(alpha: .10),
                        (tint ?? PanahTokens.cyan).withValues(alpha: .10),
                        PanahTokens.nightCard.withValues(alpha: .58),
                      ]
                    : [
                        Colors.white.withValues(alpha: .48),
                        (tint ?? PanahTokens.blue).withValues(alpha: .08),
                        PanahTokens.paper.withValues(alpha: .55),
                      ],
                stops: const [0, .45, 1],
              ),
            ),
          ),
        ),
        // Specular highlight: light catching the top edge of the glass,
        // falling off diagonally like a real reflection.
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.center,
                  colors: [
                    dark ? PanahTokens.glassHighlightDark : PanahTokens.glassHighlightLight,
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ),
        if (padding != null) Padding(padding: padding!, child: child) else child,
        // Bright refraction rim all round.
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(
                  color: dark ? PanahTokens.glassRimDark : PanahTokens.glassRimLight,
                  width: 1.1,
                ),
              ),
            ),
          ),
        ),
      ],
    );

    Widget surface = ClipRRect(
      borderRadius: radius,
      child: blur ? BackdropFilter(filter: filter(context, sigma: sigma), child: content) : content,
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

  /// Translucent row decoration for scrolling lists. The rows themselves
  /// carry no filter; one shared [PanahGlassBackdrop] behind the list
  /// blurs the night road once and it shows through every row.
  static BoxDecoration rowDecoration(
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
                scheme.primaryContainer.withValues(alpha: dark ? .72 : .80),
                scheme.primaryContainer.withValues(alpha: dark ? .52 : .62),
              ]
            : dark
            ? [Colors.white.withValues(alpha: .09), PanahTokens.nightCard.withValues(alpha: .46)]
            : [Colors.white.withValues(alpha: .52), PanahTokens.paper.withValues(alpha: .58)],
      ),
      border: Border.all(
        color: dark ? PanahTokens.glassRimDark : PanahTokens.glassRimLight,
        width: 1,
      ),
    );
  }
}

/// One shared frosted backdrop for a whole screen/section: place it
/// behind a scrolling list (inside a [Stack], [Positioned.fill]) and
/// every translucent row above it reads as real glass, at the cost of a
/// single backdrop blur for the screen instead of one per row.
class PanahGlassBackdrop extends StatelessWidget {
  const PanahGlassBackdrop({super.key, this.sigma = 14});

  final double sigma;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: BackdropFilter(
        filter: PanahGlassSurface.filter(context, sigma: sigma),
        child: const SizedBox.expand(),
      ),
    );
  }
}
