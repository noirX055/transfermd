import 'package:flutter/foundation.dart';

import '../data/result.dart';
import '../data/trip.dart';
import '../data/trip_repository.dart';

/// Разделяемое состояние каталога рейсов (L4–L5: чистый Dart + foundation.dart,
/// триада состояний + серверная пагинация и поиск ?page=&limit=&search=).
class TripModel extends ChangeNotifier {
  TripModel(this._repository);

  final TripRepository _repository;

  static const int _limit = 10;

  bool _loading = false;
  bool _loadingMore = false;
  bool _hasMore = false;
  int _page = 1;
  String _search = '';
  String? _error;
  List<Trip> _trips = const [];
  String _serviceFilter = 'all';

  bool get isLoading => _loading;
  bool get hasMore => _hasMore;
  String get searchQuery => _search;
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

  Future<void> load({String? search}) async {
    if (search != null) _search = search.trim();
    _page = 1;
    _loading = true;
    _error = null;
    notifyListeners();

    switch (await _repository.fetchAll(
      page: _page,
      limit: _limit,
      search: _search,
    )) {
      case Ok(:final value):
        _trips = value;
        _hasMore = value.length == _limit;
      case Err(:final msg):
        _error = msg;
        _hasMore = false;
    }

    _loading = false;
    notifyListeners();
  }

  /// Догрузка следующей страницы из хвоста ListView (L5 Задание 6):
  /// _loadingMore выставляется БЕЗ синхронного notifyListeners(), чтобы не нарушать build.
  Future<void> loadMore() async {
    if (_loadingMore || _loading || !_hasMore) return;
    _loadingMore = true;

    switch (await _repository.fetchAll(
      page: _page + 1,
      limit: _limit,
      search: _search,
    )) {
      case Ok(:final value):
        _page += 1;
        _trips = [..._trips, ...value];
        _hasMore = value.length == _limit;
      case Err():
        _hasMore = false;
    }

    _loadingMore = false;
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
