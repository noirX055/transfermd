import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/trip_model.dart';
import '../widgets/error_view.dart';
import '../widgets/trip_card.dart';

/// Экран каталога рейсов (L4–L5: три состояния + серверный поиск и пагинация loadMore).
class TripsScreen extends StatefulWidget {
  const TripsScreen({super.key});

  @override
  State<TripsScreen> createState() => _TripsScreenState();
}

class _TripsScreenState extends State<TripsScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _submitSearch(String query) {
    context.read<TripModel>().load(search: query);
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<TripModel>();
    final items = model.filteredTrips;
    final showTail = model.hasMore && model.serviceFilter == 'all';

    final Widget body;
    if (model.isLoading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (model.error != null) {
      body = ErrorView(
        message: model.error!,
        onRetry: () => context.read<TripModel>().load(),
      );
    } else if (items.isEmpty) {
      body = const Center(
        child: Text('Рейсы по выбранному фильтру не найдены'),
      );
    } else {
      body = ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
        itemCount: items.length + (showTail ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          if (index == items.length) {
            context.read<TripModel>().loadMore();
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.4),
                ),
              ),
            );
          }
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
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              textInputAction: TextInputAction.search,
              onSubmitted: _submitSearch,
              decoration: InputDecoration(
                hintText: 'Поиск города или перевозчика на сервере...',
                prefixIcon: const Icon(Icons.search_rounded),
                isDense: true,
                suffixIcon: model.searchQuery.isNotEmpty ||
                        _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        tooltip: 'Сбросить поиск',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _searchCtrl.clear();
                          _submitSearch('');
                        },
                      )
                    : null,
              ),
            ),
          ),
          SizedBox(
            height: 44,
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
