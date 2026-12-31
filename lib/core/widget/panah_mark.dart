import 'package:hiddify/core/theme/theme_extensions.dart';
import 'package:material_ui/material_ui.dart';

/// The PanahGozar mark drawn in code: the approved glossy-icon P (white/mint)
/// with the lime road swoosh cutting through it. Used wherever a small brand
/// glyph is needed (empty states, server signal, QR centre) instead of any
/// upstream mascot/logo columns.
class PanahMark extends StatelessWidget {
  const PanahMark({super.key, this.size = 64, this.color, this.roadColor = PanahTokens.lime});

  final double size;

  /// P colour; defaults to the theme primary.
  final Color? color;
  final Color roadColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: PanahMarkPainter(color: color ?? Theme.of(context).colorScheme.primary, roadColor: roadColor),
      ),
    );
  }
}

class PanahMarkPainter extends CustomPainter {
  const PanahMarkPainter({required this.color, this.roadColor = PanahTokens.lime, this.opacity = 1});

  final Color color;
  final Color roadColor;
  final double opacity;

  /// The P from assets/images/logo.svg, in its 64 × 64 units (even-odd bowl).
  static final Path pPath = Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(14, 54)
    ..lineTo(24, 10)
    ..lineTo(42, 10)
    ..cubicTo(51, 10, 57, 16, 57, 24)
    ..cubicTo(57, 33, 50, 38, 41, 38)
    ..lineTo(29, 38)
    ..lineTo(24, 54)
    ..close()
    ..moveTo(30, 27)
    ..lineTo(40, 27)
    ..cubicTo(45, 27, 48, 25, 48, 22)
    ..cubicTo(48, 19, 45, 17, 40, 17)
    ..lineTo(32, 17)
    ..close();

  /// The road swoosh through the P, same source.
  static final Path roadPath = Path()
    ..moveTo(6, 56)
    ..cubicTo(18, 44, 34, 34, 54, 28)
    ..cubicTo(40, 40, 24, 50, 10, 58)
    ..close();

  /// Paints the mark into [rect] (64-unit space scaled to fit).
  static void paintMark(
    Canvas canvas,
    Rect rect, {
    required Color color,
    Color roadColor = PanahTokens.lime,
    double opacity = 1,
  }) {
    canvas.save();
    canvas.translate(rect.left, rect.top);
    canvas.scale(rect.width / 64, rect.height / 64);
    canvas.drawPath(pPath, Paint()..color = color.withValues(alpha: color.a * opacity));
    canvas.drawPath(roadPath, Paint()..color = roadColor.withValues(alpha: roadColor.a * opacity));
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    paintMark(canvas, Offset.zero & size, color: color, roadColor: roadColor, opacity: opacity);
  }

  @override
  bool shouldRepaint(PanahMarkPainter old) =>
      old.color != color || old.roadColor != roadColor || old.opacity != opacity;
}
