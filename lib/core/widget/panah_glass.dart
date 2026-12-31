import 'dart:ui' as ui;

import 'package:hiddify/core/theme/theme_extensions.dart';
import 'package:material_ui/material_ui.dart';

/// PanahGozar materials, corrected to Apple's Human Interface Guidelines
/// (Materials / Liquid Glass, WWDC25 "Meet Liquid Glass").
///
/// Apple splits the UI into two layers and so do we:
///
///  * **Content layer** — server rows, settings rows, subscription and
///    stats cards, profile rows, the login card. These use *standard
///    materials* ([PanahStandardSurface], [PanahGlassSurface.rowDecoration]):
///    navy fills with a hairline separator, no backdrop blur, no glass
///    rim, no specular highlight. HIG: "Don't use Liquid Glass in the
///    content layer."
///  * **Functional layer** — controls and navigation floating above the
///    content: the bottom navigation bar, the desktop rail, bottom
///    sheets, dialogs, menus, the connect button, the status pill and
///    the best-server chip. Only these get real Liquid Glass
///    ([PanahGlassSurface]): a genuine [BackdropFilter] (blur +
///    saturation/luminosity adjustment, the *regular* variant — the
///    clear variant is never mixed in), edge lensing, a specular top
///    highlight and an adaptive shadow. Glass has no inherent colour;
///    it picks up the night road behind it, so the fill stays neutral
///    and symbols/text on it are monochromatic. [PanahGlassSurface.tint]
///    is reserved for the one primary action / selected state, per HIG
///    "tint sparingly".
///
/// No glass-on-glass: chips and pills sitting on a sheet, dialog or the
/// navigation bar use translucent fills, never a second backdrop filter.
///
/// Accessibility: with Increase Contrast the glass turns near-opaque
/// with a contrasting border; with Reduce Motion (Flutter's
/// `disableAnimations`) the interactive flex/illumination is disabled.
/// Flutter exposes no Reduce Transparency flag, so the regular variant
/// is already frosty enough to keep text legible over the road.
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
    this.large = false,
  });

  final Widget child;
  final BorderRadius? borderRadius;

  /// Real backdrop blur. Functional-layer surfaces only.
  final bool blur;

  /// Blur strength; defaults to [PanahTokens.glassBlurSigma].
  final double? sigma;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;

  /// Tint for the ONE primary action / selected state on this surface
  /// (HIG: tint sparingly, on the background, never on the glyph).
  /// Null everywhere else: glass is colourless and picks up the road.
  final Color? tint;

  /// Larger glass (sheets, dialogs, sidebar) is frostier and more
  /// opaque than small glass (nav bar, pills), with a deeper shadow —
  /// Apple's size adaptivity.
  final bool large;

  /// The regular-variant filter: blur, then saturation + a slight
  /// luminosity lift so the road glows instead of going grey.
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
    final highContrast = MediaQuery.highContrastOf(context);
    final radius = borderRadius ?? BorderRadius.circular(PanahTokens.radiusCard);
    // Regular variant: frosty enough for text. Large surfaces sit more
    // opaque; Increase Contrast goes near-opaque with a hard border.
    final fillAlpha = highContrast ? .96 : (large ? .78 : .58);
    final base = dark ? PanahTokens.nightCard : PanahTokens.paper;

    final content = Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  // Neutral sheen only — no brand tint unless this is
                  // the primary action (tint != null).
                  Colors.white.withValues(alpha: dark ? .10 : .42),
                  if (tint != null) tint!.withValues(alpha: .55),
                  base.withValues(alpha: tint != null ? fillAlpha * .55 : fillAlpha),
                ],
                stops: tint != null ? const [0, .45, 1] : const [0, 1],
              ),
            ),
          ),
        ),
        // Specular highlight from the top light.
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
        // Edge lensing: bright refraction rim, strongest at the top.
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(
                  color: highContrast
                      ? (dark ? Colors.white : PanahTokens.navy)
                      : (dark ? PanahTokens.glassRimDark : PanahTokens.glassRimLight),
                  width: highContrast ? 1.6 : 1.1,
                ),
              ),
            ),
          ),
        ),
      ],
    );

    Widget surface = ClipRRect(
      borderRadius: radius,
      child: blur && !highContrast
          ? BackdropFilter(filter: filter(context, sigma: sigma ?? (large ? 24 : null)), child: content)
          : content,
    );
    // Adaptive shadow: deeper for larger glass.
    surface = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? (large ? .45 : .35) : .12),
            blurRadius: large ? 36 : 24,
            offset: Offset(0, large ? 14 : 10),
          ),
        ],
      ),
      child: surface,
    );
    if (margin != null) surface = Padding(padding: margin!, child: surface);
    return RepaintBoundary(child: surface);
  }

  /// Standard-material decoration for content-layer rows (server list,
  /// settings rows). HIG: content uses standard materials, never glass —
  /// a solid navy fill, a hairline separator, no blur, no rim, no sheen.
  /// The selected row takes a blue standard fill (meaningful state, not
  /// decoration).
  static BoxDecoration rowDecoration(
    BuildContext context, {
    BorderRadius? borderRadius,
    bool selected = false,
  }) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    return BoxDecoration(
      borderRadius: borderRadius ?? BorderRadius.circular(22),
      color: selected
          ? scheme.primaryContainer
          : (dark ? PanahTokens.nightCard : PanahTokens.paperCard),
      border: Border.all(
        color: selected ? scheme.primary.withValues(alpha: .55) : scheme.outlineVariant,
        width: 1,
      ),
    );
  }
}

