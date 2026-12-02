import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../data/transfer_order.dart';
import '../models/order_model.dart';
import '../widgets/detail_info_row.dart';
import '../widgets/mapbox_route_map.dart';
import '../widgets/trip_card.dart';

/// Экран деталей заявки (L4: поиск по id в OrderModel и реальное удаление после AlertDialog).
class OrderDetailScreen extends StatelessWidget {
  const OrderDetailScreen({super.key, required this.id});

  final int id;

  Future<void> _confirmCancel(BuildContext context, TransferOrder order) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Отменить заявку?'),
        content: Text(
          'Заявка #${order.id} (${order.originCity.split(',').first} → ${order.destinationCity.split(',').first}) будет удалена.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Нет, оставить'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: const Text('Да, отменить'),
          ),
        ],
      ),
    );

    if (ok != true || !context.mounted) return;
    final error = await context.read<OrderModel>().remove(order.id);
    if (!context.mounted) return;
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Заявка #${order.id} отменена')),
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final orderModel = context.watch<OrderModel>();
    final order = orderModel.byId(id);

    if (order == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Заявка')),
        body: Center(
          child: orderModel.isLoading
              ? const CircularProgressIndicator()
              : const Text('Заявка не существует'),
        ),
      );
    }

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
            onPressed: () => _confirmCancel(context, order),
            icon: const Icon(Icons.delete_outline_rounded),
            label: const Text('Отменить заявку'),
          ),
        ],
      ),
    );
  }
}
