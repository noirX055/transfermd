import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../data/auth_api.dart';
import '../data/mapbox_config.dart';
import '../data/mock_order_repository.dart';
import '../data/mock_trip_repository.dart';
import '../models/order_model.dart';
import '../widgets/order_card.dart';

/// Экран профиля (L4 Задание 7.2: содержит переключатель «Симулировать сбой сети»).
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _simulateError = false;

  Future<void> _configureMapboxToken() async {
    final ctrl = TextEditingController(text: MapboxConfig.runtimeToken);
    final saved = await showDialog<String>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Публичный ключ Mapbox'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: 'Access Token (pk.eyJ...)',
            hintText: 'pk.eyJ1Ijoi...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogCtx, ctrl.text.trim()),
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
    ctrl.dispose();

    if (saved != null && mounted) {
      setState(() => MapboxConfig.runtimeToken = saved);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            MapboxConfig.hasToken
                ? 'Ключ Mapbox активирован'
                : 'Ключ Mapbox очищен',
          ),
        ),
      );
    }
  }

  Future<void> _logout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Выйти из аккаунта?'),
        content: const Text(
          'Вы сможете снова войти в профиль transfer.md в любой момент.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Нет'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: const Text('Да, выйти'),
          ),
        ],
      ),
    );

    if (ok == true && context.mounted) {
      await context.read<AuthApi>().logout();
      if (context.mounted) {
        context.go('/login');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final orderModel = context.watch<OrderModel>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Профиль'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Card(
            margin: EdgeInsets.zero,
            color: scheme.surfaceContainer,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
              side: BorderSide(
                color: scheme.outlineVariant.withValues(alpha: 0.45),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: scheme.primary,
                    child: Text(
                      'VA',
                      style: textTheme.titleMedium?.copyWith(
                        color: scheme.onPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Vozian Artiom',
                          style: textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'artiom.vozian@isa.utm.md · TI-235',
                          style: textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Chip(label: Text('Заявок: ${orderModel.count}')),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            margin: EdgeInsets.zero,
            color: scheme.surfaceContainer,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.map_outlined, color: scheme.primary),
                  title: const Text('Настроить токен Mapbox'),
                  subtitle: Text(
                    MapboxConfig.hasToken
                        ? 'Активен публичный ключ pk.*'
                        : 'Токен не задан — нажмите, чтобы вставить pk.*',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: _configureMapboxToken,
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: Icon(
                    Icons.wifi_off_rounded,
                    color: _simulateError ? scheme.error : scheme.onSurfaceVariant,
                  ),
                  title: const Text('Симулировать сбой сети'),
                  subtitle: const Text(
                    'Демонстрация состояния Err + кнопки «Повторить» (L4)',
                  ),
                  value: _simulateError,
                  onChanged: (value) {
                    setState(() => _simulateError = value);
                    context.read<MockTripRepository>().simulateError = value;
                    context.read<MockOrderRepository>().simulateError = value;
                  },
                ),
              ],
            ),
          ),
          if (orderModel.orders.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(
              'Последняя активная заявка',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            OrderCard(
              order: orderModel.orders.first,
              onTap: () => context.push('/orders/${orderModel.orders.first.id}'),
            ),
          ],
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: () => _logout(context),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Выйти из аккаунта'),
          ),
        ],
      ),
    );
  }
}
