import 'package:flutter/material.dart';

import '../data/mock_data.dart';
import '../widgets/detail_info_row.dart';
import '../widgets/mapbox_route_map.dart';
import '../widgets/trip_card.dart';

/// Экран деталей заявки/ордера клиента.
class OrderDetailScreen extends StatelessWidget {
  const OrderDetailScreen({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final order = mockOrders.firstWhere(
      (o) => o.id == id,
      orElse: () => mockOrders.first,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text('Заявка #${order.id}'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: SizedBox(
              height: 200,
              child: MapboxRouteMap(
                originCity: order.originCity,
                destinationCity: order.destinationCity,
                bottomSheetPadding: 0,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              ServiceTypeBadge(serviceType: order.serviceType),
              const SizedBox(width: 8),
              Chip(label: Text(order.status)),
              const Spacer(),
              Text(
                '€${order.priceEur.toStringAsFixed(0)}',
                style: textTheme.headlineSmall?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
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
                    icon: Icons.route_rounded,
                    label: 'Маршрут',
                    value: '${order.originCity} → ${order.destinationCity}',
                    subValue:
                        '${order.originAddress} → ${order.destinationAddress}',
                  ),
                  const Divider(height: 24),
                  DetailInfoRow(
                    icon: Icons.event_seat_rounded,
                    label: 'Дата и параметры',
                    value: '${order.departureDate} · Мест: ${order.seats}',
                    subValue: order.hasExtraLuggage
                        ? 'Доп. багаж: ${order.extraLuggageKg} кг (сверх 2 чемоданов 40 кг)'
                        : 'Багаж: включено 2 чемодана общим весом до 40 кг',
                  ),
                  const Divider(height: 24),
                  DetailInfoRow(
                    icon: Icons.local_shipping_outlined,
                    label: 'Способ бронирования и перевозчик',
                    value: order.carrierName,
                    subValue: 'Контакт: ${order.contactPhone} · ${order.notes}',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: () {},
            icon: const Icon(Icons.cancel_outlined),
            label: const Text('Отменить заявку'),
          ),
        ],
      ),
    );
  }
}
