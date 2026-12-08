import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Загрузочный экран приложения transfer.md, воссозданный в точности по референсу.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    this.nextRoute = '/login',
  });

  final String nextRoute;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _introCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..forward();

  late final AnimationController _progressCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );

  Timer? _navTimer;

  @override
  void initState() {
    super.initState();
    _progressCtrl.forward();
    _navTimer = Timer(const Duration(milliseconds: 2350), () {
      if (mounted) {
        context.go(widget.nextRoute);
      }
    });
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    _introCtrl.dispose();
    _progressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: scheme.surface,
      body: Stack(
        children: [
          // Центральная ночная сцена: карта Европы + Sprinter на трассе
          Positioned.fill(
            child: Align(
              alignment: const Alignment(0, 0.22),
              child: SizedBox(
                width: double.infinity,
                height: MediaQuery.sizeOf(context).height * 0.38,
                child: ShaderMask(
                  shaderCallback: (rect) => LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.0, 0.18, 0.80, 1.0],
                    colors: [
                      scheme.surface.withValues(alpha: 0.0),
                      scheme.surface,
                      scheme.surface,
                      scheme.surface.withValues(alpha: 0.0),
                    ],
                  ).createShader(rect),
                  blendMode: BlendMode.dstIn,
                  child: Image.asset(
                    'assets/images/splash_scene.jpg',
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                  ),
                ),
              ),
            ),
          ),

          // Основная вертикальная композиция
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: FadeTransition(
                opacity: CurvedAnimation(
                  parent: _introCtrl,
                  curve: Curves.easeOutCubic,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Spacer(flex: 2),

                    // 1. Большой фирменный логотип со свечением
                    ScaleTransition(
                      scale: Tween<double>(begin: 0.86, end: 1.0).animate(
                        CurvedAnimation(
                          parent: _introCtrl,
                          curve: Curves.easeOutBack,
                        ),
                      ),
                      child: Container(
                        width: 136,
                        height: 136,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(32),
                          boxShadow: [
                            BoxShadow(
                              color: scheme.primary.withValues(alpha: 0.34),
                              blurRadius: 36,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(32),
                          child: Image.asset(
                            'assets/images/app_logo.png',
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              color: scheme.primary,
                              child: Icon(
                                Icons.directions_bus_rounded,
                                size: 64,
                                color: scheme.onPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 2. Название бренда transfer.md
                    Text(
                      'transfer.md',
                      style: textTheme.displaySmall?.copyWith(
                        fontSize: 38,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1.0,
                        height: 1.08,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),

                    // 3. Золотой слоган
                    Text(
                      'Люди • Посылки • Возможности',
                      style: textTheme.titleSmall?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.2,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),

                    // 4. Подзаголовок
                    Text(
                      'Пассажирские перевозки и экспресс-доставка',
                      style: textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurface.withValues(alpha: 0.86),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),

                    // 5. Стеклянная пилюля «🇲🇩 Молдова ⇆ 🇪🇺 Европа»
                    ClipRRect(
                      borderRadius: BorderRadius.circular(100),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainer
                                .withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(100),
                            border: Border.all(
                              color: scheme.outlineVariant
                                  .withValues(alpha: 0.7),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('🇲🇩', style: TextStyle(fontSize: 15)),
                              const SizedBox(width: 6),
                              Text(
                                'Молдова',
                                style: textTheme.labelLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 10),
                                child: Icon(
                                  Icons.swap_horiz_rounded,
                                  size: 17,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                              const Text('🇪🇺', style: TextStyle(fontSize: 15)),
                              const SizedBox(width: 6),
                              Text(
                                'Европа',
                                style: textTheme.labelLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Центральный зазор для ночной трассы и Mercedes Sprinter
                    const Spacer(flex: 9),

                    // 6. Анимированный прогресс-бар с едущим микроавтобусом сверху
                    AnimatedBuilder(
                      animation: _progressCtrl,
                      builder: (context, _) {
                        final t = Curves.easeInOutCubic
                            .transform(_progressCtrl.value)
                            .clamp(0.06, 1.0);
                        return _SplashProgressTrack(progress: t);
                      },
                    ),
                    const SizedBox(height: 16),

                    // 7. Индикатор «• • • Загрузка...» + подпись
                    AnimatedBuilder(
                      animation: _progressCtrl,
                      builder: (context, _) {
                        final phase = (_progressCtrl.value * 9).floor() % 3;
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (var i = 0; i < 3; i++) ...[
                              Container(
                                width: i == 2 ? 7 : 5.5,
                                height: i == 2 ? 7 : 5.5,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: scheme.primary.withValues(
                                    alpha: phase == i ? 1.0 : 0.35 + i * 0.15,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 5),
                            ],
                            const SizedBox(width: 4),
                            Text(
                              'Загрузка...',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Поиск лучших маршрутов Молдова ↔ Европа...',
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),

                    const Spacer(flex: 2),

                    // 8. Разделитель и подвал с копирайтом
                    Divider(
                      height: 24,
                      color: scheme.outlineVariant.withValues(alpha: 0.35),
                    ),
                    Text(
                      '© transfer.md • Все права защищены',
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Лицензированные перевозки по всей Европе',
                      style: textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant.withValues(alpha: 0.78),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 14),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Золотой прогресс-бар в капсульной рамке с движущимся сверху микроавтобусом.
class _SplashProgressTrack extends StatelessWidget {
  const _SplashProgressTrack({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final trackWidth = constraints.maxWidth;
        const busWidth = 64.0;
        final fillWidth = (trackWidth * progress).clamp(18.0, trackWidth);
        final busLeft = (fillWidth - busWidth * 0.72)
            .clamp(0.0, trackWidth - busWidth);

        return SizedBox(
          height: 44,
          width: trackWidth,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Движущийся микроавтобус со световыми полосами скорости над полосой загрузки
              Positioned(
                left: busLeft,
                top: 0,
                width: busWidth,
                height: 24,
                child: CustomPaint(
                  painter: _MiniVanPainter(
                    primaryColor: scheme.primary,
                    bodyLight: scheme.onSurface,
                    windowColor: scheme.surface,
                  ),
                ),
              ),

              // Капсульная дорожка прогресс-бара
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 14,
                child: Container(
                  padding: const EdgeInsets.all(2.5),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHigh.withValues(alpha: 0.75),
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(
                      color: scheme.outlineVariant.withValues(alpha: 0.65),
                      width: 1,
                    ),
                  ),
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.centerLeft,
                    children: [
                      Container(
                        width: (fillWidth - 5).clamp(8.0, trackWidth - 5),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              scheme.primary.withValues(alpha: 0.78),
                              scheme.primary,
                              Color.lerp(
                                scheme.primary,
                                scheme.onPrimaryContainer,
                                0.35,
                              )!,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(100),
                          boxShadow: [
                            BoxShadow(
                              color: scheme.primary.withValues(alpha: 0.55),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                      ),
                      // Светящийся огонёк на переднем крае прогресса
                      Positioned(
                        left: (fillWidth - 13).clamp(0.0, trackWidth - 16),
                        child: Container(
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: scheme.onPrimaryContainer,
                            boxShadow: [
                              BoxShadow(
                                color: scheme.primary,
                                blurRadius: 8,
                                spreadRadius: 1.5,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Векторный силуэт микроавтобуса со шлейфами скорости над прогресс-баром.
class _MiniVanPainter extends CustomPainter {
  const _MiniVanPainter({
    required this.primaryColor,
    required this.bodyLight,
    required this.windowColor,
  });

  final Color primaryColor;
  final Color bodyLight;
  final Color windowColor;

  @override
  void paint(Canvas canvas, Size size) {
    // 3 полосы скорости слева
    final trailPaint = Paint()
      ..color = primaryColor.withValues(alpha: 0.65)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(2, size.height * 0.36),
      Offset(size.width * 0.30, size.height * 0.36),
      trailPaint,
    );
    canvas.drawLine(
      Offset(8, size.height * 0.56),
      Offset(size.width * 0.28, size.height * 0.56),
      trailPaint,
    );
    canvas.drawLine(
      Offset(14, size.height * 0.76),
      Offset(size.width * 0.30, size.height * 0.76),
      trailPaint..color = primaryColor.withValues(alpha: 0.40),
    );

    // Кузов микроавтобуса (справа от полос скорости)
    final vx = size.width * 0.34;
    final vw = size.width * 0.62;
    final vh = size.height * 0.78;
    final vy = size.height * 0.12;

    final bodyPath = Path()
      ..moveTo(vx + 3, vy)
      ..lineTo(vx + vw * 0.68, vy)
      ..lineTo(vx + vw * 0.86, vy + vh * 0.42)
      ..lineTo(vx + vw, vy + vh * 0.56)
      ..lineTo(vx + vw, vy + vh)
      ..lineTo(vx, vy + vh)
      ..lineTo(vx, vy + 3)
      ..close();

    final bodyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [bodyLight, primaryColor],
      ).createShader(Rect.fromLTWH(vx, vy, vw, vh));
    canvas.drawPath(bodyPath, bodyPaint);

    // Окна
    final winPaint = Paint()..color = windowColor.withValues(alpha: 0.88);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(vx + 3.5, vy + 3, vw * 0.26, vh * 0.36),
        const Radius.circular(1.5),
      ),
      winPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(vx + 3.5 + vw * 0.30, vy + 3, vw * 0.28, vh * 0.36),
        const Radius.circular(1.5),
      ),
      winPaint,
    );

    // Колёса
    final wheelY = vy + vh;
    for (final wx in [vx + vw * 0.24, vx + vw * 0.78]) {
      canvas.drawCircle(Offset(wx, wheelY), 3.6, Paint()..color = windowColor);
      canvas.drawCircle(
        Offset(wx, wheelY),
        3.2,
        Paint()
          ..color = bodyLight
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MiniVanPainter oldDelegate) => false;
}
