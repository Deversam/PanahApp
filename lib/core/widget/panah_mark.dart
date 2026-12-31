import 'package:hiddify/core/theme/theme_extensions.dart';
import 'package:material_ui/material_ui.dart';

/// The PanahGozar mark drawn in code: the logo kit's gateway arch with the
/// road exiting to the right. The road always exits right and the mark is
/// never mirrored, even in Persian (logo-kit rule). Used wherever a small
/// brand glyph is needed (connect button, empty states, settings, QR).
class PanahMark extends StatelessWidget {
  const PanahMark({super.key, this.size = 64, this.color, this.roadColor});

  final double size;

  /// Arch colour; defaults to white on dark, navy on light (kit variants).
  final Color? color;

  /// Road colour; defaults to cyan on dark (navy ground), blue on light.
  final Color? roadColor;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: PanahMarkPainter(
          color: color ?? (dark ? Colors.white : PanahTokens.navy),
          roadColor: roadColor ?? (dark ? PanahTokens.cyan : PanahTokens.blue),
        ),
      ),
    );
  }
}

class PanahMarkPainter extends CustomPainter {
  const PanahMarkPainter({required this.color, this.roadColor = PanahTokens.cyan, this.opacity = 1});

  final Color color;
  final Color roadColor;
  final double opacity;

  /// The arch from the logo kit (svg/symbol-*.svg), in its 256-unit space:
  /// M32 224 V128 A96 96 0 0 1 224 128 H168 A72 72 0 0 0 96 200 V224 Z
  static final Path archPath = Path()
    ..moveTo(32, 224)
    ..lineTo(32, 128)
    ..arcToPoint(const Offset(224, 128), radius: const Radius.circular(96))
    ..lineTo(168, 128)
    ..arcToPoint(const Offset(96, 200), radius: const Radius.circular(72), clockwise: false)
    ..lineTo(96, 224)
    ..close();

  /// The road exiting right, same source:
  /// M136 224 V200 A32 32 0 0 1 168 168 H224 V224 Z
  static final Path roadPath = Path()
    ..moveTo(136, 224)
    ..lineTo(136, 200)
    ..arcToPoint(const Offset(168, 168), radius: const Radius.circular(32))
    ..lineTo(224, 168)
    ..lineTo(224, 224)
    ..close();

  /// Paints the mark into [rect] (256-unit space scaled to fit, unmirrored).
  static void paintMark(
    Canvas canvas,
    Rect rect, {
    required Color color,
    Color roadColor = PanahTokens.cyan,
    double opacity = 1,
  }) {
    canvas.save();
    canvas.translate(rect.left, rect.top);
    canvas.scale(rect.width / 256, rect.height / 256);
    canvas.drawPath(archPath, Paint()..color = color.withValues(alpha: color.a * opacity));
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
