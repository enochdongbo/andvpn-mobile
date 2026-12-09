import 'package:flutter/material.dart';
import 'package:qr/qr.dart';

/// QR painter using the lean `qr` package (no Flutter-specific QR kit).
class ShareQr extends StatelessWidget {
  const ShareQr({
    super.key,
    required this.data,
    this.size = 200,
  });

  final String data;
  final double size;

  @override
  Widget build(BuildContext context) {
    try {
      final qr = QrCode.fromData(
        data: data,
        errorCorrectLevel: QrErrorCorrectLevel.M,
      );
      final image = QrImage(qr);
      return CustomPaint(
        size: Size(size, size),
        painter: _QrPainter(image),
      );
    } catch (_) {
      return SizedBox(
        width: size,
        height: size,
        child: Center(
          child: Text(
            'QR unavailable for this payload',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      );
    }
  }
}

class _QrPainter extends CustomPainter {
  _QrPainter(this.image);

  final QrImage image;

  @override
  void paint(Canvas canvas, Size size) {
    final n = image.moduleCount;
    final cell = size.width / (n + 2);
    final dark = Paint()..color = const Color(0xFF0F172A);
    final light = Paint()..color = Colors.white;
    canvas.drawRect(Offset.zero & size, light);
    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        if (!image.isDark(y, x)) continue;
        canvas.drawRect(
          Rect.fromLTWH((x + 1) * cell, (y + 1) * cell, cell + 0.5, cell + 0.5),
          dark,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrPainter oldDelegate) =>
      oldDelegate.image != image;
}
