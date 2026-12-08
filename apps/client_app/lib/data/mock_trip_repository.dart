import 'mock_data.dart';
import 'result.dart';
import 'trip.dart';
import 'trip_repository.dart';

/// Mock-реализация хранилища рейсов в памяти с сетевой задержкой и переключаемой аварией (L4).
class MockTripRepository implements TripRepository {
  final List<Trip> _trips = List.of(mockTrips);
  int _nextId = 1000;
  bool simulateError = false;

  static const _latency = Duration(milliseconds: 650);
  static const _errNetwork = 'Сервер не отвечает — повторите попытку';

  @override
  Future<Result<List<Trip>>> fetchAll() async {
    await Future.delayed(_latency);
    if (simulateError) return const Err(_errNetwork);
    return Ok(List.of(_trips));
  }

  @override
  Future<Result<Trip>> fetchById(int id) async {
    await Future.delayed(_latency);
    if (simulateError) return const Err(_errNetwork);
    final idx = _trips.indexWhere((t) => t.id == id);
    if (idx == -1) return const Err('Рейс не существует');
    return Ok(_trips[idx]);
  }

  @override
  Future<Result<Trip>> create(Trip trip) async {
    await Future.delayed(_latency);
    if (simulateError) return const Err(_errNetwork);
    final created = trip.copyWith(id: _nextId++);
    _trips.insert(0, created);
    return Ok(created);
  }

  @override
  Future<Result<Trip>> update(Trip trip) async {
    await Future.delayed(_latency);
    if (simulateError) return const Err(_errNetwork);
    final idx = _trips.indexWhere((t) => t.id == trip.id);
    if (idx == -1) return const Err('Рейс не существует');
    _trips[idx] = trip;
    return Ok(trip);
  }

  @override
  Future<Result<void>> delete(int id) async {
    await Future.delayed(_latency);
    if (simulateError) return const Err(_errNetwork);
    final idx = _trips.indexWhere((t) => t.id == id);
    if (idx == -1) return const Err('Рейс не существует');
    _trips.removeAt(idx);
    return const Ok(null);
  }
}
