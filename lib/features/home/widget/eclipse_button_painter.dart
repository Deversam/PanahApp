import 'dart:math' as math;

import 'package:hiddify/core/theme/theme_extensions.dart';
import 'package:hiddify/core/widget/panah_mark.dart';
import 'package:material_ui/material_ui.dart';

/// What the connect button shows. Each look animates on its own clock, [EclipseFrame.since].
/// (Class names keep the old internal API; the drawing is PanahGozar's own.)
enum EclipseLook { idle, starting, waiting, connected, stopping, error }

/// One moment of the button: its look, the look before it, and how long ago each clock started.
class EclipseFrame {
  const EclipseFrame({
    required this.look,
    required this.previous,
    required this.since,
    required this.time,
    required this.color,
    required this.previousColor,
  });

  final EclipseLook look;
  final EclipseLook previous;

  /// Seconds since [look] began.
  final double since;

  /// Seconds the button's motion has run: a clock that stops while the button
  /// stands still, so what it shows then is the moment it stopped at.
  final double time;

  final Color color;
  final Color previousColor;

  /// The mark's colour, eased from the look before.
  Color get logoColor => Color.lerp(previousColor, color, _easeInOut(since / .45))!;
}

/// How much is flowing, each from 0 to 1 on a log scale.
class EclipseTraffic {
  const EclipseTraffic({this.down = 0, this.up = 0});

  final double down;
  final double up;

  double get total => math.max(down, up);

  @override
  bool operator ==(Object other) => other is EclipseTraffic && other.down == down && other.up == up;

  @override
  int get hashCode => Object.hash(down, up);

  static const _steps = [(200.0, .2), (500.0, .5), (1024.0, .65), (10 * 1024.0, .8), (100 * 1024.0, 1.0)];

  /// [bytesPerSecond] as a level: 20% by 200 B/s, 50% by 500 B/s, 65% by
  /// 1 KB/s, 80% by 10 KB/s, and full from 100 KB/s.
  static double level(num bytesPerSecond) {
    final b = bytesPerSecond.toDouble();
    if (b <= 0) return 0;
    var (from, fromLevel) = _steps.first;
    if (b <= from) return fromLevel * b / from;
    for (final (to, toLevel) in _steps.skip(1)) {
      if (b <= to) return fromLevel + (toLevel - fromLevel) * math.log(b / from) / math.log(to / from);
      (from, fromLevel) = (to, toLevel);
    }
    return 1;
  }
}

/// The PanahGozar connect button: a gateway arch («گذرگاه») over a night road.
///
/// A midnight-navy disc (the logo kit's ground), a double arch ring, the
/// white gateway arch with its cyan road exiting right in the middle, and
/// road dashes running under it. Idle is dim and still; starting/waiting
/// sends the dashes down the road and sweeps the arch; connected lights the
/// arch and the road and shows traffic as cyan (download) and blue (upload)
/// arcs; error shakes
/// with a badge. No upstream mascot, bars or eclipse-sun drawing remains.
class EclipseButtonPainter extends CustomPainter {
  EclipseButtonPainter({
    required this.frame,
    required this.radius,
    required this.traffic,
    required this.dark,
    this.drawLogo = true,
    this.logoOpacity = 1,
    this.pixelRatio = 1,
    this.simple = false,
    super.repaint,
  });

  final EclipseFrame frame;

  /// The radius of the button disc.
  final double radius;
  final EclipseTraffic traffic;
  final bool dark;

  /// False when something else takes the mark's place.
  final bool drawLogo;
  final double logoOpacity;
  final double pixelRatio;

  /// The button stands still (reduced motion / background): resting shape.
  final bool simple;

  /// Where the error badge sits in a button of [radius] centred at [center].
  static Rect errorBadgeRect(Offset center, double radius) =>
      Rect.fromCircle(center: center + Offset.fromDirection(math.pi / 4, radius * .74), radius: radius * .22);

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final r = radius;
    final f = frame;
    final look = f.look;
    final connected = look == EclipseLook.connected;
    final busy = look == EclipseLook.starting || look == EclipseLook.waiting || look == EclipseLook.stopping;
    final error = look == EclipseLook.error;
    final accent = error ? const Color(0xFFFF6B6B) : f.logoColor;

    // Outer glow: breathes with traffic while connected, soft while busy.
    final glowLevel = connected ? .35 + .65 * traffic.total : (busy ? .35 : .12);
    canvas.drawCircle(
      center,
      r * 1.55,
      Paint()
        ..shader = RadialGradient(
          colors: [
            (connected ? PanahTokens.blue : accent).withValues(alpha: .38 * glowLevel),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: center, radius: r * 1.55)),
    );
    if (connected && !simple) _ripple(canvas, center, r, f.since, PanahTokens.cyan);

