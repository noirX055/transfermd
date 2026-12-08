import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:transfer_client/data/mock_order_repository.dart';
import 'package:transfer_client/data/mock_trip_repository.dart';
import 'package:transfer_client/main.dart';
import 'package:transfer_client/models/order_model.dart';
import 'package:transfer_client/models/trip_model.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('transfer.md L4 Provider + MockRepository loads trips and shows badge',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final tripRepo = MockTripRepository();
    final orderRepo = MockOrderRepository();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<MockTripRepository>.value(value: tripRepo),
          Provider<MockOrderRepository>.value(value: orderRepo),
          ChangeNotifierProvider(create: (_) => TripModel(tripRepo)..load()),
          ChangeNotifierProvider(create: (_) => OrderModel(orderRepo)..load()),
        ],
        child: const TransferMdApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('transfer.md'), findsOneWidget);
    expect(find.text('Загрузка...'), findsOneWidget);

    // Проходим таймер загрузочного экрана (2350ms) -> переход на LoginScreen
    await tester.pump(const Duration(milliseconds: 2400));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'artiom.vozian@isa.utm.md',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'parola123');
    await tester.tap(find.text('Войти'));
    // На главном экране работает живая анимированная карта, поэтому делаем pump вместо pumpAndSettle
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));

    expect(find.text('Пассажиры'), findsWidgets);
    expect(find.text('Трал'), findsWidgets);
    expect(find.text('6'), findsWidgets); // Badge count of seeded mockOrders
  });
}
