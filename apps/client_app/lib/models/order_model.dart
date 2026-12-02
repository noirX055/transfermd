import 'package:flutter/foundation.dart';

import '../data/order_repository.dart';
import '../data/result.dart';
import '../data/transfer_order.dart';

/// Разделяемое состояние заявок и бронирований клиента (L4: чистый Dart + foundation.dart).
class OrderModel extends ChangeNotifier {
  OrderModel(this._repository);

  final OrderRepository _repository;

  bool _loading = false;
  String? _error;
  List<TransferOrder> _orders = const [];

  bool get isLoading => _loading;
  String? get error => _error;
  List<TransferOrder> get orders => List.unmodifiable(_orders);
  int get count => _orders.length;

  TransferOrder? byId(int id) {
    for (final order in _orders) {
      if (order.id == id) return order;
    }
    return null;
  }

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();

    switch (await _repository.fetchAll()) {
      case Ok(:final value):
        _orders = value;
      case Err(:final msg):
        _error = msg;
    }

    _loading = false;
    notifyListeners();
  }

  Future<String?> add(TransferOrder draft) async {
    switch (await _repository.create(draft)) {
      case Ok(:final value):
        _orders = [value, ..._orders];
        notifyListeners();
        return null;
      case Err(:final msg):
        return msg;
    }
  }

  Future<String?> update(TransferOrder order) async {
    switch (await _repository.update(order)) {
      case Ok(:final value):
        _orders = [
          for (final existing in _orders)
            if (existing.id == value.id) value else existing,
        ];
        notifyListeners();
        return null;
      case Err(:final msg):
        return msg;
    }
  }

  Future<String?> remove(int id) async {
    switch (await _repository.delete(id)) {
      case Ok():
        _orders = _orders.where((o) => o.id != id).toList();
        notifyListeners();
        return null;
      case Err(:final msg):
        return msg;
    }
  }
}
