import 'result.dart';
import 'transfer_order.dart';

/// Контракт хранилища заявок/ордеров клиента (L4): отображается 1-к-1 на REST API на L5.
abstract class OrderRepository {
  Future<Result<List<TransferOrder>>> fetchAll({
    int page = 1,
    int limit = 20,
    String? search,
  });
  Future<Result<TransferOrder>> fetchById(int id);
  Future<Result<TransferOrder>> create(TransferOrder order);
  Future<Result<TransferOrder>> update(TransferOrder order);
  Future<Result<void>> delete(int id);
}
