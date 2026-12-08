import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/order_model.dart';

/// Обёртка постоянных вкладок с живым счётчиком заявок через `Consumer<OrderModel>` (L4 Задание 2.3).
class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) => navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        ),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Главная',
          ),
          const NavigationDestination(
            icon: Icon(Icons.directions_bus_outlined),
            selectedIcon: Icon(Icons.directions_bus_rounded),
            label: 'Рейсы',
          ),
          NavigationDestination(
            icon: Consumer<OrderModel>(
              builder: (context, orders, child) => Badge(
                isLabelVisible: orders.count > 0,
                label: Text('${orders.count}'),
                child: child!,
              ),
              child: const Icon(Icons.assignment_outlined),
            ),
            selectedIcon: Consumer<OrderModel>(
              builder: (context, orders, child) => Badge(
                isLabelVisible: orders.count > 0,
                label: Text('${orders.count}'),
                child: child!,
              ),
              child: const Icon(Icons.assignment_rounded),
            ),
            label: 'Заявки',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Профиль',
          ),
        ],
      ),
    );
  }
}
