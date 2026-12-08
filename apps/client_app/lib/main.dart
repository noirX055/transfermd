import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/auth_api.dart';
import 'data/file_api.dart';
import 'data/http_order_repository.dart';
import 'data/http_trip_repository.dart';
import 'data/token_store.dart';
import 'models/order_model.dart';
import 'models/trip_model.dart';
import 'router.dart';
import 'theme/app_theme.dart';
import 'widgets/motion.dart';

/// Базовый URL собственного backend-а (L5 Задание 5):
/// на эмуляторе Android — `http://10.0.2.2:8080`, на Web/Desktop — `http://localhost:8080`,
/// для физического телефона переопределяется через `--dart-define=API_BASE=http://<IP>:8080`.
String resolveApiBase() {
  const override = String.fromEnvironment('API_BASE');
  if (override.isNotEmpty) return override;
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return 'http://10.0.2.2:8080';
  }
  return 'http://localhost:8080';
}

/// Корень композиции (L5 Задание 5): здесь и только здесь mock заменяется на HTTP-репозитории.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final apiBase = resolveApiBase();
  final tokens = TokenStore();
  final loggedIn = await tokens.read() != null;

  router = createAppRouter(loggedIn: loggedIn);

  void handleUnauthorized() => router.go('/login');

  final authApi = AuthApi(apiBase, tokens);
  final fileApi = FileApi(apiBase, tokens);
  final tripRepository = HttpTripRepository(
    apiBase,
    tokens,
    onUnauthorized: handleUnauthorized,
  );
  final orderRepository = HttpOrderRepository(
    apiBase,
    tokens,
    onUnauthorized: handleUnauthorized,
  );

  runApp(
    MultiProvider(
      providers: [
        Provider<AuthApi>.value(value: authApi),
        Provider<FileApi>.value(value: fileApi),
        ChangeNotifierProvider(
          create: (_) {
            final m = TripModel(tripRepository);
            if (loggedIn) m.load();
            return m;
          },
        ),
        ChangeNotifierProvider(
          create: (_) {
            final m = OrderModel(orderRepository);
            if (loggedIn) m.load();
            return m;
          },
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
