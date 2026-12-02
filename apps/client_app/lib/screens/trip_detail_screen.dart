import 'package:flutter/material.dart';

import '../data/mock_data.dart';
import '../widgets/detail_info_row.dart';
import '../widgets/mapbox_route_map.dart';
import '../widgets/trip_card.dart';

/// Экран деталей рейса: получает id из пути /trips/:id (без extra) и ищет объект сам.
class TripDetailScreen extends StatelessWidget {
  const TripDetailScreen({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final matches = mockTrips.where((t) => t.id == id);
    if (matches.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Рейс')),
        body: const Center(child: Text('Запись не существует')),
      );
    }
    final trip = matches.first;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${trip.originCity.split(',').first} → ${trip.destinationCity.split(',').first}',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: SizedBox(
              height: 220,
              child: MapboxRouteMap(
                originCity: trip.originCity,
                destinationCity: trip.destinationCity,
                bottomSheetPadding: 0,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              ServiceTypeBadge(serviceType: trip.serviceType),
              const Spacer(),
              Text(
                '€${trip.priceEur.toStringAsFixed(0)}',
                style: textTheme.headlineSmall?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Card(
            margin: EdgeInsets.zero,
            color: scheme.surfaceContainer,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: BorderSide(
                color: scheme.outlineVariant.withValues(alpha: 0.45),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  DetailInfoRow(
                    icon: Icons.schedule_rounded,
                    label: 'Выезд и прибытие',
                    value:
                        '${trip.departureDate} · ${trip.departureTime} → ${trip.arrivalTime}',
                    subValue: 'Время в пути: ${trip.duration}',
                  ),
                  const Divider(height: 24),
                  DetailInfoRow(
                    icon: Icons.verified_user_rounded,
                    label: 'Перевозчик и транспорт',
                    value: '${trip.carrierName} (★ ${trip.rating})',
                    subValue: '${trip.vehicle} · госномер ${trip.plateNumber}',
                  ),
                  const Divider(height: 24),
                  DetailInfoRow(
                    icon: Icons.luggage_rounded,
                    label: 'Багаж и свободные места',
                    value: 'Свободно мест: ${trip.seatsLeft}',
                    subValue:
                        'Включено: 2 чемодана общим весом до 40 кг + ручная кладь',
                  ),
                  const Divider(height: 24),
                  DetailInfoRow(
                    icon: Icons.alt_route_rounded,
                    label: 'Остановки по маршруту',
                    value: trip.stops.join(' → '),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Быстрая бронь у ${trip.carrierName} (€${trip.priceEur.toStringAsFixed(0)}) отправлена',
                  ),
                ),
              );
            },
            icon: const Icon(Icons.flash_on_rounded),
            label: Text(
              'Быстрая бронь за €${trip.priceEur.toStringAsFixed(0)}',
            ),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ],
      ),
    );
  }
}
