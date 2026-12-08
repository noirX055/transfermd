import 'package:flutter/material.dart';

/// Детерминированный векторный QR-код электронного билета (без сторонних пакетов).
class TicketQrCode extends StatelessWidget {
  const TicketQrCode({
    super.key,
    required this.data,
    this.size = 132,
  });

  final String data;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: CustomPaint(
        size: Size.square(size),
        painter: _QrPainter(data),
      ),
    );
  }
}

class _QrPainter extends CustomPainter {
  _QrPainter(this.data);

  final String data;

  @override
  void paint(Canvas canvas, Size size) {
    const n = 21;
    final cell = size.width / n;
    final paint = Paint()..color = const Color(0xFF0B0E14);

    bool isFinder(int r, int c) {
      final topLeft = r < 7 && c < 7;
      final topRight = r < 7 && c >= n - 7;
      final bottomLeft = r >= n - 7 && c < 7;
      return topLeft || topRight || bottomLeft;
    }

    void drawFinder(int startR, int startC) {
      for (var r = 0; r < 7; r++) {
        for (var c = 0; c < 7; c++) {
          final border = r == 0 || r == 6 || c == 0 || c == 6;
          final inner = r >= 2 && r <= 4 && c >= 2 && c <= 4;
          if (border || inner) {
            canvas.drawRect(
              Rect.fromLTWH(
                (startC + c) * cell,
                (startR + r) * cell,
                cell + 0.3,
                cell + 0.3,
              ),
              paint,
            );
          }
        }
      }
    }

    drawFinder(0, 0);
    drawFinder(0, n - 7);
    drawFinder(n - 7, 0);

    var seed = 2166136261;
    for (final unit in data.codeUnits) {
      seed = ((seed ^ unit) * 16777619) & 0x7fffffff;
    }

    for (var r = 0; r < n; r++) {
      for (var c = 0; c < n; c++) {
        if (isFinder(r, c)) continue;
        // Тихая рамка вокруг finder-квадратов
        if ((r == 7 && c < 8) ||
            (c == 7 && r < 8) ||
            (r == 7 && c >= n - 8) ||
            (c == n - 8 && r < 8) ||
            (r == n - 8 && c < 8) ||
            (c == 7 && r >= n - 8)) {
          continue;
        }
        // Timing pattern
        if (r == 6 || c == 6) {
          if ((r + c).isEven) {
            canvas.drawRect(
              Rect.fromLTWH(c * cell, r * cell, cell + 0.3, cell + 0.3),
              paint,
            );
          }
          continue;
        }
        seed = (seed * 1103515245 + 12345) & 0x7fffffff;
        if ((seed >> 16) % 2 == 0) {
          canvas.drawRect(
            Rect.fromLTWH(c * cell, r * cell, cell + 0.3, cell + 0.3),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrPainter oldDelegate) =>
      oldDelegate.data != data;
}
