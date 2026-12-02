import 'package:flutter/material.dart';

import '../data/mock_data.dart';
import '../widgets/order_card.dart';
import 'order_detail_screen.dart';
import 'order_form_screen.dart';

/// Экран списка заявок и бронирований пользователя.
class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Мои заявки'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const OrderFormScreen(
              initialServiceType: 'passengers',
            ),
          ),
        ),
        icon: const Icon(Icons.add_location_alt_rounded),
        label: const Text('Новая заявка'),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        itemCount: mockOrders.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final order = mockOrders[index];
          return OrderCard(
            order: order,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => OrderDetailScreen(id: order.id),
              ),
            ),
          );
        },
      ),
    );
  }
}
