import 'package:flutter/material.dart';

import '../data/mock_data.dart';
import '../widgets/brand_header.dart';
import '../widgets/pressable.dart';
import '../widgets/trip_card.dart';
import 'order_form_screen.dart';
import 'trip_detail_screen.dart';
import 'trips_screen.dart';

/// Главный экран transfer.md: приветствие клиента, баннер Sprinter,
/// плитка из 4 услуг с едва заметными фоновыми иллюстрациями и ближайшие рейсы.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final upcomingTrips = mockTrips.take(3).toList();

    return Scaffold(
      body: Stack(
        children: [
          // Фоновое фото Mercedes Sprinter на закате с плавным затуханием в цвет фона темы
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 350,
            child: ShaderMask(
              shaderCallback: (rect) => LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.0, 0.35, 0.78, 1.0],
                colors: [
                  scheme.surface.withValues(alpha: 0.65),
                  scheme.surface,
                  scheme.surface.withValues(alpha: 0.72),
                  scheme.surface.withValues(alpha: 0.0),
                ],
              ).createShader(rect),
              blendMode: BlendMode.dstIn,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    'assets/images/hero_sprinter.jpg',
                    fit: BoxFit.cover,
                    alignment: const Alignment(0.45, 0.2),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        stops: const [0.0, 0.56, 1.0],
                        colors: [
                          scheme.surface.withValues(alpha: 0.92),
                          scheme.surface.withValues(alpha: 0.55),
                          scheme.surface.withValues(alpha: 0.12),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          SafeArea(
            bottom: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
              children: [
                BrandHeader(
                  onSearchTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const TripsScreen()),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'ПРИВЕТ, АРТЁМ! 👋',
                  style: textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    letterSpacing: 1.3,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 290),
                  child: RichText(
                    text: TextSpan(
                      style: textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        height: 1.15,
                      ),
                      children: [
                        const TextSpan(text: 'Поездки и\nдоставка между\n'),
                        TextSpan(
                          text: 'Молдовой и Европой',
                          style: TextStyle(color: scheme.primary),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Быстро, удобно, надёжно · 24/7',
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 22),

                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Наши услуги',
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      'Sprinter VIP',
                      style: textTheme.labelMedium?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.18,
                  children: [
                    _ServiceTile(
                      title: 'Пассажиры',
                      subtitle: 'Рейсы в Европу',
                      icon: Icons.airline_seat_recline_normal_rounded,
                      imageAsset: 'assets/images/tile_passengers.png',
                      isPrimary: true,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const OrderFormScreen(
                            initialServiceType: 'passengers',
                          ),
                        ),
                      ),
                    ),
                    _ServiceTile(
                      title: 'Посылки',
                      subtitle: 'От двери до двери',
                      icon: Icons.inventory_2_outlined,
                      imageAsset: 'assets/images/tile_parcels.png',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const OrderFormScreen(
                            initialServiceType: 'parcels',
                          ),
                        ),
                      ),
                    ),
                    _ServiceTile(
                      title: 'Трал',
                      subtitle: 'Перевозка машин',
                      icon: Icons.directions_car_filled_outlined,
                      imageAsset: 'assets/images/tile_tral.png',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const OrderFormScreen(
                            initialServiceType: 'tral',
                          ),
                        ),
                      ),
                    ),
                    _ServiceTile(
                      title: 'Трансфер',
                      subtitle: 'В аэропорт',
                      icon: Icons.flight_takeoff_rounded,
                      imageAsset: 'assets/images/tile_transfer.png',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const OrderFormScreen(
                            initialServiceType: 'transfer',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Ближайшие рейсы',
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const TripsScreen()),
                      ),
                      child: const Text('Все рейсы'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                for (var i = 0; i < upcomingTrips.length; i++) ...[
                  TripCard(
                    trip: upcomingTrips[i],
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            TripDetailScreen(id: upcomingTrips[i].id),
                      ),
                    ),
                  ),
                  if (i < upcomingTrips.length - 1) const SizedBox(height: 12),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ServiceTile extends StatelessWidget {
  const _ServiceTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.imageAsset,
    required this.onTap,
    this.isPrimary = false,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final String imageAsset;
  final VoidCallback onTap;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final fg = isPrimary ? scheme.onPrimary : scheme.onSurface;
    final subFg = isPrimary
        ? scheme.onPrimary.withValues(alpha: 0.76)
        : scheme.onSurfaceVariant;

    return Pressable(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Container(
          decoration: BoxDecoration(
            color: isPrimary ? scheme.primary : scheme.surfaceContainer,
            borderRadius: BorderRadius.circular(24),
            border: isPrimary
                ? null
                : Border.all(
                    color: scheme.outlineVariant.withValues(alpha: 0.5),
                  ),
          ),
          child: Stack(
            children: [
              // Едва заметное фоновое изображение услуги («чтоб еле видно их было»)
              Positioned(
                right: -4,
                top: 0,
                bottom: 16,
                width: 126,
                child: IgnorePointer(
                  child: Opacity(
                    opacity: isPrimary ? 0.20 : 0.22,
                    child: ShaderMask(
                      shaderCallback: (rect) => LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        stops: const [0.0, 0.4, 1.0],
                        colors: [
                          scheme.surface.withValues(alpha: 0.0),
                          scheme.surface.withValues(alpha: 0.7),
                          scheme.surface,
                        ],
                      ).createShader(rect),
                      blendMode: BlendMode.dstIn,
                      child: Image.asset(
                        imageAsset,
                        fit: BoxFit.cover,
                        alignment: Alignment.centerRight,
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isPrimary
                            ? scheme.onPrimary
                            : scheme.surfaceContainerHigh,
                      ),
                      child: Icon(
                        icon,
                        size: 20,
                        color: isPrimary ? scheme.primary : scheme.onSurface,
                      ),
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                title,
                                style: textTheme.titleMedium?.copyWith(
                                  color: fg,
                                  fontWeight: FontWeight.w800,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                subtitle,
                                style: textTheme.bodySmall?.copyWith(
                                  color: subFg,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isPrimary
                                ? scheme.onPrimary
                                : scheme.surfaceContainerHighest,
                          ),
                          child: Icon(
                            Icons.chevron_right_rounded,
                            size: 17,
                            color:
                                isPrimary ? scheme.primary : scheme.onSurface,
                          ),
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
    );
  }
}
