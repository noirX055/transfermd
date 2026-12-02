import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

/// Пружинная кнопка в стиле Apple HIG: мгновенный отклик при касании (pointer down)
/// и возврат через критически затухающую пружину без зашитых кривых времени.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.scale = 0.96,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scale;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController.unbounded(
    value: 1.0,
    vsync: this,
  );

  static SpringDescription _spring({
    required double dampingRatio,
    required double response,
  }) {
    final stiffness = math.pow(2 * math.pi / response, 2).toDouble();
    final damping = 4 * math.pi * dampingRatio / response;
    return SpringDescription(
      mass: 1.0,
      stiffness: stiffness,
      damping: damping,
    );
  }

  void _animateTo(double target) {
    final desc = _spring(dampingRatio: 0.78, response: 0.26);
    _controller.animateWith(
      SpringSimulation(desc, _controller.value, target, _controller.velocity),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.onTap == null) return widget.child;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _animateTo(widget.scale),
      onTapUp: (_) {
        _animateTo(1.0);
        HapticFeedback.lightImpact();
        widget.onTap?.call();
      },
      onTapCancel: () => _animateTo(1.0),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) => Transform.scale(
          scale: _controller.value.clamp(0.85, 1.08),
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}