/// A content-layer card in a standard material: solid navy fill,
/// hairline border, soft shadow. No backdrop blur — the night road
/// stays behind it, it does not shine through it.
class PanahStandardSurface extends StatelessWidget {
  const PanahStandardSurface({
    super.key,
    required this.child,
    this.borderRadius,
    this.padding,
    this.margin,
  });

  final Widget child;
  final BorderRadius? borderRadius;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final radius = borderRadius ?? BorderRadius.circular(PanahTokens.radiusCard);
    Widget surface = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        color: dark ? PanahTokens.nightCard : PanahTokens.paperCard,
        border: Border.all(color: scheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? .28 : .08),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: padding != null ? Padding(padding: padding!, child: child) : child,
      ),
    );
    if (margin != null) surface = Padding(padding: margin!, child: surface);
    return surface;
  }
}

/// Icon container for the content layer: a standard-material fill with
/// a monochromatic rounded icon. Never glass (no glass-on-glass), the
/// accent colour is meaningful state only.
class PanahIconBadge extends StatelessWidget {
  const PanahIconBadge(this.icon, {super.key, this.size = 44, this.accent = false});

  final IconData icon;
  final double size;

  /// Blue standard fill for the row's primary/selected meaning.
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: accent ? scheme.primaryContainer : scheme.surfaceContainerHighest,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16), bottom: Radius.circular(10)),
      ),
      child: Icon(icon, size: size * .52, color: accent ? scheme.onPrimaryContainer : scheme.onSurfaceVariant),
    );
  }
}

/// Interactive Liquid Glass behaviour (HIG): on press the glass flexes
/// (a small gel-like scale) and illuminates from the touch point, then
/// springs back. Disabled under Reduce Motion. Uses a [Listener] so it
/// never steals taps from the control inside.
class PanahInteractiveGlass extends StatefulWidget {
  const PanahInteractiveGlass({super.key, required this.child, this.borderRadius});

  final Widget child;
  final BorderRadius? borderRadius;

  @override
  State<PanahInteractiveGlass> createState() => _PanahInteractiveGlassState();
}

class _PanahInteractiveGlassState extends State<PanahInteractiveGlass> {
  bool _pressed = false;
  Offset? _touch;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final radius = widget.borderRadius ?? BorderRadius.circular(30);
    return Listener(
      onPointerDown: (e) => setState(() {
        _pressed = true;
        _touch = e.localPosition;
      }),
      onPointerUp: (_) => setState(() => _pressed = false),
      onPointerCancel: (_) => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed && !reduceMotion ? .97 : 1,
        duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 180),
        curve: Curves.easeOutBack,
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            widget.child,
            if (_pressed && _touch != null)
              Positioned.fill(
                child: IgnorePointer(
                  child: ClipRRect(
                    borderRadius: radius,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final size = constraints.biggest;
                        final alignment = Alignment(
                          size.width == 0 ? 0 : (_touch!.dx / size.width) * 2 - 1,
                          size.height == 0 ? 0 : (_touch!.dy / size.height) * 2 - 1,
                        );
                        return DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: RadialGradient(
                              center: alignment,
                              radius: .9,
                              colors: [Colors.white.withValues(alpha: .22), Colors.transparent],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Scroll edge effect (HIG): content dissolves under the floating
/// navigation bar instead of colliding with it. A short backdrop-blur
/// strip whose navy gradient fades out, placed above the content and
/// below the bar. Pointer-transparent.
class PanahScrollEdge extends StatelessWidget {
  const PanahScrollEdge({super.key, this.height = 96});

  final double height;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (MediaQuery.highContrastOf(context)) return const SizedBox.shrink();
    return IgnorePointer(
      child: SizedBox(
        height: height,
        child: ClipRect(
          child: BackdropFilter(
            filter: PanahGlassSurface.filter(context, sigma: 10),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    (dark ? PanahTokens.night : PanahTokens.paper).withValues(alpha: .55),
                    (dark ? PanahTokens.night : PanahTokens.paper).withValues(alpha: .92),
                  ],
                  stops: const [0, .55, 1],
                ),
              ),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
  }
}

/// Frosted backdrop behind a dialog (functional layer): the page is
/// blurred and dimmed so the dialog — itself large glass — separates
/// from the content. Not for content lists.
class PanahGlassBackdrop extends StatelessWidget {
  const PanahGlassBackdrop({super.key, this.sigma = 12});

  final double sigma;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.highContrastOf(context)) {
      return const ColoredBox(color: Color(0xCC000000));
    }
    return IgnorePointer(
      child: BackdropFilter(
        filter: PanahGlassSurface.filter(context, sigma: sigma),
        child: ColoredBox(color: Colors.black.withValues(alpha: .18)),
      ),
    );
  }
}
