import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'data/mock_order_repository.dart';
import 'data/mock_trip_repository.dart';
import 'models/order_model.dart';
import 'models/trip_model.dart';
import 'router.dart';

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
  static const Color domainSeedColor = Color(0xFFF5B800);

  static ThemeData buildTheme() {
    final scheme = ColorScheme.fromSeed(
      seedColor: domainSeedColor,
      brightness: Brightness.dark,
    );
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
    );
    return base.copyWith(
      textTheme: base.textTheme.apply(
        fontFamily: GoogleFonts.manrope().fontFamily,
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHigh,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'transfer.md',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      routerConfig: router,
    );
  }
}
