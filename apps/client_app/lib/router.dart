import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/order_detail_screen.dart';
import 'screens/order_form_screen.dart';
import 'screens/orders_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/trip_detail_screen.dart';
import 'screens/trips_screen.dart';
import 'widgets/app_shell.dart';

/// Плавная анимация перехода между экранами (fade + мягкий slide).
CustomTransitionPage<void> _buildTransitionPage({
  required GoRouterState state,
  required Widget child,
  Offset beginOffset = const Offset(0.06, 0),
  Duration duration = const Duration(milliseconds: 280),
}) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: duration,
    reverseTransitionDuration: const Duration(milliseconds: 220),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: beginOffset,
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Карта маршрутов приложения transfer.md (L3–L5):
/// /splash и /login вне shell-а, 4 постоянные вкладки под StatefulShellRoute.indexedStack,
/// фиксированный маршрут 'new' строго перед ':id'.
/// На L5 решение о стартовом маршруте принимает main() по наличию JWT в TokenStore.
GoRouter createAppRouter({bool loggedIn = false}) => GoRouter(
      initialLocation: '/splash',
      routes: [
        GoRoute(
          path: '/splash',
          pageBuilder: (context, state) => _buildTransitionPage(
            state: state,
            child: SplashScreen(nextRoute: loggedIn ? '/' : '/login'),
            beginOffset: Offset.zero,
            duration: const Duration(milliseconds: 260),
          ),
        ),
    GoRoute(
      path: '/login',
      pageBuilder: (context, state) => _buildTransitionPage(
        state: state,
        child: const LoginScreen(),
        beginOffset: const Offset(0, 0.04),
        duration: const Duration(milliseconds: 340),
      ),
    ),
    StatefulShellRoute.indexedStack(
      pageBuilder: (context, state, navigationShell) => _buildTransitionPage(
        state: state,
        child: AppShell(navigationShell: navigationShell),
        beginOffset: const Offset(0, 0.03),
        duration: const Duration(milliseconds: 320),
      ),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/',
              pageBuilder: (context, state) => _buildTransitionPage(
                state: state,
                child: const HomeScreen(),
                beginOffset: Offset.zero,
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/trips',
              pageBuilder: (context, state) => _buildTransitionPage(
                state: state,
                child: const TripsScreen(),
                beginOffset: Offset.zero,
              ),
              routes: [
                GoRoute(
                  path: ':id',
                  pageBuilder: (context, state) {
                    final id = int.parse(state.pathParameters['id']!);
                    return _buildTransitionPage(
                      state: state,
                      child: TripDetailScreen(id: id),
                      beginOffset: const Offset(0.08, 0),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/orders',
              pageBuilder: (context, state) => _buildTransitionPage(
                state: state,
                child: const OrdersScreen(),
                beginOffset: Offset.zero,
              ),
              routes: [
                GoRoute(
                  path: 'new',
                  pageBuilder: (context, state) {
                    final serviceType =
                        state.uri.queryParameters['type'] ?? 'passengers';
                    final fromCity = state.uri.queryParameters['from'];
                    final toCity = state.uri.queryParameters['to'];
                    return _buildTransitionPage(
                      state: state,
                      child: OrderFormScreen(
                        initialServiceType: serviceType,
                        initialOriginCity: fromCity,
                        initialDestinationCity: toCity,
                      ),
                      beginOffset: const Offset(0, 0.07),
                      duration: const Duration(milliseconds: 300),
                    );
                  },
                ),
                GoRoute(
                  path: ':id',
                  pageBuilder: (context, state) {
                    final id = int.parse(state.pathParameters['id']!);
                    return _buildTransitionPage(
                      state: state,
                      child: OrderDetailScreen(id: id),
                      beginOffset: const Offset(0.08, 0),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/profile',
              pageBuilder: (context, state) => _buildTransitionPage(
                state: state,
                child: const ProfileScreen(),
                beginOffset: Offset.zero,
              ),
            ),
          ],
        ),
      ],
    ),
  ],
);

GoRouter router = createAppRouter();
