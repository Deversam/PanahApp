import 'dart:math' as math;

import 'package:hiddify/core/theme/theme_extensions.dart';
import 'package:material_ui/material_ui.dart';

/// PanahGozar «جاده شبانه» backdrop: a night sky, a gateway-arch glow and a
/// road running to the horizon with a cyan centre line. Painted, not an
/// upstream image (the old world-map / mascot art is gone from the UI).
/// Static by design — it sits behind content in its own repaint boundary.
class PanahNightRoadBackground extends StatelessWidget {
  const PanahNightRoadBackground({super.key, this.child, this.road = true});

  final Widget? child;

  /// Draw the perspective road at the bottom (home / login / intro).
  final bool road;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(child: CustomPaint(painter: _NightRoadPainter(dark: dark, road: road))),
        ?child,
      ],
    );
  }
}

class _NightRoadPainter extends CustomPainter {
  const _NightRoadPainter({required this.dark, required this.road});

  final bool dark;
  final bool road;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? const [Color(0xFF16294A), PanahTokens.nightDeep, PanahTokens.night]
              : const [Color(0xFFEAF1FC), Color(0xFFDCE9FA), PanahTokens.paper],
          stops: const [0, .55, 1],
        ).createShader(rect),
    );

    // Gateway-arch glow behind where the connect button / card sits.
    final archCenter = Offset(size.width / 2, size.height * .38);
    final archRadius = math.min(size.width, size.height) * .42;
    canvas.drawCircle(
      archCenter,
      archRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            (dark ? PanahTokens.blue : PanahTokens.blueSoft).withValues(alpha: dark ? .30 : .35),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: archCenter, radius: archRadius)),
    );
    // Two thin arch rings — the «گذرگاه» frame.
    for (final (scale, alpha) in [(.78, .20), (.95, .10)]) {
      canvas.drawArc(
        Rect.fromCircle(center: archCenter, radius: archRadius * scale),
        math.pi,
        math.pi,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = (dark ? PanahTokens.cyanSoft : PanahTokens.blueDeep).withValues(alpha: alpha),
      );
    }

    if (dark) {
      // Stars: fixed pseudo-random points, brighter near the top.
      final star = Paint()..color = Colors.white;
      for (var i = 0; i < 90; i++) {
        final x = _hash(i, 7) * size.width;
        final y = _hash(i, 13) * size.height * .62;
        final r = .6 + _hash(i, 21) * 1.3;
        star.color = Colors.white.withValues(alpha: .12 + _hash(i, 31) * .5 * (1 - y / size.height));
        canvas.drawCircle(Offset(x, y), r, star);
      }
    }

    if (!road) return;
    // The road: a trapezoid to a vanishing point under the arch, cyan dashes
    // on navy, blue dashes on paper (cyan is a navy-only accent).
    final horizon = size.height * .72;
    final vanish = Offset(size.width / 2, horizon);
    final roadPath = Path()
      ..moveTo(vanish.dx - size.width * .035, horizon)
      ..lineTo(vanish.dx + size.width * .035, horizon)
      ..lineTo(size.width * .92, size.height)
      ..lineTo(size.width * .08, size.height)
      ..close();
    canvas.drawPath(
      roadPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? [PanahTokens.nightCard.withValues(alpha: .25), const Color(0xFF0A1526)]
              : [Colors.white.withValues(alpha: .35), const Color(0xFFC9DDF5)],
        ).createShader(rect),
    );
    // Edge lines converging to the arch.
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = (dark ? PanahTokens.cyan : PanahTokens.blueDeep).withValues(alpha: dark ? .5 : .45);
    canvas.drawLine(Offset(size.width * .08, size.height), Offset(vanish.dx - size.width * .035, horizon), edge);
    canvas.drawLine(Offset(size.width * .92, size.height), Offset(vanish.dx + size.width * .035, horizon), edge);
    // Centre dashes, growing towards the viewer.
    for (var i = 0; i < 6; i++) {
      final t0 = i / 6;
      final t1 = t0 + .055;
      double yAt(double t) => horizon + (size.height - horizon) * t * t;
      canvas.drawLine(
        Offset(vanish.dx, yAt(t0)),
        Offset(vanish.dx, yAt(t1)),
        Paint()
          ..strokeWidth = 2 + 7 * t0
          ..strokeCap = StrokeCap.round
          ..color = (dark ? PanahTokens.cyan : PanahTokens.blue).withValues(alpha: dark ? .85 : .9),
      );
    }
  }

  static double _hash(int i, int seed) {
    final v = math.sin(i * 12.9898 + seed * 78.233) * 43758.5453;
    return v - v.floorToDouble();
  }

  @override
  bool shouldRepaint(_NightRoadPainter old) => old.dark != dark || old.road != road;
}
