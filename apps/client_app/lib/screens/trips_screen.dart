import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/trip_model.dart';
import '../widgets/error_view.dart';
import '../widgets/trip_card.dart';

/// Экран каталога рейсов (L4 Задание 4.3: три состояния loading / error + retry / data).
class TripsScreen extends StatelessWidget {
  const TripsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final model = context.watch<TripModel>();
    final items = model.filteredTrips;

    final Widget body;
    if (model.isLoading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (model.error != null) {
      body = ErrorView(
        message: model.error!,
        onRetry: () => context.read<TripModel>().load(),
      );
    } else if (items.isEmpty) {
      body = const Center(child: Text('Рейсы по выбранному фильтру не найдены'));
    } else {
      body = ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final trip = items[index];
          return TripCard(
            key: ValueKey(trip.id),
            trip: trip,
            onTap: () => context.push('/trips/${trip.id}'),
          );
        },
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Рейсы и маршруты'),
        actions: [
          IconButton(
            onPressed: () => context.read<TripModel>().load(),
            tooltip: 'Обновить список',
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final item in const [
                  ('all', 'Все услуги'),
                  ('passengers', 'Пассажиры'),
                  ('parcels', 'Посылки'),
                  ('tral', 'Трал'),
                  ('transfer', 'Трансфер'),
                ]) ...[
                  FilterChip(
                    label: Text(item.$2),
                    selected: model.serviceFilter == item.$1,
                    onSelected: (_) =>
                        context.read<TripModel>().setServiceFilter(item.$1),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(child: body),
        ],
      ),
    );
  }
}
