import 'package:flutter/material.dart';

import '../data/mock_data.dart';
import '../widgets/trip_card.dart';
import 'trip_detail_screen.dart';

/// Экран каталога рейсов Молдова ↔ Европа (L2: статический список + визуальный поиск и фильтры).
class TripsScreen extends StatelessWidget {
  const TripsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Рейсы и маршруты'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Поиск по городу или перевозчику (Мюнхен, Вена...)',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: scheme.surfaceContainer,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: const [
                FilterChip(
                  label: Text('Все услуги'),
                  selected: true,
                  onSelected: null,
                ),
                SizedBox(width: 8),
                FilterChip(
                  label: Text('Пассажиры'),
                  selected: false,
                  onSelected: null,
                ),
                SizedBox(width: 8),
                FilterChip(
                  label: Text('Посылки'),
                  selected: false,
                  onSelected: null,
                ),
                SizedBox(width: 8),
                FilterChip(
                  label: Text('Трал'),
                  selected: false,
                  onSelected: null,
                ),
                SizedBox(width: 8),
                FilterChip(
                  label: Text('Трансфер'),
                  selected: false,
                  onSelected: null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              itemCount: mockTrips.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final trip = mockTrips[index];
                return TripCard(
                  trip: trip,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => TripDetailScreen(id: trip.id),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
