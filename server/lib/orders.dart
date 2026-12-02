import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

import 'http_helpers.dart';

/// Серверный CRUD-модуль персональных заявок /orders (L5 Задание 2):
/// изоляция по user_id (чужие заказы возвращают 404 NOT_FOUND), пагинация, поиск и imageUrl.
class OrdersModule {
  OrdersModule(this.db) {
    _initSchema();
  }

  final Database db;

  void _initSchema() {
    db.execute('''
      CREATE TABLE IF NOT EXISTS orders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        service_type TEXT NOT NULL,
        origin_city TEXT NOT NULL,
        origin_address TEXT NOT NULL,
        destination_city TEXT NOT NULL,
        destination_address TEXT NOT NULL,
        departure_date TEXT NOT NULL,
        seats INTEGER NOT NULL DEFAULT 1,
        has_extra_luggage INTEGER NOT NULL DEFAULT 0,
        extra_luggage_kg INTEGER NOT NULL DEFAULT 0,
        booking_mode TEXT NOT NULL,
        carrier_name TEXT NOT NULL,
        price_eur REAL NOT NULL,
        contact_phone TEXT NOT NULL,
        notes TEXT NOT NULL DEFAULT '',
        image_url TEXT,
        status TEXT NOT NULL,
        created_at TEXT NOT NULL
      );
    ''');
  }

  Map<String, dynamic> _rowToMap(Row r) => {
        'id': r['id'] as int,
        'serviceType': r['service_type'] as String,
        'originCity': r['origin_city'] as String,
        'originAddress': r['origin_address'] as String,
        'destinationCity': r['destination_city'] as String,
        'destinationAddress': r['destination_address'] as String,
        'departureDate': r['departure_date'] as String,
        'seats': r['seats'] as int,
        'hasExtraLuggage': (r['has_extra_luggage'] as int) == 1,
        'extraLuggageKg': r['extra_luggage_kg'] as int,
        'bookingMode': r['booking_mode'] as String,
        'carrierName': r['carrier_name'] as String,
        'priceEur': (r['price_eur'] as num).toDouble(),
        'contactPhone': r['contact_phone'] as String,
        'notes': r['notes'] as String,
        'imageUrl': r['image_url'] as String?,
        'status': r['status'] as String,
      };

  Future<void> handleCollection(HttpRequest req, int userId) async {
    if (req.method == 'GET') {
      final (page, limit, search) = parseListQuery(req.uri);
      final offset = (page - 1) * limit;
      final needle = search.toLowerCase();

      final userRows = db.select(
        'SELECT * FROM orders WHERE user_id = ? ORDER BY id DESC',
        [userId],
      );
      final filtered = needle.isEmpty
          ? userRows
          : userRows.where((r) {
              final origin = (r['origin_city'] as String).toLowerCase();
              final dest = (r['destination_city'] as String).toLowerCase();
              final carrier = (r['carrier_name'] as String).toLowerCase();
              final notes = (r['notes'] as String).toLowerCase();
              return origin.contains(needle) ||
                  dest.contains(needle) ||
                  carrier.contains(needle) ||
                  notes.contains(needle);
            }).toList();

      final slice = filtered.skip(offset).take(limit).map(_rowToMap).toList();
      return sendJson(req, 200, {
        'items': slice,
        'page': page,
        'limit': limit,
        'total': filtered.length,
      });
    }

    if (req.method == 'POST') {
      final body = await readJsonObject(req);
      if (body == null) {
        return sendError(req, 400, 'VALIDATION_ERROR', 'Invalid JSON body');
      }

      final originCity =
          (body['originCity'] as Object?)?.toString().trim() ?? '';
      final originAddress =
          (body['originAddress'] as Object?)?.toString().trim() ?? '';
      final destinationCity =
          (body['destinationCity'] as Object?)?.toString().trim() ?? '';
      final destinationAddress =
          (body['destinationAddress'] as Object?)?.toString().trim() ?? '';
      final contactPhone =
          (body['contactPhone'] as Object?)?.toString().trim() ?? '';
      final priceEur = (body['priceEur'] as num?)?.toDouble() ?? 0;

      if (originCity.isEmpty ||
          originAddress.isEmpty ||
          destinationCity.isEmpty ||
          destinationAddress.isEmpty ||
          contactPhone.isEmpty ||
          priceEur <= 0) {
        return sendError(
          req,
          400,
          'VALIDATION_ERROR',
          'Route cities, addresses, contactPhone and positive priceEur are required',
        );
      }

      final now = DateTime.now().toUtc().toIso8601String();
      db.execute(
        '''
        INSERT INTO orders (
          user_id, service_type, origin_city, origin_address, destination_city,
          destination_address, departure_date, seats, has_extra_luggage,
          extra_luggage_kg, booking_mode, carrier_name, price_eur, contact_phone,
          notes, image_url, status, created_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        ''',
        [
          userId,
          (body['serviceType'] as Object?)?.toString() ?? 'passengers',
          originCity,
          originAddress,
          destinationCity,
          destinationAddress,
          (body['departureDate'] as Object?)?.toString() ?? 'Пт, 16 окт',
          (body['seats'] as num?)?.toInt() ?? 1,
          body['hasExtraLuggage'] == true ? 1 : 0,
          (body['extraLuggageKg'] as num?)?.toInt() ?? 0,
          (body['bookingMode'] as Object?)?.toString() ?? 'publish_order',
          (body['carrierName'] as Object?)?.toString() ??
              'Открытый тендер перевозчиков',
          priceEur,
          contactPhone,
          (body['notes'] as Object?)?.toString() ?? '',
          body['imageUrl'] as String?,
          (body['status'] as Object?)?.toString() ?? 'Ожидает предложений',
          now,
        ],
      );
      final id = db.lastInsertRowId;
      final created =
          db.select('SELECT * FROM orders WHERE id = ?', [id]).first;
      return sendJson(req, 201, _rowToMap(created));
    }

    return sendError(req, 405, 'METHOD_NOT_ALLOWED', 'Method not allowed');
  }

  Future<void> handleItem(HttpRequest req, int userId, int orderId) async {
    final existing = db.select(
      'SELECT * FROM orders WHERE id = ? AND user_id = ?',
      [orderId, userId],
    );
    if (existing.isEmpty) {
      return sendError(req, 404, 'NOT_FOUND', 'Order not found');
    }

    if (req.method == 'GET') {
      return sendJson(req, 200, _rowToMap(existing.first));
    }

    if (req.method == 'PUT') {
      final body = await readJsonObject(req);
      if (body == null) {
        return sendError(req, 400, 'VALIDATION_ERROR', 'Invalid JSON body');
      }
      final status =
          (body['status'] as Object?)?.toString().trim() ??
              (existing.first['status'] as String);
      final imageUrl =
          (body['imageUrl'] as String?) ??
              (existing.first['image_url'] as String?);
      db.execute(
        'UPDATE orders SET status = ?, image_url = ? WHERE id = ? AND user_id = ?',
        [status, imageUrl, orderId, userId],
      );
      final updated =
          db.select('SELECT * FROM orders WHERE id = ?', [orderId]).first;
      return sendJson(req, 200, _rowToMap(updated));
    }

    if (req.method == 'DELETE') {
      db.execute(
        'DELETE FROM orders WHERE id = ? AND user_id = ?',
        [orderId, userId],
      );
      return sendJson(req, 204, null);
    }

    return sendError(req, 405, 'METHOD_NOT_ALLOWED', 'Method not allowed');
  }
}
