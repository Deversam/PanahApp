import 'dart:ui' as ui;

import 'package:hiddify/core/theme/theme_extensions.dart';
import 'package:material_ui/material_ui.dart';

/// PanahGozar classic chic glass — frosted translucent panels over the
/// night road. Real [BackdropFilter] blur (moderate sigma) with a
/// strong saturation (no brightness lift — that washed panels gray),
/// navy/blue translucency (never a white/gray wash), a 1px bright rim,
/// a soft shadow, rounded corners and a slight top sheen. Consistent
/// everywhere: cards, navigation, sheets, dialogs, login, rows and the
/// connect button.
///
/// Performance (weak phones): one filter per surface, [RepaintBoundary]
/// + [ClipRRect], never nested; long lists share ONE
/// [PanahGlassBackdrop] behind the whole list and their rows are
/// translucent ([rowDecoration]) instead of a filter per row.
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
  final bool blur;
  final double? sigma;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;

  /// Optional colour mixed into the fill (selected / primary states).
  final Color? tint;

  static ui.ImageFilter filter(BuildContext context, {double? sigma}) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final s = sigma ?? PanahTokens.glassBlurSigma;
    return ui.ImageFilter.compose(
      outer: ui.ColorFilter.matrix(_saturationMatrix(dark ? 1.75 : 1.35, 0)),
      inner: ui.ImageFilter.blur(sigmaX: s, sigmaY: s),
    );
  }

  static List<double> _saturationMatrix(double saturation, double lift) {
    const lr = 0.2126, lg = 0.7152, lb = 0.0722;
    final inv = 1 - saturation;
    return [
      inv * lr + saturation,
      inv * lg,
      inv * lb,
      0,
      lift,
      inv * lr,
      inv * lg + saturation,
      inv * lb,
      0,
      lift,
      inv * lr,
      inv * lg,
      inv * lb + saturation,
      0,
      lift,
      0,
      0,
      0,
      1,
      0,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final radius = borderRadius ?? BorderRadius.circular(PanahTokens.radiusCard);
    final content = Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: dark
                    ? [
                        PanahTokens.blue.withValues(alpha: .20),
                        (tint ?? PanahTokens.cyan).withValues(alpha: .06),
                        PanahTokens.navy.withValues(alpha: .48),
                      ]
                    : [
                        Colors.white.withValues(alpha: .34),
                        (tint ?? PanahTokens.blue).withValues(alpha: .14),
                        PanahTokens.paper.withValues(alpha: .40),
                      ],
                stops: const [0, .45, 1],
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.center,
                  colors: [dark ? PanahTokens.glassHighlightDark : PanahTokens.glassHighlightLight, Colors.transparent],
                ),
              ),
            ),
          ),
        ),
        if (padding != null) Padding(padding: padding!, child: child) else child,
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(color: dark ? PanahTokens.glassRimDark : PanahTokens.glassRimLight, width: 1),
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
              filter: filter(context, sigma: sigma),
              child: content,
            )
          : content,
    );
    surface = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? .32 : .12),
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

  /// Translucent row for scrolling lists over one shared
  /// [PanahGlassBackdrop]: frosted fill, bright rim, no own filter.
  static BoxDecoration rowDecoration(BuildContext context, {BorderRadius? borderRadius, bool selected = false}) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    return BoxDecoration(
      borderRadius: borderRadius ?? BorderRadius.circular(22),
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: selected
            ? [
                scheme.primaryContainer.withValues(alpha: dark ? .74 : .82),
                scheme.primaryContainer.withValues(alpha: dark ? .54 : .64),
              ]
            : dark
            ? [PanahTokens.blue.withValues(alpha: .16), PanahTokens.navy.withValues(alpha: .44)]
            : [Colors.white.withValues(alpha: .36), PanahTokens.paper.withValues(alpha: .42)],
      ),
      border: Border.all(color: dark ? PanahTokens.glassRimDark : PanahTokens.glassRimLight, width: 1),
    );
  }
}

/// Icon container: frosted standard fill with a rounded icon, used in
/// settings/server/subscription rows so nothing is bare text.
class PanahIconBadge extends StatelessWidget {
  const PanahIconBadge(this.icon, {super.key, this.size = 44, this.accent = false});

  final IconData icon;
  final double size;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: accent ? scheme.primaryContainer.withValues(alpha: .85) : PanahTokens.blue.withValues(alpha: .28),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16), bottom: Radius.circular(10)),
        border: Border.all(color: PanahTokens.cyanSoft.withValues(alpha: .45)),
      ),
      child: Icon(icon, size: size * .52, color: accent ? scheme.onPrimaryContainer : scheme.onSurfaceVariant),
    );
  }
}

/// One shared frosted backdrop for a whole screen/list: place behind a
/// scrolling list and every translucent row reads as glass at the cost
/// of a single blur. Also frosts the page behind dialogs.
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
