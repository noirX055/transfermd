import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Мягкий фон: статичные пятна света, без бесконечных тикеров.
class NightAtmosphere extends StatelessWidget {
  const NightAtmosphere({super.key});

  @override
  Widget build(BuildContext context) {
    return const IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF121722),
              AppColors.canvas,
              Color(0xFF07080C),
            ],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: -120,
              right: -80,
              child: _Glow(
                size: 320,
                color: Color(0x33F0C14A),
              ),
            ),
            Positioned(
              top: 220,
              left: -140,
              child: _Glow(
                size: 280,
                color: Color(0x221A3A66),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
        ),
      ),
    );
  }
}

/// Появление блока: сдвиг снизу и проявление. Проигрывается один раз.
class Appear extends StatefulWidget {
  const Appear({
    super.key,
    required this.child,
    this.index = 0,
    this.dy = 16,
  });

  final Widget child;
  final int index;
  final double dy;

  @override
  State<Appear> createState() => _AppearState();
}

class _AppearState extends State<Appear> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );
  Timer? _delayTimer;

  @override
  void initState() {
    super.initState();
    final delay = Duration(milliseconds: 45 * widget.index);
    _delayTimer = Timer(delay, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    return AnimatedBuilder(
      animation: curved,
      builder: (context, child) {
        return Opacity(
          opacity: curved.value,
          child: Transform.translate(
            offset: Offset(0, (1 - curved.value) * widget.dy),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

BoxDecoration glassCard({Color? color}) {
  return BoxDecoration(
    color: (color ?? AppColors.card).withValues(alpha: 0.94),
    borderRadius: BorderRadius.circular(26),
    border: Border.all(color: AppColors.line),
    boxShadow: const [
      BoxShadow(
        color: Color(0x66000000),
        blurRadius: 28,
        offset: Offset(0, 14),
      ),
    ],
  );
}
