import 'mock_data.dart';
import 'order_repository.dart';
import 'result.dart';
import 'transfer_order.dart';

/// Mock-реализация хранилища заявок в памяти с задержкой и переключаемой аварией (L4).
class MockOrderRepository implements OrderRepository {
  final List<TransferOrder> _orders = List.of(mockOrders);
  int _nextId = 1000;
  bool simulateError = false;

  static const _latency = Duration(milliseconds: 650);
  static const _errNetwork = 'Сервер не отвечает — повторите попытку';

  @override
  Future<Result<List<TransferOrder>>> fetchAll() async {
    await Future.delayed(_latency);
    if (simulateError) return const Err(_errNetwork);
    return Ok(List.of(_orders));
  }

  @override
  Future<Result<TransferOrder>> fetchById(int id) async {
    await Future.delayed(_latency);
    if (simulateError) return const Err(_errNetwork);
    final idx = _orders.indexWhere((o) => o.id == id);
    if (idx == -1) return const Err('Заявка не существует');
    return Ok(_orders[idx]);
  }

  @override
  Future<Result<TransferOrder>> create(TransferOrder order) async {
    await Future.delayed(_latency);
    if (simulateError) return const Err(_errNetwork);
    final created = order.copyWith(id: _nextId++);
    _orders.insert(0, created);
    return Ok(created);
  }

  @override
  Future<Result<TransferOrder>> update(TransferOrder order) async {
    await Future.delayed(_latency);
    if (simulateError) return const Err(_errNetwork);
    final idx = _orders.indexWhere((o) => o.id == order.id);
    if (idx == -1) return const Err('Заявка не существует');
    _orders[idx] = order;
    return Ok(order);
  }

  @override
  Future<Result<void>> delete(int id) async {
    await Future.delayed(_latency);
    if (simulateError) return const Err(_errNetwork);
    final idx = _orders.indexWhere((o) => o.id == id);
    if (idx == -1) return const Err('Заявка не существует');
    _orders.removeAt(idx);
    return const Ok(null);
  }
}
