import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'api_message.dart';
import 'result.dart';
import 'token_store.dart';
import 'trip.dart';
import 'trip_repository.dart';

/// HTTP-реализация TripRepository поверх собственного backend-а (L5 Задание 4):
/// 3 слоя ошибок (сеть/таймаут, HTTP-статус + конверт, парсинг JSON) и обработка 401.
class HttpTripRepository implements TripRepository {
  HttpTripRepository(
    this.baseUrl,
    this.tokens, {
    this.onUnauthorized,
  });

  final String baseUrl;
  final TokenStore tokens;
  final void Function()? onUnauthorized;

  static const _timeout = Duration(seconds: 8);

  Future<Map<String, String>> _headers() async => {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${await tokens.read() ?? ''}',
      };

  Future<String> _sessionDied() async {
    await tokens.clear();
    onUnauthorized?.call();
    return 'Сессия истекла — войдите снова';
  }

  @override
  Future<Result<List<Trip>>> fetchAll({
    int page = 1,
    int limit = 20,
    String? search,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/trips').replace(
        queryParameters: {
          'page': '$page',
          'limit': '$limit',
          if (search != null && search.trim().isNotEmpty)
            'search': search.trim(),
        },
      );
      final res =
          await http.get(uri, headers: await _headers()).timeout(_timeout);
      if (res.statusCode == 401) return Err(await _sessionDied());
      if (res.statusCode != 200) return Err(apiMessage(res));

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final items = (data['items'] as List)
          .map((e) => Trip.fromJson(e as Map<String, dynamic>))
          .toList();
      return Ok(items);
    } on SocketException {
      return const Err('Нет сети — повторите попытку');
    } on TimeoutException {
      return const Err('Сервер не отвечает');
    } on FormatException {
      return const Err('Ответ не тот, что обещан');
    } on TypeError {
      return const Err('Ответ не тот, что обещан');
    }
  }

  @override
  Future<Result<Trip>> fetchById(int id) async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/trips/$id'), headers: await _headers())
          .timeout(_timeout);
      if (res.statusCode == 401) return Err(await _sessionDied());
      if (res.statusCode != 200) return Err(apiMessage(res));

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      return Ok(Trip.fromJson(data));
    } on SocketException {
      return const Err('Нет сети — повторите попытку');
    } on TimeoutException {
      return const Err('Сервер не отвечает');
    } on FormatException {
      return const Err('Ответ не тот, что обещан');
    } on TypeError {
      return const Err('Ответ не тот, что обещан');
    }
  }

  @override
  Future<Result<Trip>> create(Trip trip) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/trips'),
            headers: await _headers(),
            body: jsonEncode(trip.toJson()),
          )
          .timeout(_timeout);
      if (res.statusCode == 401) return Err(await _sessionDied());
      if (res.statusCode != 201) return Err(apiMessage(res));

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      return Ok(Trip.fromJson(data));
    } on SocketException {
      return const Err('Нет сети — повторите попытку');
    } on TimeoutException {
      return const Err('Сервер не отвечает');
    } on FormatException {
      return const Err('Ответ не тот, что обещан');
    } on TypeError {
      return const Err('Ответ не тот, что обещан');
    }
  }

  @override
  Future<Result<Trip>> update(Trip trip) async {
    try {
      final res = await http
          .put(
            Uri.parse('$baseUrl/trips/${trip.id}'),
            headers: await _headers(),
            body: jsonEncode(trip.toJson()),
          )
          .timeout(_timeout);
      if (res.statusCode == 401) return Err(await _sessionDied());
      if (res.statusCode != 200) return Err(apiMessage(res));

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      return Ok(Trip.fromJson(data));
    } on SocketException {
      return const Err('Нет сети — повторите попытку');
    } on TimeoutException {
      return const Err('Сервер не отвечает');
    } on FormatException {
      return const Err('Ответ не тот, что обещан');
    } on TypeError {
      return const Err('Ответ не тот, что обещан');
    }
  }

  @override
  Future<Result<void>> delete(int id) async {
    try {
      final res = await http
          .delete(Uri.parse('$baseUrl/trips/$id'), headers: await _headers())
          .timeout(_timeout);
      if (res.statusCode == 401) return Err(await _sessionDied());
      if (res.statusCode != 204) return Err(apiMessage(res));
      // 204 No Content: тело пустое, jsonDecode не вызывается
      return const Ok(null);
    } on SocketException {
      return const Err('Нет сети — повторите попытку');
    } on TimeoutException {
      return const Err('Сервер не отвечает');
    } on FormatException {
      return const Err('Ответ не тот, что обещан');
    } on TypeError {
      return const Err('Ответ не тот, что обещан');
    }
  }
}
