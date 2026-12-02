import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/order_model.dart';
import '../widgets/error_view.dart';
import '../widgets/order_card.dart';

/// Экран списка заявок клиента (L4: три состояния loading / error + retry / data + Dismissible с ValueKey).
class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final model = context.watch<OrderModel>();
    final scheme = Theme.of(context).colorScheme;

    final Widget body;
    if (model.isLoading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (model.error != null) {
      body = ErrorView(
        message: model.error!,
        onRetry: () => context.read<OrderModel>().load(),
      );
    } else if (model.orders.isEmpty) {
      body = const Center(
        child: Text('У вас пока нет активных заявок — создайте первую!'),
      );
    } else {
      body = ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        itemCount: model.orders.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final order = model.orders[index];
          return Dismissible(
            key: ValueKey(order.id),
            direction: DismissDirection.endToStart,
            background: Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                color: scheme.errorContainer,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Icon(
                Icons.delete_outline_rounded,
                color: scheme.onErrorContainer,
              ),
            ),
            confirmDismiss: (_) async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (dialogCtx) => AlertDialog(
                  title: const Text('Удалить заявку?'),
                  content: Text('Заявка #${order.id} будет отменена и удалена.'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogCtx, false),
                      child: const Text('Нет'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(dialogCtx, true),
                      child: const Text('Да, удалить'),
                    ),
                  ],
                ),
              );
              if (ok != true || !context.mounted) return false;
              final err = await context.read<OrderModel>().remove(order.id);
              if (!context.mounted) return false;
              if (err != null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(err)),
                );
                return false;
              }
              return true;
            },
            child: OrderCard(
              order: order,
              onTap: () => context.push('/orders/${order.id}'),
            ),
          );
        },
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Мои заявки'),
        actions: [
          IconButton(
            onPressed: () => context.read<OrderModel>().load(),
            tooltip: 'Обновить',
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/orders/new?type=passengers'),
        icon: const Icon(Icons.add_location_alt_rounded),
        label: const Text('Новая заявка'),
      ),
      body: body,
    );
  }
}
