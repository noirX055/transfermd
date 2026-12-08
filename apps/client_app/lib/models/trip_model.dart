import 'package:flutter/foundation.dart';

import '../data/result.dart';
import '../data/trip.dart';
import '../data/trip_repository.dart';

/// Разделяемое состояние каталога рейсов (L4: чистый Dart + foundation.dart, без widget-ов).
class TripModel extends ChangeNotifier {
  TripModel(this._repository);

  final TripRepository _repository;

  bool _loading = false;
  String? _error;
  List<Trip> _trips = const [];
  String _serviceFilter = 'all';

  bool get isLoading => _loading;
  String? get error => _error;
  String get serviceFilter => _serviceFilter;

  List<Trip> get trips => List.unmodifiable(_trips);

  List<Trip> get filteredTrips {
    if (_serviceFilter == 'all') return List.unmodifiable(_trips);
    return List.unmodifiable(
      _trips.where((t) => t.serviceType == _serviceFilter),
    );
  }

  Trip? byId(int id) {
    for (final trip in _trips) {
      if (trip.id == id) return trip;
    }
    return null;
  }

  void setServiceFilter(String filter) {
    if (_serviceFilter == filter) return;
    _serviceFilter = filter;
    notifyListeners();
  }

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();

    switch (await _repository.fetchAll()) {
      case Ok(:final value):
        _trips = value;
      case Err(:final msg):
        _error = msg;
    }

    _loading = false;
    notifyListeners();
  }

  Future<String?> add(Trip draft) async {
    switch (await _repository.create(draft)) {
      case Ok(:final value):
        _trips = [value, ..._trips];
        notifyListeners();
        return null;
      case Err(:final msg):
        return msg;
    }
  }

  Future<String?> remove(int id) async {
    switch (await _repository.delete(id)) {
      case Ok():
        _trips = _trips.where((t) => t.id != id).toList();
        notifyListeners();
        return null;
      case Err(:final msg):
        return msg;
    }
  }
}
