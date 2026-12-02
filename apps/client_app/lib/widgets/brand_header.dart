import 'package:flutter/material.dart';

import 'pressable.dart';

/// Фирменная шапка бренда transfer.md с логотипом и действиями.
class BrandHeader extends StatelessWidget {
  const BrandHeader({
    super.key,
    this.onSearchTap,
    this.onActionTap,
    this.actionIcon = Icons.notifications_none_rounded,
  });

  final VoidCallback? onSearchTap;
  final VoidCallback? onActionTap;
  final IconData actionIcon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Image.asset(
            'assets/images/app_logo.png',
            width: 44,
            height: 44,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: scheme.primary,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(Icons.swap_horiz_rounded, color: scheme.onPrimary),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'transfer.md',
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              Text(
                'Люди. Посылки. Возможности.',
                style: textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        if (onSearchTap != null) ...[
          CircleActionButton(
            icon: Icons.search_rounded,
            onTap: onSearchTap!,
          ),
          const SizedBox(width: 8),
        ],
        if (onActionTap != null)
          CircleActionButton(
            icon: actionIcon,
            onTap: onActionTap!,
          ),
      ],
    );
  }
}

class CircleActionButton extends StatelessWidget {
  const CircleActionButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.iconSize = 21,
  });

  final IconData icon;
  final VoidCallback onTap;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Pressable(
      scale: 0.92,
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: scheme.surfaceContainerHigh.withValues(alpha: 0.85),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: 0.55),
          ),
        ),
        child: Icon(icon, size: iconSize, color: scheme.onSurface),
      ),
    );
  }
}