    // Traffic arcs round the rim: download cyan from the top, upload blue back.
    if (connected) {
      _arc(canvas, center, r * 1.09, -math.pi / 2, math.pi * 1.5 * traffic.down, PanahTokens.cyan, 5);
      _arc(canvas, center, r * 1.09, -math.pi / 2, -math.pi * 1.5 * traffic.up, PanahTokens.blueSoft, 5);
    }

    // Shadow + disc: the logo kit's midnight navy, glossed at the top.
    canvas.drawCircle(center.translate(0, r * .05), r, Paint()..color = Colors.black.withValues(alpha: dark ? .45 : .22));
    final discRect = Rect.fromCircle(center: center, radius: r);
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: error
              ? const [Color(0xFF5A1616), Color(0xFF2A0A0A)]
              : connected || busy
              ? const [Color(0xFF1D3A66), PanahTokens.nightDeep, PanahTokens.night]
              : const [Color(0xFF14263F), Color(0xFF0E1B33), Color(0xFF081120)],
          stops: const [0, .55, 1],
        ).createShader(discRect),
    );
    canvas.save();
    canvas.clipPath(Path()..addOval(discRect));

    // Stars inside the gateway sky.
    for (var i = 0; i < 26; i++) {
      final a = _hash(i, 7) * math.pi * 2;
      final d = r * (.35 + .6 * _hash(i, 13));
      final p = center + Offset(math.cos(a) * d, math.sin(a) * d - r * .12);
      canvas.drawCircle(
        p,
        .7 + _hash(i, 21) * 1.1,
        Paint()..color = Colors.white.withValues(alpha: (connected ? .5 : .28) * _hash(i, 31)),
      );
    }

    // The gateway arch: two rings, lit when connected, sweeping while busy.
    for (final (scale, width, alpha) in [(.86, 3.2, .95), (.74, 1.8, .45)]) {
      canvas.drawArc(
        Rect.fromCircle(center: center.translate(0, r * .10), radius: r * scale),
        math.pi,
        math.pi,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..color = (error ? const Color(0xFFFF6B6B) : PanahTokens.cyanSoft).withValues(
            alpha: alpha * (connected ? 1 : busy ? .75 : .4),
          ),
      );
    }
    if (busy && !simple) {
      final dir = look == EclipseLook.stopping ? -1 : 1;
      final start = math.pi + dir * (f.time % 1.6) / 1.6 * math.pi;
      canvas.drawArc(
        Rect.fromCircle(center: center.translate(0, r * .10), radius: r * .86),
        dir > 0 ? start : start - .7,
        .7,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round
          ..color = PanahTokens.cyan.withValues(alpha: .95),
      );
    }
    if (look == EclipseLook.waiting && !simple) {
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..shader = SweepGradient(
            colors: [Colors.transparent, PanahTokens.cyan.withValues(alpha: .16)],
            stops: const [.75, 1],
            transform: GradientRotation(2 * math.pi * f.time / 3.6),
          ).createShader(discRect),
      );
    }

    // The road under the arch: converging edges + centre dashes. Dashes travel
    // while busy/connected, rest dim while idle.
    final horizon = center.dy + r * .34;
    final bottom = center.dy + r;
    final edgePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..color = PanahTokens.cyan.withValues(alpha: connected ? .75 : .4);
    canvas.drawLine(Offset(center.dx - r * .16, horizon), Offset(center.dx - r * .78, bottom), edgePaint);
    canvas.drawLine(Offset(center.dx + r * .16, horizon), Offset(center.dx + r * .78, bottom), edgePaint);
    final travel = simple ? 0.0 : (busy || connected ? (f.time * .55) % 1 : 0.0);
    for (var i = 0; i < 5; i++) {
      final t = ((i + travel) / 5).clamp(0.0, 1.0);
      final y0 = horizon + (bottom - horizon) * t * t;
      final y1 = horizon + (bottom - horizon) * math.pow(math.min(t + .09, 1), 2);
      canvas.drawLine(
        Offset(center.dx, y0),
        Offset(center.dx, y1.toDouble()),
        Paint()
          ..strokeWidth = 2 + 6 * t
          ..strokeCap = StrokeCap.round
          ..color = PanahTokens.cyan.withValues(alpha: (connected ? .95 : busy ? .8 : .45) * (0.35 + .65 * t)),
      );
    }

    // Liquid Glass gloss: a specular pool of light at the top-left of the
    // disc, like light bending through a glass lens. Painted gradients
    // only — no backdrop blur on this animated surface.
    canvas.drawRect(
      discRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.center,
          colors: [Colors.white.withValues(alpha: .16), Colors.transparent],
        ).createShader(discRect),
    );
    final specularRect = Rect.fromCircle(
      center: center.translate(-r * .38, -r * .52),
      radius: r * .62,
    );
    canvas.drawOval(
      specularRect,
      Paint()
        ..shader = RadialGradient(
          colors: [Colors.white.withValues(alpha: connected ? .30 : .22), Colors.transparent],
        ).createShader(specularRect),
    );
    // Inner refraction ring: a faint second edge inside the rim.
    canvas.drawCircle(
      center,
      r * .93,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Colors.white.withValues(alpha: .14),
    );
    canvas.restore();

    // Rim: bright where the light hits (top), fading round the sides —
    // the liquid-glass edge.
    final rimRect = Rect.fromCircle(center: center, radius: r - 1);
    canvas.drawCircle(
      center,
      r - 1,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: connected ? .95 : .75),
            (error ? const Color(0xFFFF6B6B) : PanahTokens.cyanSoft)
                .withValues(alpha: connected ? .9 : busy ? .6 : .35),
            (error ? const Color(0xFFFF6B6B) : PanahTokens.cyan)
                .withValues(alpha: connected ? .55 : .22),
          ],
          stops: const [0, .35, 1],
        ).createShader(rimRect),
    );

    // The arch mark itself (road exits right, never mirrored).
    if (drawLogo) {
      final shake = error && !simple ? math.sin(f.since * 38) * math.exp(-f.since * 6) * 3 : 0.0;
      final pulse = busy && !simple ? .82 + .18 * math.sin(f.time * 4) : 1.0;
      final markSize = r * 1.18;
      final markRect = Rect.fromCenter(
        center: center.translate(shake, -r * .10),
        width: markSize,
        height: markSize,
      );
      PanahMarkPainter.paintMark(
        canvas,
        markRect,
        color: error ? const Color(0xFFFFDAD6) : Colors.white,
        roadColor: error ? const Color(0xFFFF6B6B) : PanahTokens.cyan,
        opacity: logoOpacity * pulse * (look == EclipseLook.idle ? .92 : 1),
      );
    }

    if (error) _badge(canvas, center, r, accent, f.since);
  }

  void _arc(Canvas canvas, Offset center, double radius, double start, double sweep, Color color, double width) {
    if (sweep.abs() < .01) return;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      start,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..color = color.withValues(alpha: .9),
    );
  }

  void _ripple(Canvas canvas, Offset center, double r, double since, Color color) {
    final p = since / 1.4;
    if (p < 0 || p >= 1) return;
    canvas.drawCircle(
      center,
      r * (1 + .45 * _easeOut(p)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3 * (1 - p) + .5
        ..color = color.withValues(alpha: .6 * (1 - p)),
    );
  }

  void _badge(Canvas canvas, Offset center, double r, Color color, double since) {
    final rect = errorBadgeRect(center, r);
    final at = rect.center;
    final appear = _easeOut(since * 1.4).clamp(0.0, 1.0);
    if (appear <= 0) return;
    final br = rect.width / 2 * appear;
    canvas.drawCircle(at, br + 2.5, Paint()..color = Colors.white);
    canvas.drawCircle(at, br, Paint()..color = PanahTokens.error);
    canvas.drawLine(
      at.translate(0, -br * .45),
      at.translate(0, br * .1),
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = br * .22
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(at.translate(0, br * .42), br * .12, Paint()..color = Colors.white);
  }

  static double _hash(int i, int seed) {
    final v = math.sin(i * 12.9898 + seed * 78.233) * 43758.5453;
    return v - v.floorToDouble();
  }

  @override
  bool shouldRepaint(EclipseButtonPainter old) =>
      old.frame.look != frame.look ||
      old.frame.previous != frame.previous ||
      old.frame.since != frame.since ||
      old.frame.time != frame.time ||
      old.frame.color != frame.color ||
      old.frame.previousColor != frame.previousColor ||
      old.traffic != traffic ||
      old.dark != dark ||
      old.radius != radius ||
      old.drawLogo != drawLogo ||
      old.logoOpacity != logoOpacity ||
      old.pixelRatio != pixelRatio ||
      old.simple != simple;
}

double _c01(double x) => x.clamp(0.0, 1.0);
double _easeOut(double x) => Curves.easeOutCubic.transform(_c01(x));
double _easeInOut(double x) => Curves.easeInOutCubic.transform(_c01(x));
