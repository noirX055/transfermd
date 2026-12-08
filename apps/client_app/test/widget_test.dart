import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:transfer_client/data/auth_api.dart';
import 'package:transfer_client/data/order_repository.dart';
import 'package:transfer_client/data/result.dart';
import 'package:transfer_client/data/token_store.dart';
import 'package:transfer_client/data/transfer_order.dart';
import 'package:transfer_client/data/trip.dart';
import 'package:transfer_client/data/trip_repository.dart';
import 'package:transfer_client/main.dart';
import 'package:transfer_client/models/order_model.dart';
import 'package:transfer_client/models/trip_model.dart';

class _FakeAuthApi extends AuthApi {
  _FakeAuthApi() : super('http://localhost:8080', TokenStore());

  @override
  Future<Result<void>> login(String email, String password) async =>
      const Ok(null);

  @override
  Future<Result<void>> register(
    String email,
    String password,
    String name,
  ) async =>
      const Ok(null);

  @override
  Future<void> logout() async {}
}

class _FakeTripRepository implements TripRepository {
  final List<Trip> _items = const [
    Trip(
      id: 1,
      serviceType: 'passengers',
      originCity: 'Кишинёв, Молдова',
      destinationCity: 'Мюнхен, Германия',
      departureDate: 'Пт, 16 окт',
      departureTime: '07:30',
      arrivalTime: '05:15',
      duration: '21 ч 45 м',
      carrierName: 'EuroShuttle MD',
      rating: 4.9,
      vehicle: 'Mercedes-Benz Sprinter VIP',
      plateNumber: 'C AA 770',
      priceEur: 110,
      seatsLeft: 5,
      stops: ['Кишинёв', 'Вена', 'Мюнхен'],
    ),
  ];

  @override
  Future<Result<List<Trip>>> fetchAll({
    int page = 1,
    int limit = 20,
    String? search,
  }) async =>
      Ok(_items);

  @override
  Future<Result<Trip>> fetchById(int id) async => Ok(_items.first);

  @override
  Future<Result<Trip>> create(Trip trip) async => Ok(trip.copyWith(id: 99));

  @override
  Future<Result<Trip>> update(Trip trip) async => Ok(trip);

  @override
  Future<Result<void>> delete(int id) async => const Ok(null);
}

class _FakeOrderRepository implements OrderRepository {
  final List<TransferOrder> _items = List.generate(
    6,
    (i) => TransferOrder(
      id: i + 1,
      serviceType: 'passengers',
      originCity: 'Кишинёв, Молдова',
      originAddress: 'бул. Штефан чел Маре 128',
      destinationCity: 'Берлин, Германия',
      destinationAddress: 'Berlin ZOB',
      departureDate: 'Пт, 16 окт',
      seats: 1,
      hasExtraLuggage: false,
      extraLuggageKg: 0,
      bookingMode: 'paid_ticket',
      carrierName: 'EuroShuttle MD',
      priceEur: 120,
      contactPhone: '+37369123456',
      notes: 'Тестовая заявка',
      status: 'Подтверждена',
    ),
  );

  @override
  Future<Result<List<TransferOrder>>> fetchAll({
    int page = 1,
    int limit = 20,
    String? search,
  }) async =>
      Ok(List.of(_items));

  @override
  Future<Result<TransferOrder>> fetchById(int id) async => Ok(_items.first);

  @override
  Future<Result<TransferOrder>> create(TransferOrder order) async {
    final created = order.copyWith(id: _items.length + 1);
    _items.insert(0, created);
    return Ok(created);
  }

  @override
  Future<Result<TransferOrder>> update(TransferOrder order) async => Ok(order);

  @override
  Future<Result<void>> delete(int id) async {
    _items.removeWhere((o) => o.id == id);
    return const Ok(null);
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('transfer.md L5 AuthApi + HttpRepository contract flow',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final tripRepo = _FakeTripRepository();
    final orderRepo = _FakeOrderRepository();
    final authApi = _FakeAuthApi();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AuthApi>.value(value: authApi),
          ChangeNotifierProvider(create: (_) => TripModel(tripRepo)..load()),
          ChangeNotifierProvider(create: (_) => OrderModel(orderRepo)..load()),
        ],
        child: const TransferMdApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('transfer.md'), findsOneWidget);
    expect(find.text('Загрузка...'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 2400));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'artiom.vozian@isa.utm.md',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'parola123');
    await tester.tap(find.text('Войти'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));

    expect(find.text('Пассажиры'), findsWidgets);
    expect(find.text('Трал'), findsWidgets);
    expect(find.text('6'), findsWidgets);
  });
}
