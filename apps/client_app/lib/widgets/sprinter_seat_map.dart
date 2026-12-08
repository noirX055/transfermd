import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';

/// Интерактивная схема салона Mercedes-Benz Sprinter VIP (8 мест, компоновка 2 + 3 + 3).
class SprinterSeatMap extends StatelessWidget {
  const SprinterSeatMap({
    super.key,
    required this.selectedSeats,
    required this.occupiedSeats,
    required this.onToggleSeat,
  });

  final Set<int> selectedSeats;
  final Set<int> occupiedSeats;
  final ValueChanged<int> onToggleSeat;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Center(
            child: SizedBox(
              width: 210,
              height: 282,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Силуэт кузова Mercedes-Benz Sprinter VIP (вид сверху)
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _SprinterBodyPainter(),
                    ),
                  ),
                  // Салон: ряд 1 (водитель + 1, 2), ряд 2 (3, 4, 5), ряд 3 (6, 7, 8)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(34, 86, 34, 24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Передний ряд: Водитель + места 1, 2
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const _DriverSeatBox(),
                            _SeatBox(
                              number: 1,
                              occupied: occupiedSeats.contains(1),
                              selected: selectedSeats.contains(1),
                              onTap: () => onToggleSeat(1),
                            ),
                            _SeatBox(
                              number: 2,
                              occupied: occupiedSeats.contains(2),
                              selected: selectedSeats.contains(2),
                              onTap: () => onToggleSeat(2),
                            ),
                          ],
                        ),
                        // Средний ряд: 3, 4, 5
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            for (final n in const [3, 4, 5])
                              _SeatBox(
                                number: n,
                                occupied: occupiedSeats.contains(n),
                                selected: selectedSeats.contains(n),
                                onTap: () => onToggleSeat(n),
                              ),
                          ],
                        ),
                        // Задний ряд: 6, 7, 8
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            for (final n in const [6, 7, 8])
                              _SeatBox(
                                number: n,
                                occupied: occupiedSeats.contains(n),
                                selected: selectedSeats.contains(n),
                                onTap: () => onToggleSeat(n),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        // Легенда статусов мест справа
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _LegendRow(
              color: const Color(0xFF3A4252),
              borderColor: Colors.white.withValues(alpha: 0.25),
              label: 'Свободно',
              textStyle: textTheme.labelSmall,
            ),
            const SizedBox(height: 10),
            _LegendRow(
              color: const Color(0xFF1A1F2B),
              borderColor: Colors.white.withValues(alpha: 0.08),
              label: 'Занято',
              textStyle: textTheme.labelSmall,
            ),
            const SizedBox(height: 10),
            _LegendRow(
              color: AppColors.gold,
              borderColor: const Color(0xFFFFE590),
              label: 'Выбрано',
              textStyle: textTheme.labelSmall,
            ),
          ],
        ),
      ],
    );
  }
}

class _DriverSeatBox extends StatelessWidget {
  const _DriverSeatBox();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 46,
      decoration: BoxDecoration(
        color: const Color(0xFF151923),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.trip_origin_rounded,
            size: 16,
            color: Colors.white.withValues(alpha: 0.45),
          ),
          const SizedBox(height: 2),
          Text(
            'Вод.',
            style: TextStyle(
              fontSize: 8.5,
              fontWeight: FontWeight.w700,
              color: Colors.white.withValues(alpha: 0.45),
            ),
          ),
        ],
      ),
    );
  }
}

class _SeatBox extends StatelessWidget {
  const _SeatBox({
    required this.number,
    required this.occupied,
    required this.selected,
    required this.onTap,
  });

  final int number;
  final bool occupied;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: occupied
          ? null
          : () {
              HapticFeedback.selectionClick();
              onTap();
            },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        width: 40,
        height: 46,
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFFFE485), Color(0xFFE7A928)],
                )
              : null,
          color: selected
              ? null
              : occupied
                  ? const Color(0xFF171C27)
                  : const Color(0xFF283040),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: selected
                ? const Color(0xFFFFF0B8)
                : occupied
                    ? Colors.white.withValues(alpha: 0.06)
                    : Colors.white.withValues(alpha: 0.18),
            width: selected ? 1.4 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.gold.withValues(alpha: 0.45),
                    blurRadius: 12,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Подголовник кресла
            Positioned(
              top: 4,
              child: Container(
                width: 22,
                height: 4,
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.goldInk.withValues(alpha: 0.28)
                      : Colors.white.withValues(alpha: occupied ? 0.06 : 0.16),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            Text(
              '$number',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: selected
                    ? AppColors.goldInk
                    : occupied
                        ? Colors.white.withValues(alpha: 0.22)
                        : Colors.white.withValues(alpha: 0.9),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({
    required this.color,
    required this.borderColor,
    required this.label,
    required this.textStyle,
  });

  final Color color;
  final Color borderColor;
  final String label;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: borderColor),
          ),
        ),
        const SizedBox(width: 7),
        Text(
          label,
          style: textStyle?.copyWith(
            color: AppColors.mist,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

/// Векторный кузов Mercedes-Benz Sprinter (вид сверху: капот, лобовое стекло, зеркала, салон).
class _SprinterBodyPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Внешний корпус микроавтобуса
    final bodyRect = RRect.fromLTRBAndCorners(
      18,
      10,
      w - 18,
      h - 8,
      topLeft: const Radius.circular(56),
      topRight: const Radius.circular(56),
      bottomLeft: const Radius.circular(24),
      bottomRight: const Radius.circular(24),
    );
    final bodyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF474E5E),
          Color(0xFF2B313E),
          Color(0xFF1D222D),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRRect(bodyRect, bodyPaint);

    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = Colors.white.withValues(alpha: 0.24);
    canvas.drawRRect(bodyRect, borderPaint);

    // Боковые зеркала
    final mirrorPaint = Paint()..color = const Color(0xFF3E4656);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(6, 56, 13, 24),
        const Radius.circular(5),
      ),
      mirrorPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w - 19, 56, 13, 24),
        const Radius.circular(5),
      ),
      mirrorPaint,
    );

    // Лобовое стекло
    final windshield = Path()
      ..moveTo(32, 62)
      ..quadraticBezierTo(w / 2, 34, w - 32, 62)
      ..lineTo(w - 38, 76)
      ..quadraticBezierTo(w / 2, 56, 38, 76)
      ..close();
    canvas.drawPath(
      windshield,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0E131D), Color(0xFF232C3C)],
        ).createShader(Rect.fromLTWH(28, 36, w - 56, 44)),
    );

    // Внутренний пол салона
    final floorRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(26, 78, w - 26, h - 16),
      const Radius.circular(18),
    );
    canvas.drawRRect(
      floorRect,
      Paint()..color = const Color(0xFF11151E),
    );

    // Свет фар сверху
    final lightPaint = Paint()
      ..color = AppColors.gold.withValues(alpha: 0.65)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    canvas.drawOval(const Rect.fromLTWH(38, 12, 22, 6), lightPaint);
    canvas.drawOval(Rect.fromLTWH(w - 60, 12, 22, 6), lightPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
