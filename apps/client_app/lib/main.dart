import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/mock_order_repository.dart';
import 'data/mock_trip_repository.dart';
import 'models/order_model.dart';
import 'models/trip_model.dart';
import 'router.dart';
import 'theme/app_theme.dart';
import 'widgets/motion.dart';

/// Корень композиции (L4 Задание 4.2): здесь (и только здесь) выбираются реализации Repository.
void main() {
  final tripRepository = MockTripRepository();
  final orderRepository = MockOrderRepository();

  runApp(
    MultiProvider(
      providers: [
        Provider<MockTripRepository>.value(value: tripRepository),
        Provider<MockOrderRepository>.value(value: orderRepository),
        ChangeNotifierProvider(
          create: (_) => TripModel(tripRepository)..load(),
        ),
        ChangeNotifierProvider(
          create: (_) => OrderModel(orderRepository)..load(),
        ),
      ],
      child: const TransferMdApp(),
    ),
  );
}

class TransferMdApp extends StatelessWidget {
  const TransferMdApp({super.key});

  /// Янтарно-золотой seed-цвет домена transfer.md (международные перевозки и логистика).
  static const Color domainSeedColor = AppColors.gold;

  static ThemeData buildTheme() => buildAppTheme();

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'transfer.md',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      routerConfig: router,
      builder: (context, child) {
        return Stack(
          children: [
            const ColoredBox(color: AppColors.canvas),
            const NightAtmosphere(),
            child ?? const SizedBox.shrink(),
          ],
        );
      },
    );
  }
}
