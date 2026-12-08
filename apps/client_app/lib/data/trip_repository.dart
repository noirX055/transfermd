import 'result.dart';
import 'trip.dart';

/// Контракт хранилища рейсов (L4): отображается 1-к-1 на REST API на L5.
abstract class TripRepository {
  Future<Result<List<Trip>>> fetchAll({
    int page = 1,
    int limit = 20,
    String? search,
  });
  Future<Result<Trip>> fetchById(int id);
  Future<Result<Trip>> create(Trip trip);
  Future<Result<Trip>> update(Trip trip);
  Future<Result<void>> delete(int id);
}
