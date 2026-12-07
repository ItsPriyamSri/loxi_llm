import 'package:flutter/material.dart';

import '../theme/prism_relay.dart';

/// Painted illustrations. [document] is the Documents hero page.
enum PrismArtwork { document }

class PrismArt extends StatelessWidget {
  const PrismArt({
    super.key,
    this.artwork = PrismArtwork.document,
    this.size = PrismRelay.artStage,
  });

  final PrismArtwork artwork;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.square(size),
          painter: _ArtworkPainter(artwork),
        ),
      ),
    );
  }
}

class _ArtworkPainter extends CustomPainter {
  const _ArtworkPainter(this.artwork);

  final PrismArtwork artwork;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 200, size.height / 200);
    switch (artwork) {
      case PrismArtwork.document:
        _document(canvas);
    }
    canvas.restore();
  }

  void _document(Canvas canvas) {
    canvas.drawOval(
      const Rect.fromLTWH(54, 147, 97, 18),
      Paint()..color = const Color(0x182D6352),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(74, 56, 65, 95), const Radius.circular(7)),
      Paint()..color = PrismRelay.mint,
    );
    final page = Path()
      ..moveTo(64, 48)
      ..lineTo(111, 48)
      ..lineTo(130, 67)
      ..lineTo(130, 146)
      ..lineTo(64, 146)
      ..close();
    canvas.drawPath(
        page,
        Paint()
          ..shader = const LinearGradient(
            colors: [PrismRelay.surface, PrismRelay.mintSurface],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ).createShader(page.getBounds()));
    canvas.drawPath(
      Path()
        ..moveTo(111, 48)
        ..lineTo(111, 67)
        ..lineTo(130, 67)
        ..close(),
      Paint()..color = PrismRelay.mint,
    );
    final rule = Paint()
      ..color = PrismRelay.greenInk.withValues(alpha: .58)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 4; i++) {
      canvas.drawLine(Offset(77, 81 + i * 11),
          Offset(i.isEven ? 111 : 118, 81 + i * 11), rule);
    }
    canvas.drawCircle(
        const Offset(117, 132), 4, Paint()..color = PrismRelay.peach);
  }

  @override
  bool shouldRepaint(_ArtworkPainter oldDelegate) =>
      artwork != oldDelegate.artwork;
}
