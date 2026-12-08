import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/transfer_order.dart';
import '../models/order_model.dart';
import '../models/trip_model.dart';
import '../widgets/detail_info_row.dart';
import '../widgets/mapbox_route_map.dart';
import '../widgets/trip_card.dart';

/// Экран деталей рейса (L4 Задание 4.4: ищет по id через TripModel и пишет быструю бронь в OrderModel).
class TripDetailScreen extends StatefulWidget {
  const TripDetailScreen({super.key, required this.id});

  final int id;

  @override
  State<TripDetailScreen> createState() => _TripDetailScreenState();
}

class _TripDetailScreenState extends State<TripDetailScreen> {
  bool _submitting = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final tripModel = context.watch<TripModel>();
    final trip = tripModel.byId(widget.id);

    if (trip == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Рейс')),
        body: Center(
          child: tripModel.isLoading
              ? const CircularProgressIndicator()
              : const Text('Рейс не существует'),
        ),
      );
    }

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
            onPressed: _submitting
                ? null
                : () async {
                    setState(() => _submitting = true);
                    final draft = TransferOrder(
                      id: 0,
                      serviceType: trip.serviceType,
                      originCity: trip.originCity,
                      originAddress: 'Центральная точка посадки',
                      destinationCity: trip.destinationCity,
                      destinationAddress: 'Центральный терминал прибытия',
                      departureDate: trip.departureDate,
                      seats: 1,
                      hasExtraLuggage: false,
                      extraLuggageKg: 0,
                      bookingMode: 'instant_regional',
                      carrierName: trip.carrierName,
                      priceEur: trip.priceEur,
                      contactPhone: '+37369123456',
                      notes: 'Быстрая бронь из карточки рейса #${trip.id}',
                      status: 'Подтверждена',
                    );
                    final error = await context.read<OrderModel>().add(draft);
                    if (!context.mounted) return;
                    setState(() => _submitting = false);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          error ??
                              'Бронь у ${trip.carrierName} добавлена в «Мои заявки»!',
                        ),
                      ),
                    );
                  },
            icon: _submitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.flash_on_rounded),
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
